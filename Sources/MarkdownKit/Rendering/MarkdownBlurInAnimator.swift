import AppKit
import ContentKit
import CoreText
import Litext
import LitextAnimation

/// Streamed answer text fades in by word (``StreamTuning/answerUnit``) while a slight blur clears, sharp before it is
/// fully opaque. Birth times come from ``TextFade``, keyed by where each word
/// starts, so a rebuild never restarts one. Settled text is drawn by the label as usual.
@MainActor
final class MarkdownBlurInAnimator: LTXTextAnimator {
    private var fade = TextFade(unit: .word)
    private var baseline: String?
    private var attributed = NSAttributedString()
    private var cachedRange: NSRange?

    func animateChange(_ context: LTXAnimationContext, at time: CFTimeInterval) {
        let previous = context.previousLayout.attributedString.string
        if baseline != previous { fade.update(previous, animate: false, at: time, reset: true) }
        fade.reducedMotion = context.prefersReducedMotion
        fade.unit = StreamTuning.current.answerUnit
        attributed = context.layout.attributedString
        fade.update(attributed.string, animate: true, at: time)
        baseline = attributed.string
        updateRange()
    }

    func advance(to time: CFTimeInterval, invalidation: LTXInvalidationContext) -> Bool {
        for item in fade.active { invalidation.invalidateCharacters(in: item.range) }
        let count = fade.active.count
        fade.prune(at: time)
        if fade.active.count != count { updateRange() }
        return !fade.active.isEmpty
    }

    var animatingRange: NSRange? { cachedRange }

    /// The blur reaches a little past each glyph.
    var overdrawInsets: LTXInsets { LTXInsets(all: 4) }

    func finish() {
        fade = TextFade(unit: .word)
        baseline = nil
        cachedRange = nil
    }

    func draw(_ line: LTXAnimatedLine, in context: CGContext, at time: CFTimeInterval) -> Bool {
        guard let range = cachedRange, NSIntersectionRange(range, line.stringRange).length > 0 else { return false }
        var bands: [(minX: CGFloat, maxX: CGFloat, location: Int, look: StreamEffect.BlurIn.Appearance)] = []
        for item in fade.active {
            let shared = NSIntersectionRange(item.range, line.stringRange)
            guard shared.length > 0 else { continue }
            let start = CTLineGetOffsetForStringIndex(line.line, shared.location, nil)
            let end = CTLineGetOffsetForStringIndex(line.line, NSMaxRange(shared), nil)
            bands.append((line.baselineOrigin.x + min(start, end), line.baselineOrigin.x + max(start, end), shared.location,
                          item.appearance(at: time, reducedMotion: fade.reducedMotion)))
        }
        guard !bands.isEmpty else { return false }
        bands.sort { $0.minX < $1.minX }
        let reach = overdrawInsets.top
        let strip = line.rect.insetBy(dx: 0, dy: -reach)
        // Settled glyphs on the line, between the words still arriving.
        var settled: [CGRect] = []
        var cursor = strip.minX - reach
        for band in bands {
            if band.minX > cursor { settled.append(CGRect(x: cursor, y: strip.minY, width: band.minX - cursor, height: strip.height)) }
            cursor = max(cursor, band.maxX)
        }
        settled.append(CGRect(x: cursor, y: strip.minY, width: max(0, strip.maxX + reach - cursor), height: strip.height))
        context.saveGState()
        context.clip(to: settled)
        line.draw(in: context)
        context.restoreGState()
        for band in bands where band.look.opacity > 0 && band.maxX > band.minX {
            context.saveGState()
            context.clip(to: CGRect(x: band.minX, y: strip.minY, width: band.maxX - band.minX, height: strip.height))
            context.setAlpha(band.look.opacity)
            if band.look.blur > 0 {
                let size = (attributed.attribute(.font, at: band.location, effectiveRange: nil) as? NSFont)?.pointSize ?? 14
                let color = attributed.attribute(.foregroundColor, at: band.location, effectiveRange: nil) as? NSColor ?? .labelColor
                // A Core Graphics shadow's blur is about twice the CSS radius.
                context.setShadow(offset: .zero, blur: band.look.blur * size * 2, color: color.cgColor)
            }
            line.draw(in: context)
            context.restoreGState()
        }
        return true
    }

    private func updateRange() {
        guard let first = fade.active.first else {
            cachedRange = nil
            return
        }
        let end = fade.active.map { NSMaxRange($0.range) }.max() ?? NSMaxRange(first.range)
        cachedRange = NSRange(location: first.range.location, length: end - first.range.location)
    }
}
