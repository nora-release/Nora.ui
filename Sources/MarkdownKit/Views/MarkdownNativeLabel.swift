import AppKit
import CoreText

@MainActor
public final class MarkdownNativeLabel: NSTextField {
    public override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        isEditable = false
        isSelectable = false
        drawsBackground = false
        maximumNumberOfLines = 1
        alignment = .left
        cell?.wraps = false
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func draw(_: NSRect) {
        guard bounds.width > 0, bounds.height > 0,
              let context = NSGraphicsContext.current?.cgContext else { return }
        var color = NSColor.clear
        effectiveAppearance.performAsCurrentDrawingAppearance {
            color = (textColor ?? MarkdownStyle.text).usingColorSpace(.sRGB) ?? .clear
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font ?? MarkdownFont.body(ofSize: 12),
            .foregroundColor: color,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: stringValue, attributes: attributes) as CFAttributedString)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        var displayedLine = line
        if width > Double(bounds.width) {
            let truncation: CTLineTruncationType?
            switch lineBreakMode {
            case .byTruncatingHead: truncation = .start
            case .byTruncatingMiddle: truncation = .middle
            case .byTruncatingTail: truncation = .end
            default: truncation = nil
            }
            if let truncation {
                let token = CTLineCreateWithAttributedString(NSAttributedString(string: "…", attributes: attributes) as CFAttributedString)
                if let truncated = CTLineCreateTruncatedLine(line, Double(bounds.width), truncation, token) {
                    displayedLine = truncated
                }
            }
        }
        let flush: CGFloat = alignment == .right ? 1 : alignment == .center ? 0.5 : 0
        let x = bounds.minX + CGFloat(CTLineGetPenOffsetForFlush(displayedLine, flush, Double(bounds.width)))
        let isFlipped = NSGraphicsContext.current?.isFlipped == true
        let baseline = bounds.midY + (isFlipped ? 1 : -1) * (ascent - descent) / 2
        context.saveGState()
        defer { context.restoreGState() }
        context.clip(to: bounds)
        context.setTextDrawingMode(.fill)
        context.textMatrix = isFlipped ? CGAffineTransform(scaleX: 1, y: -1) : .identity
        context.textPosition = CGPoint(x: x, y: baseline)
        CTLineDraw(displayedLine, context)
    }
}
