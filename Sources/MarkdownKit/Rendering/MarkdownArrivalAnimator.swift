import AppKit
import ContentKit
import CoreText
import Litext
import LitextAnimation

/// Streamed answer text arrives with ``StreamTuning/answer``'s effect. What is in flight comes from
/// ``StreamArrival``, by where each letter is in the text, so a rebuild never starts one over.
/// Settled text is drawn by the label as usual.
@MainActor
final class MarkdownArrivalAnimator: LTXTextAnimator {
    /// The label's appearance, which the letters' colours are read in.
    var appearance = NSAppearance.currentDrawing()
    private var arrival = StreamArrival()
    private var baseline: String?
    private var attributed = NSAttributedString()
    private(set) var animatingRange: NSRange?

    func animateChange(_ context: LTXAnimationContext, at time: CFTimeInterval) {
        let previous = context.previousLayout.attributedString.string
        if baseline != previous { update(previous, animate: false, reducedMotion: context.prefersReducedMotion, at: time) }
        attributed = context.layout.attributedString
        update(attributed.string, animate: true, reducedMotion: context.prefersReducedMotion, at: time)
        baseline = attributed.string
        animatingRange = arrival.range
    }

    private func update(_ text: String, animate: Bool, reducedMotion: Bool, at time: CFTimeInterval) {
        arrival.update(text, style: StreamTuning.current.answer, animate: animate, reducedMotion: reducedMotion, at: time, reset: !animate)
    }

    func advance(to time: CFTimeInterval, invalidation: LTXInvalidationContext) -> Bool {
        if let animatingRange { invalidation.invalidateCharacters(in: animatingRange) }
        arrival.advance(to: time)
        animatingRange = arrival.range
        return arrival.isAnimating
    }

    var overdrawInsets: LTXInsets { LTXInsets(all: MarkdownArrivingLine.reach(of: arrival)) }

    func finish() {
        arrival = StreamArrival()
        baseline = nil
        animatingRange = nil
    }

    func draw(_ line: LTXAnimatedLine, in context: CGContext, at time: CFTimeInterval) -> Bool {
        guard let animatingRange else { return false }
        let shared = NSIntersectionRange(animatingRange, line.stringRange)
        guard shared.length > 0, NSMaxRange(shared) <= attributed.length else { return false }
        let baseline = line.baselineOrigin
        func inLine(_ context: CGContext, _ draw: (CGContext) -> Void) {
            context.saveGState()
            context.translateBy(x: 0, y: -baseline.y)
            context.textMatrix = .identity
            context.textPosition = baseline
            draw(context)
            context.restoreGState()
        }
        let arriving = MarkdownArrivingLine(
            letters: letters(in: shared, of: line), strip: line.rect.offsetBy(dx: 0, dy: -baseline.y),
            drawGlyphs: { context in inLine(context) { CTLineDraw(line.line, $0) } },
            drawBackground: { context in inLine(context) { line.drawBackground(in: $0) } }
        )
        context.saveGState()
        context.translateBy(x: 0, y: baseline.y)
        arriving.draw(arrival, in: context, at: time, appearance: appearance)
        context.restoreGState()
        return true
    }

    private func letters(in range: NSRange, of line: LTXAnimatedLine) -> [MarkdownArrivingLetter] {
        let string = attributed.string as NSString
        var letters: [MarkdownArrivingLetter] = []
        var attributes: (font: NSFont, color: NSColor)?
        var attributesEnd = range.location
        string.enumerateSubstrings(in: range, options: .byComposedCharacterSequences) { [attributed] substring, letter, _, _ in
            guard let character = substring?.first, !character.isNewline else { return }
            if attributes == nil || letter.location >= attributesEnd {
                var run = NSRange()
                let values = attributed.attributes(at: letter.location, effectiveRange: &run)
                attributes = (values[.font] as? NSFont ?? .systemFont(ofSize: 14), values[.foregroundColor] as? NSColor ?? .labelColor)
                attributesEnd = NSMaxRange(run)
            }
            guard let attributes else { return }
            let start = line.baselineOrigin.x + CTLineGetOffsetForStringIndex(line.line, letter.location, nil)
            let end = line.baselineOrigin.x + CTLineGetOffsetForStringIndex(line.line, NSMaxRange(letter), nil)
            letters.append(.init(position: letter.location, character: character, minX: min(start, end), maxX: max(start, end),
                                 font: attributes.font, color: attributes.color))
        }
        return letters
    }
}
