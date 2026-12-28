import AppKit
import ContentKit

/// A letter in flight, where its text view laid it out.
struct MarkdownArrivingLetter {
    /// Where it is in the text, in UTF-16 units.
    let position: Int
    let character: Character
    let minX: CGFloat
    let maxX: CGFloat
    let font: NSFont
    let color: NSColor

    /// A space, an emoji or an attachment is not drawn in the text's ink, so it has no stand-in,
    /// pixels or tint.
    var isInk: Bool {
        !character.isWhitespace && !character.unicodeScalars.contains {
            $0.properties.isEmojiPresentation || $0 == "\u{FE0F}" || $0 == "\u{FFFC}"
        }
    }
}

/// A line, or the part of one a text view draws, with the letters of it that are in flight. It is
/// drawn in a space of its own: x as in the view, y up from the line's baseline.
@MainActor
struct MarkdownArrivingLine {
    let letters: [MarkdownArrivingLetter]
    /// What `drawGlyphs` covers.
    let strip: CGRect
    /// Draws the glyphs as at rest.
    let drawGlyphs: (CGContext) -> Void
    /// Draws what is behind the glyphs, when the text view leaves that to the line.
    var drawBackground: (CGContext) -> Void = { _ in }

    /// How far outside its line a letter in flight may be drawn.
    static func reach(of arrival: StreamArrival) -> CGFloat {
        // Room for the largest headings' letters.
        let em = 1.8
        return switch arrival.effect {
        case .none, .softEdge, .decode: 2
        case .blurIn: max(4, arrival.style.blurPoints * 2 * em)
        case .rise: max(4, (arrival.style.riseDistance + arrival.style.riseBlur * 2) * em)
        case .pixelTrail: max(4, arrival.style.pixelSize * 4 * em)
        }
    }

    func draw(_ arrival: StreamArrival, in context: CGContext, at time: Double, appearance: NSAppearance) {
        appearance.performAsCurrentDrawingAppearance {
            // The text's place on a line is kept with the matrix, outside the graphics state.
            let matrix = context.textMatrix
            context.textMatrix = .identity
            defer { context.textMatrix = matrix }
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            switch arrival.effect {
            case .none: drawAtRest(in: context)
            case .blurIn, .rise: drawUnits(arrival, in: context, at: time)
            case .softEdge: drawSoftEdge(arrival, in: context, isDark: isDark)
            case .decode: drawStandIns(arrival, in: context, at: time, isDark: isDark)
            case .pixelTrail: drawPixels(arrival, in: context, at: time)
            }
        }
    }

    private func drawAtRest(in context: CGContext) {
        drawBackground(context)
        drawGlyphs(context)
    }

    private func band(_ minX: CGFloat, _ maxX: CGFloat, reach: CGFloat = 2) -> CGRect {
        CGRect(x: minX, y: strip.minY - reach, width: maxX - minX, height: strip.height + reach * 2)
    }

    /// Draws the line without what is in `bands`.
    private func drawAround(_ bands: [(minX: CGFloat, maxX: CGFloat)], in context: CGContext, draw: (CGContext) -> Void) {
        var around: [CGRect] = []
        // Glyphs may lean a little out of the line.
        var cursor = strip.minX - 4
        for band in bands.sorted(by: { $0.minX < $1.minX }) {
            if band.minX > cursor { around.append(self.band(cursor, band.minX)) }
            cursor = max(cursor, band.maxX)
        }
        if strip.maxX + 4 > cursor { around.append(band(cursor, strip.maxX + 4)) }
        guard !around.isEmpty else { return }
        context.saveGState()
        context.clip(to: around)
        draw(context)
        context.restoreGState()
    }

    // MARK: - By age

    private struct Unit {
        var minX: CGFloat
        var maxX: CGFloat
        let letter: MarkdownArrivingLetter
        let start: Double
    }

    private func units(_ arrival: StreamArrival) -> [Unit] {
        var units: [Unit] = []
        var index = 0
        var last = -1
        let active = arrival.fade.active
        for letter in letters {
            while index < active.count, NSMaxRange(active[index].range) <= letter.position { index += 1 }
            guard index < active.count, active[index].range.location <= letter.position else { continue }
            if last == index {
                units[units.count - 1].minX = min(units[units.count - 1].minX, letter.minX)
                units[units.count - 1].maxX = max(units[units.count - 1].maxX, letter.maxX)
            } else {
                units.append(Unit(minX: letter.minX, maxX: letter.maxX, letter: letter, start: active[index].start))
                last = index
            }
        }
        return units
    }

