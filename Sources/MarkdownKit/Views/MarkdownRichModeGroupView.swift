import AppKit
import QuartzCore
import ThemeKit

@MainActor
final class MarkdownRichModeGroupView: NSView {
    let previewButton = MarkdownRichSegmentButton()
    let sourceButton = MarkdownRichSegmentButton()
    private(set) var selectedFrame = NSRect.zero
    private let indicator = CALayer()
    private var selectedSource = false
    private var hasSelection = false

    /// The UI library's small `Segmented`, a little lower to stand beside the toolbar's buttons.
    static var font: NSFont { .app(ofSize: 12, weight: .medium) }
    private static let itemHeight: CGFloat = 22
    private static let itemPadding: CGFloat = 8
    private static let itemRadius: CGFloat = 5
    private static let trackPadding: CGFloat = 3

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        indicator.cornerRadius = Self.itemRadius
        indicator.cornerCurve = .continuous
        layer?.addSublayer(indicator)
        previewButton.wantsLayer = true
        sourceButton.wantsLayer = true
        addSubview(previewButton)
        addSubview(sourceButton)
        setAccessibilityRole(.radioGroup)
        setAccessibilityLabel("HTML preview mode")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    var measuredSize: NSSize {
        NSSize(width: buttonWidth(previewButton) + buttonWidth(sourceButton) + Self.trackPadding * 2,
               height: Self.itemHeight + Self.trackPadding * 2)
    }

    func select(source: Bool, animated: Bool) {
        let changed = hasSelection && selectedSource != source
        selectedSource = source
        previewButton.isSelected = !source
        sourceButton.isSelected = source
        updateIndicator(animated: animated && changed)
        hasSelection = true
    }

    func resetSelection() {
        hasSelection = false
        indicator.removeAllAnimations()
    }

    override func layout() {
        super.layout()
        let previewWidth = buttonWidth(previewButton)
        previewButton.frame = NSRect(x: Self.trackPadding, y: Self.trackPadding, width: previewWidth, height: Self.itemHeight)
        sourceButton.frame = NSRect(x: previewButton.frame.maxX, y: Self.trackPadding, width: buttonWidth(sourceButton), height: Self.itemHeight)
        updateIndicator(animated: false)
    }

    override func draw(_: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8)
        MarkdownStyle.layoutBackground.setFill()
        path.fill()
        MarkdownStyle.controlBackground.setStroke()
        path.lineWidth = 1
        path.stroke()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateIndicator(animated: false)
        needsDisplay = true
    }

    private func buttonWidth(_ button: NSButton) -> CGFloat {
        (button.title as NSString).size(withAttributes: [.font: Self.font]).width + Self.itemPadding * 2
    }

    private func updateIndicator(animated: Bool) {
        let target = selectedSource ? sourceButton.frame : previewButton.frame
        guard target.width > 0 else { return }
        let previous = indicator.presentation()?.frame ?? indicator.frame
        selectedFrame = target
        effectiveAppearance.performAsCurrentDrawingAppearance {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            indicator.frame = target
            indicator.backgroundColor = MarkdownRichPreviewColors.selected.usingColorSpace(.sRGB)?.cgColor
            CATransaction.commit()
        }
        // Relayout must not remove a selection animation that was just started.
        guard animated else { return }
        indicator.removeAnimation(forKey: "markdown.rich.segment")
        guard window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let position = CABasicAnimation(keyPath: "position")
        position.fromValue = NSValue(point: NSPoint(x: previous.midX, y: previous.midY))
        position.toValue = NSValue(point: NSPoint(x: target.midX, y: target.midY))
        let size = CABasicAnimation(keyPath: "bounds.size")
        size.fromValue = NSValue(size: previous.size)
        size.toValue = NSValue(size: target.size)
        let animation = CAAnimationGroup()
        animation.animations = [position, size]
        animation.duration = 0.24
        animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
        indicator.add(animation, forKey: "markdown.rich.segment")
    }
}

@MainActor
final class MarkdownRichSegmentButton: NSButton {
    var isSelected = false { didSet { setAccessibilityValue(isSelected); needsDisplay = true } }
    var onFocusChanged: ((Bool) -> Void)?
    var onMove: ((Bool) -> Void)?
    override var isFlipped: Bool { true }
    convenience init() { self.init(frame: .zero) }
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        bezelStyle = .inline
        focusRingType = .default
        setAccessibilityRole(.radioButton)
    }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func draw(_: NSRect) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let font = MarkdownRichModeGroupView.font
        let height = font.ascender - font.descender
        (title as NSString).draw(in: NSRect(x: 0, y: (bounds.height - height) / 2, width: bounds.width, height: height), withAttributes: [.font: font, .foregroundColor: isSelected ? MarkdownStyle.text : MarkdownStyle.secondaryText, .paragraphStyle: paragraph])
    }
    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted { onFocusChanged?(true) }
        return accepted
    }
    override func resignFirstResponder() -> Bool {
        let accepted = super.resignFirstResponder()
        if accepted { onFocusChanged?(false) }
        return accepted
    }
    override func keyDown(with event: NSEvent) {
        if event.modifierFlags.intersection([.command, .control, .option]).isEmpty, [123, 124].contains(event.keyCode) {
            onMove?(event.keyCode == 124)
            return
        }
        super.keyDown(with: event)
    }
}

@MainActor
enum MarkdownRichPreviewColors {
    static let selected = NSColor.themed("MarkdownRichSelected") { $0.content.richSelected }
}
