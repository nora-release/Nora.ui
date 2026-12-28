import AppKit
import ContentKit

/// Draws streamed glyphs of a ``MarkdownTextLayoutManager`` in their arriving look; the
/// rest it hands back to `drawSettled`.
@MainActor
public protocol MarkdownStreamGlyphs: AnyObject {
    func draw(_ glyphs: NSRange, at origin: NSPoint, in manager: NSLayoutManager, drawSettled: (NSRange) -> Void)
}

/// Text that streams into a text view arrives with the effect ``StreamTuning`` names for where it
/// is. The view hands it each new text, then draws again and calls ``advance()`` every frame while
/// it is animating.
@MainActor
public final class MarkdownArrivingGlyphs: MarkdownStreamGlyphs {
    public enum Place: Sendable {
        case reasoning, code
    }

    private let place: Place
    private var arrival = StreamArrival()
    /// The view's appearance, which the letters' colours are read in.
    public var appearance = NSAppearance.currentDrawing()

    public init(_ place: Place) { self.place = place }

    public var isAnimating: Bool { arrival.isAnimating }

    public func update(_ text: String, animate: Bool) {
        var style = StreamTuning.current.reasoning
        if place == .code {
            style = StreamTuning.current.code
            style.unit = .letter
        }
        arrival.update(text, style: style, animate: animate,
                       reducedMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion, at: CACurrentMediaTime(), reset: !animate)
    }

    public func advance() { arrival.advance(to: CACurrentMediaTime()) }

    public func draw(_ glyphs: NSRange, at origin: NSPoint, in manager: NSLayoutManager, drawSettled: (NSRange) -> Void) {
        guard let range = arrival.range, range.length > 0, let context = NSGraphicsContext.current?.cgContext,
              let storage = manager.textStorage, NSMaxRange(range) <= storage.length
        else { return drawSettled(glyphs) }
        let arriving = NSIntersectionRange(manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil), glyphs)
        guard arriving.length > 0 else { return drawSettled(glyphs) }
        if arriving.location > glyphs.location { drawSettled(NSRange(location: glyphs.location, length: arriving.location - glyphs.location)) }
        let time = CACurrentMediaTime()
        var next = arriving.location
        while next < NSMaxRange(arriving) {
            var line = NSRange()
            let fragment = manager.lineFragmentRect(forGlyphAt: next, effectiveRange: &line).offsetBy(dx: origin.x, dy: origin.y)
            let shared = NSIntersectionRange(line, arriving)
            guard shared.length > 0 else { break }
            next = NSMaxRange(shared)
            let baseline = fragment.minY + manager.location(forGlyphAt: shared.location).y
            withoutActuallyEscaping(drawSettled) { drawSettled in
                let arriving = MarkdownArrivingLine(
                    letters: letters(in: shared, at: origin, of: storage, manager: manager),
                    strip: CGRect(x: fragment.minX, y: baseline - fragment.maxY, width: fragment.width, height: fragment.height),
                    drawGlyphs: { context in
                        context.saveGState()
                        context.scaleBy(x: 1, y: -1)
                        context.translateBy(x: 0, y: -baseline)
                        drawSettled(shared)
                        context.restoreGState()
                    }
                )
                context.saveGState()
                context.translateBy(x: 0, y: baseline)
                context.scaleBy(x: 1, y: -1)
                arriving.draw(arrival, in: context, at: time, appearance: appearance)
                context.restoreGState()
            }
        }
        if next < NSMaxRange(glyphs) { drawSettled(NSRange(location: next, length: NSMaxRange(glyphs) - next)) }
    }

    private func letters(in glyphs: NSRange, at origin: NSPoint, of storage: NSTextStorage, manager: NSLayoutManager) -> [MarkdownArrivingLetter] {
        guard let container = manager.textContainers.first else { return [] }
        let string = storage.string as NSString
        var letters: [MarkdownArrivingLetter] = []
        for glyph in glyphs.location ..< NSMaxRange(glyphs) {
            let range = string.rangeOfComposedCharacterSequence(at: manager.characterIndexForGlyph(at: glyph))
            guard range.location != letters.last?.position, let character = string.substring(with: range).first, !character.isNewline else { continue }
            let place = manager.boundingRect(forGlyphRange: manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil), in: container)
            letters.append(.init(
                position: range.location, character: character, minX: origin.x + place.minX, maxX: origin.x + place.maxX,
                font: storage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont ?? .monospacedSystemFont(ofSize: 13, weight: .regular),
                color: storage.attribute(.foregroundColor, at: range.location, effectiveRange: nil) as? NSColor ?? .labelColor
            ))
        }
        return letters
    }
}

/// Calls `onFrame` once a display frame while it returns `true`.
@MainActor
public final class MarkdownFrameTicker: NSObject {
    private var link: CADisplayLink?
    private let onFrame: (CFTimeInterval) -> Bool

    public init(onFrame: @escaping (CFTimeInterval) -> Bool) { self.onFrame = onFrame }

    public func start(in view: NSView) {
        guard link == nil, view.window != nil else { return }
        let link = view.displayLink(target: self, selector: #selector(frame(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    public func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func frame(_ link: CADisplayLink) {
        if !onFrame(link.targetTimestamp) { stop() }
    }
}