    private func drawUnits(_ arrival: StreamArrival, in context: CGContext, at time: Double) {
        let units = units(arrival)
        drawAround(units.map { ($0.minX, $0.maxX) }, in: context, draw: drawAtRest)
        let reach = Self.reach(of: arrival)
        for unit in units where unit.maxX > unit.minX {
            let look: (opacity: Double, blur: Double, drop: Double)
            if arrival.effect == .rise, !arrival.reducedMotion {
                let rise = StreamEffect.Rise.appearance(age: time - unit.start, style: arrival.style)
                look = (rise.opacity, rise.blur, rise.drop)
            } else {
                let blurIn = StreamEffect.BlurIn.appearance(age: time - unit.start, reducedMotion: arrival.reducedMotion, style: arrival.style)
                look = (blurIn.opacity, blurIn.blur, 0)
            }
            guard look.opacity > 0 else { continue }
            let em = unit.letter.font.pointSize
            context.saveGState()
            context.clip(to: band(unit.minX, unit.maxX, reach: reach))
            context.setAlpha(look.opacity)
            // A Core Graphics shadow's blur is about twice the CSS radius.
            if look.blur > 0 { context.setShadow(offset: .zero, blur: look.blur * em * 2, color: unit.letter.color.cgColor) }
            context.translateBy(x: 0, y: -look.drop * em)
            drawAtRest(in: context)
            context.restoreGState()
        }
    }

    // MARK: - By distance behind the front

    private func drawSoftEdge(_ arrival: StreamArrival, in context: CGContext, isDark: Bool) {
        let tinted = letters.compactMap { letter in arrival.distance(of: letter.position).map { (letter, $0) } }
        drawAround(tinted.map { ($0.0.minX, $0.0.maxX) }, in: context, draw: drawAtRest)
        let bands = tinted.map { band($0.0.minX, $0.0.maxX) }.filter { $0.width > 0 }
        guard !bands.isEmpty else { return }
        for (letter, distance) in tinted {
            context.saveGState()
            context.clip(to: band(letter.minX, letter.maxX))
            context.setAlpha(min(1, max(0, distance / Double(arrival.style.edgeLetters))))
            drawBackground(context)
            context.restoreGState()
        }
        // The glyphs once, then each letter's place filled with its colour where there is ink.
        context.saveGState()
        context.clip(to: bands)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        drawGlyphs(context)
        var inks = Inks()
        for (letter, distance) in tinted {
            let color = StreamEffect.SoftEdge.color(inks.color(of: letter), distance: distance, dark: isDark, style: arrival.style)
            if letter.isInk {
                context.setBlendMode(.sourceIn)
                context.setFillColor(color.cgColor)
            } else {
                context.setBlendMode(.destinationIn)
                context.setFillColor(CGColor(gray: 0, alpha: color.alpha))
            }
            context.fill(band(letter.minX, letter.maxX))
        }
        context.endTransparencyLayer()
        context.restoreGState()
    }

    private func drawStandIns(_ arrival: StreamArrival, in context: CGContext, at time: Double, isDark: Bool) {
        let tick = StreamEffect.Decode.tick(at: time, style: arrival.style)
        let hidden = letters.compactMap { letter -> (letter: MarkdownArrivingLetter, standIn: Character, distance: Int)? in
            guard letter.isInk, let distance = arrival.distance(of: letter.position),
                  let standIn = StreamEffect.Decode.standIn(for: letter.character, position: letter.position, tick: tick) else { return nil }
            return (letter, standIn, Int(distance))
        }
        drawBackground(context)
        drawAround(hidden.map { ($0.letter.minX, $0.letter.maxX) }, in: context, draw: drawGlyphs)
        for (letter, standIn, distance) in hidden {
            let color = StreamEffect.Decode.color(distance: distance, dark: isDark, style: arrival.style).cgColor
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: String(standIn), attributes: [
                .font: letter.font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
            ]))
            // Centred over the real letter, on its baseline. Drawing the glyphs may have left a matrix of its own.
            context.textMatrix = .identity
            context.textPosition = CGPoint(x: (letter.minX + letter.maxX - CTLineGetTypographicBounds(line, nil, nil, nil)) / 2, y: 0)
            CTLineDraw(line, context)
        }
    }

    private func drawPixels(_ arrival: StreamArrival, in context: CGContext, at time: Double) {
        let grid = MarkdownPixelGrid(context)
        let hidden = letters.compactMap { letter -> (letter: MarkdownArrivingLetter, scale: Double)? in
            guard letter.isInk, let distance = arrival.distance(of: letter.position),
                  let scale = StreamEffect.PixelTrail.scale(distance: Int(distance), style: arrival.style) else { return nil }
            return (letter, scale)
        }
        drawBackground(context)
        drawAround(hidden.map { ($0.letter.minX, $0.letter.maxX) }, in: context, draw: drawGlyphs)
        context.saveGState()
        context.setShouldAntialias(false)
        context.setAlpha(arrival.style.pixelTone)
        // One layer, so blocks over blocks are no darker.
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        for (letter, scale) in hidden {
            let side = grid.side(arrival.style.pixelSize / 16 * letter.font.pointSize, scale: scale)
            let origin = grid.snap(CGPoint(x: letter.minX, y: 0))
            context.setFillColor(letter.color.cgColor)
            context.fill(MarkdownPixelGlyphs.blocks(of: letter.character, font: letter.font, side: side).map {
                CGRect(x: origin.x + CGFloat($0.column) * side, y: origin.y + CGFloat($0.row) * side, width: side, height: side)
            })
        }
        for letter in letters where letter.isInk {
            guard let age = arrival.age(of: letter.position, at: time) else { continue }
            let side = grid.side(arrival.style.pixelSize / 16 * letter.font.pointSize, scale: 1)
            let blocks = MarkdownPixelGlyphs.blocks(of: letter.character, font: letter.font, side: side)
            context.setFillColor(letter.color.cgColor)
            for shed in StreamEffect.PixelTrail.particles(position: letter.position, blocks: blocks.count, age: age, style: arrival.style) {
                let block = blocks[shed.block]
                let origin = grid.snap(CGPoint(x: letter.minX + (CGFloat(block.column) - shed.back) * side, y: (CGFloat(block.row) + shed.up) * side))
                let size = grid.side(side, scale: shed.side)
                context.fill(CGRect(x: origin.x, y: origin.y, width: size, height: size))
            }
        }
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// The letters' own colours; neighbours mostly share one.
    private struct Inks {
        private var last: (color: NSColor, ink: StreamColor)?

        mutating func color(of letter: MarkdownArrivingLetter) -> StreamColor {
            if let last, last.color === letter.color { return last.ink }
            let color = letter.color.usingColorSpace(.sRGB) ?? .black
            let ink = StreamColor(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent, alpha: color.alphaComponent)
            last = (letter.color, ink)
            return ink
        }
    }
}

