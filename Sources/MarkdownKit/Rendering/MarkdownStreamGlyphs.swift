import AppKit
import ContentKit

/// Draws streamed glyphs of a ``MarkdownTextLayoutManager`` in their arriving look; the
/// rest it hands back to `drawSettled`.
@MainActor
public protocol MarkdownStreamGlyphs: AnyObject {
    func draw(_ glyphs: NSRange, at origin: NSPoint, in manager: NSLayoutManager, drawSettled: (NSRange) -> Void)
}

/// Each letter fades in while a slight blur clears: the reasoning box's text as it streams.
@MainActor
public final class MarkdownBlurInGlyphs: MarkdownStreamGlyphs {
    private var fade = TextFade(unit: .letter)

    public init() {}

    public var isAnimating: Bool { fade.isAnimating(at: CACurrentMediaTime()) }

    public func update(_ text: String, animate: Bool) {
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        fade.reducedMotion = reduced
        fade.unit = StreamTuning.current.reasoningUnit
        fade.update(text, animate: animate, at: CACurrentMediaTime())
    }

    public func prune() { fade.prune(at: CACurrentMediaTime()) }

    public func draw(_ glyphs: NSRange, at origin: NSPoint, in manager: NSLayoutManager, drawSettled: (NSRange) -> Void) {
        guard !fade.active.isEmpty, let context = NSGraphicsContext.current?.cgContext else { return drawSettled(glyphs) }
        let time = CACurrentMediaTime()
        var cursor = glyphs.location
        for item in fade.active {
            let range = NSIntersectionRange(manager.glyphRange(forCharacterRange: item.range, actualCharacterRange: nil), glyphs)
            guard range.length > 0, range.location >= cursor else { continue }
            if range.location > cursor { drawSettled(NSRange(location: cursor, length: range.location - cursor)) }
            let look = item.appearance(at: time, reducedMotion: fade.reducedMotion)
            context.saveGState()
            context.setAlpha(look.opacity)
            if look.blur > 0, let storage = manager.textStorage, item.range.location < storage.length {
                let size = (storage.attribute(.font, at: item.range.location, effectiveRange: nil) as? NSFont)?.pointSize ?? 13
                let color = storage.attribute(.foregroundColor, at: item.range.location, effectiveRange: nil) as? NSColor ?? .labelColor
                context.setShadow(offset: .zero, blur: look.blur * size * 2, color: color.cgColor)
            }
            drawSettled(range)
            context.restoreGState()
            cursor = NSMaxRange(range)
        }
        if cursor < NSMaxRange(glyphs) { drawSettled(NSRange(location: cursor, length: NSMaxRange(glyphs) - cursor)) }
    }
}

/// The last letters behind the front of streamed code show changing stand-ins, faint and
/// tinted, over the real letters kept in place and transparent.
@MainActor
final class MarkdownDecodeGlyphs: MarkdownStreamGlyphs {
    /// Letters a second the front moves past the end once the text stops growing.
    private static let closingSpeed = TextReveal.speed
    private static let pause = 0.15
    /// How many letters show stand-ins, kept until they have cleared: settled code stays so when
    /// the length in use changes.
    private var tail = StreamEffect.Decode.tail
    private var length = 0
    private lazy var front = Double(tail)
    private var lastGrowth = 0.0
    private var lastFrame = 0.0
    var isDark = false

    var isAnimating: Bool { Int(front) < length + tail }

    /// The text grew to `length` UTF-16 units while streaming.
    func grow(to length: Int) {
        let now = CACurrentMediaTime()
        if !isAnimating {
            front = Double(self.length)
            tail = StreamEffect.Decode.tail
        }
        self.length = length
        front = max(front, Double(length))
        lastGrowth = now
        lastFrame = now
    }

    func reset(length: Int) {
        self.length = length
        front = Double(length + tail)
    }

    /// Moves the front on past the end once the text has paused, until the tail clears.
    func advance(at time: Double) {
        defer { lastFrame = time }
        guard time - lastGrowth > Self.pause else { return }
        front = min(Double(length + tail), front + (time - lastFrame) * Self.closingSpeed)
    }

    func draw(_ glyphs: NSRange, at origin: NSPoint, in manager: NSLayoutManager, drawSettled: (NSRange) -> Void) {
        let head = Int(front)
        let start = max(0, head - tail)
        let characters = NSRange(location: start, length: max(0, min(length, head) - start))
        guard isAnimating, characters.length > 0, let storage = manager.textStorage, NSMaxRange(characters) <= storage.length,
              let container = manager.textContainers.first
        else { return drawSettled(glyphs) }
        let hidden = NSIntersectionRange(manager.glyphRange(forCharacterRange: characters, actualCharacterRange: nil), glyphs)
        guard hidden.length > 0 else { return drawSettled(glyphs) }
        if hidden.location > glyphs.location { drawSettled(NSRange(location: glyphs.location, length: hidden.location - glyphs.location)) }
        if NSMaxRange(hidden) < NSMaxRange(glyphs) { drawSettled(NSRange(location: NSMaxRange(hidden), length: NSMaxRange(glyphs) - NSMaxRange(hidden))) }
        let tick = StreamEffect.Decode.tick(at: CACurrentMediaTime())
        let string = storage.string as NSString
        for glyph in hidden.location ..< NSMaxRange(hidden) {
            let index = manager.characterIndexForGlyph(at: glyph)
            guard index < string.length else { continue }
            let character = Character(string.substring(with: string.rangeOfComposedCharacterSequence(at: index)))
            guard let standIn = StreamEffect.Decode.standIn(for: character, position: index, tick: tick) else { continue }
            let tint = StreamEffect.Decode.color(distance: head - index, tail: tail, dark: isDark)
            let font = storage.attribute(.font, at: index, effectiveRange: nil) as? NSFont ?? .monospacedSystemFont(ofSize: 13, weight: .regular)
            let text = NSAttributedString(string: String(standIn), attributes: [
                .font: font,
                .foregroundColor: NSColor(srgbRed: tint.red, green: tint.green, blue: tint.blue, alpha: tint.alpha),
            ])
            let rect = manager.boundingRect(forGlyphRange: NSRange(location: glyph, length: 1), in: container)
            let line = manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
            let baseline = line.minY + manager.location(forGlyphAt: glyph).y
            // Centred over the real letter, on its baseline.
            text.draw(at: NSPoint(x: origin.x + rect.midX - text.size().width / 2, y: origin.y + baseline - font.ascender))
        }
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