private extension StreamColor {
    var cgColor: CGColor { CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }
}

/// The screen's pixels under a context, for blocks whose edges stay hard.
private struct MarkdownPixelGrid {
    private let toScreen: CGAffineTransform
    private let scale: CGFloat

    init(_ context: CGContext) {
        toScreen = context.userSpaceToDeviceSpaceTransform
        scale = max(1, abs(toScreen.a))
    }

    /// A block's side as whole screen pixels, never fewer than two.
    func side(_ points: CGFloat, scale share: Double) -> CGFloat {
        max(2, (max(2, (points * scale).rounded()) * share).rounded()) / scale
    }

    func snap(_ point: CGPoint) -> CGPoint {
        let pixel = point.applying(toScreen)
        return CGPoint(x: pixel.x.rounded(), y: pixel.y.rounded()).applying(toScreen.inverted())
    }
}

/// Letters as solid blocks.
@MainActor
enum MarkdownPixelGlyphs {
    struct Block: Equatable {
        /// From the letter's left edge.
        let column: Int
        /// Up from its baseline.
        let row: Int
    }

    private struct Key: Hashable {
        let character: Character
        let font: NSFont
        let side: CGFloat
    }

    /// How much of a block, of 255, ink must cover for it to be solid.
    private static let threshold: UInt8 = 105
    private static let maximumCached = 4000
    private static var cached: [Key: [Block]] = [:]

    /// The blocks, `side` points wide, that `character` is made of.
    static func blocks(of character: Character, font: NSFont, side: CGFloat) -> [Block] {
        let key = Key(character: character, font: font, side: side)
        if let blocks = cached[key] { return blocks }
        if cached.count >= maximumCached { cached.removeAll(keepingCapacity: true) }
        let blocks = render(character, font: font, side: side)
        cached[key] = blocks
        return blocks
    }

    private static func render(_ character: Character, font: NSFont, side: CGFloat) -> [Block] {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: String(character), attributes: [
            .font: font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 1),
        ]))
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        let below = Int((descent / side).rounded(.up))
        let columns = Int((width / side).rounded(.up))
        let rows = below + Int((ascent / side).rounded(.up))
        guard columns > 0, rows > 0,
              let context = CGContext(data: nil, width: columns, height: rows, bitsPerComponent: 8, bytesPerRow: columns,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        // Smoothing thickens strokes, which closes the holes in letters this small.
        context.setAllowsFontSmoothing(false)
        context.translateBy(x: 0, y: CGFloat(below))
        context.scaleBy(x: 1 / side, y: 1 / side)
        context.textPosition = .zero
        CTLineDraw(line, context)
        guard let data = context.data else { return [] }
        let pixels = data.bindMemory(to: UInt8.self, capacity: columns * rows)
        let coverage = (0 ..< columns * rows).map { pixels[$0] }
        // A thin letter may cover no block enough; its darkest ones stand for it.
        let limit = min(threshold, (coverage.max() ?? 0) / 2)
        return coverage.indices.compactMap { index in
            coverage[index] > limit ? Block(column: index % columns, row: rows - 1 - index / columns - below) : nil
        }
    }
}
