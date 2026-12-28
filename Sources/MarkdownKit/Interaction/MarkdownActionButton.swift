import AppKit
import Hugeicons
import QuartzCore
import SwiftUI
import ThemeKit

/// A button over Markdown and in the timeline's rows, drawn as the UI library's `ActionIcon`, or as
/// its `Button` when it shows its title. A list of many rows cannot afford to host those, and
/// the library is built on this package, so it draws them itself; the library's tests hold the two
/// to the same picture.
@MainActor
public class MarkdownActionButton: NSButton {
    public var onFocusChanged: ((Bool) -> Void)?
    public var onCopyFeedbackChanged: ((Bool) -> Void)?
    public var variant = MarkdownButtonVariant.borderless { didSet { updateVisualState(animated: false) } }
    /// How large it is while it shows its title; its frame is its owner's to set.
    public var size = MarkdownButtonSize.small { didSet { needsDisplay = true } }
    /// Keeps a fill, as while what it opened is shown.
    public var isActive = false { didSet { updateVisualState(animated: false) } }
    public var isDestructive = false { didSet { updateVisualState(animated: false) } }
    public var isLoading = false {
        didSet {
            spinner.isHidden = !isLoading
            spinner.isLoading = isLoading
            MarkdownVisibility.setOpacity(isEnabled && !isLoading ? 1 : 0.5, for: self, duration: 0)
            updateVisualState(animated: false)
            needsLayout = true
        }
    }
    public override var title: String {
        get { super.title }
        set {
            // AppKit has a button that shows only its image show a title it is given as well.
            let position = imagePosition
            super.title = newValue
            imagePosition = position
        }
    }
    /// Whether it shows its title decides its colours.
    public override var imagePosition: NSControl.ImagePosition { didSet { updateVisualState(animated: false) } }
    public private(set) var isShowingCopyFeedback = false
    var copyFeedbackDuration: Duration = .seconds(2)
    private let spinner = MarkdownLoadingGlyphView()
    private lazy var hover = MarkdownHoverTracker(view: self, region: .rect { MarkdownVisibility.interactionRect(for: $0) }) { [weak self] hovered, animated in
        guard let self else { return }
        updateVisualState(animated: animated)
        MarkdownPopups.presenter?.setTooltip(hovered ? tip : nil, for: self)
    }
    private var isHovered: Bool { hover.isHovered }
    private var copyFeedbackTask: Task<Void, Never>?
    private var visualTask: Task<Void, Never>?
    private var displayed: MarkdownButtonLook?
    private var destination: MarkdownButtonLook?
    private var tip: String?
    private var originalCopyImage: NSImage?
    private var originalAccessibilityValue: Any?
    private let focusOutline = CAShapeLayer()

    public override var isFlipped: Bool { true }
    public override var acceptsFirstResponder: Bool { MarkdownPointerFocus.acceptsFocus() }
    public override var isEnabled: Bool {
        didSet {
            MarkdownVisibility.setOpacity(isEnabled && !isLoading ? 1 : 0.5, for: self, duration: 0)
            updateVisualState(animated: false)
            updateFocusOutline(animated: false)
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        bezelStyle = .inline
        controlSize = .small
        focusRingType = .none
        wantsLayer = true
        clipsToBounds = false
        installFocusOutline()
        spinner.isHidden = true
        addSubview(spinner)
        updateVisualState(animated: false)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        copyFeedbackTask?.cancel()
        visualTask?.cancel()
    }

    public func showCopied() {
        copyFeedbackTask?.cancel()
        if !isShowingCopyFeedback {
            originalCopyImage = image
            originalAccessibilityValue = accessibilityValue()
        }
        isShowingCopyFeedback = true
        image = .hugeiconTemplate(.tick02, size: originalCopyImage?.size.width ?? 16)
        setAccessibilityValue("Copied")
        updateVisualState(animated: false)
        onCopyFeedbackChanged?(true)
        let duration = copyFeedbackDuration
        copyFeedbackTask = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: duration) } catch { return }
            self?.resetCopyFeedback()
        }
    }

    public func resetCopyFeedback() {
        copyFeedbackTask?.cancel()
        copyFeedbackTask = nil
        guard isShowingCopyFeedback else { return }
        isShowingCopyFeedback = false
        image = originalCopyImage
        setAccessibilityValue(originalAccessibilityValue)
        originalCopyImage = nil
        originalAccessibilityValue = nil
        updateVisualState(animated: false)
        onCopyFeedbackChanged?(false)
    }

    public override func layout() {
        super.layout()
        spinner.frame = NSRect(x: bounds.midX - 6, y: bounds.midY - 6, width: 12, height: 12)
        updateFocusOutline(animated: false)
    }

    /// Shown by the UI library's tooltip rather than AppKit's.
    public override var toolTip: String? {
        get { tip }
        set {
            tip = newValue
            setAccessibilityHelp(newValue)
        }
    }

    public override func mouseDown(with event: NSEvent) {
        MarkdownPopups.presenter?.setTooltip(nil, for: self)
        super.mouseDown(with: event)
    }

    private var showsTitle: Bool { imagePosition != .imageOnly && !title.isEmpty }

    private var cornerRadius: CGFloat {
        if variant == .overlay { return bounds.height / 2 }
        return showsTitle || bounds.height > 24 ? 6 : 4
    }

    /// The width its icon and title take with the room beside them.
    public var fittingWidth: CGFloat {
        size.width(title: showsTitle ? title : "", icon: image?.size.width ?? 0)
    }

    public override func draw(_: NSRect) {
        guard !bounds.isEmpty else { return }
        let look = displayed ?? look(for: .rest)
        if look.scale != 1, let context = NSGraphicsContext.current?.cgContext {
            context.translateBy(x: bounds.midX, y: bounds.midY)
            context.scaleBy(x: look.scale, y: look.scale)
            context.translateBy(x: -bounds.midX, y: -bounds.midY)
        }
        if look.fill.alphaComponent > 0 {
            look.fill.setFill()
            outline(inset: 0).fill()
        }
        if look.border.alphaComponent > 0 {
            look.border.setStroke()
            outline(inset: 0.5).stroke()
        }
        guard !isLoading else { return }
        drawContent(tint: look.ink)
    }

    private func outline(inset: CGFloat) -> NSBezierPath {
        let rect = bounds.insetBy(dx: inset, dy: inset)
        let style: RoundedCornerStyle = cornerRadius * 2 >= bounds.height ? .circular : .continuous
        return NSBezierPath(cgPath: Path(roundedRect: rect, cornerRadius: max(0, cornerRadius - inset), style: style).cgPath)
    }

    private func drawContent(tint: NSColor) {
        let glyph = image?.size ?? .zero
        let text = showsTitle ? title as NSString : ""
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [.font: size.titleFont, .foregroundColor: tint, .paragraphStyle: paragraph]
        let gap: CGFloat = image != nil && text.length > 0 ? MarkdownButtonSize.gap : 0
        var textSize = text.size(withAttributes: attributes)
        textSize.width = min(ceil(textSize.width), max(0, bounds.width - size.padding * 2 - glyph.width - gap))
        let left = bounds.midX - (glyph.width + gap + textSize.width) / 2
        let iconTrails = imagePosition == .imageRight || imagePosition == .imageTrailing
        if let image {
            let x = iconTrails ? left + textSize.width + gap : left
            draw(image, in: NSRect(x: x, y: bounds.midY - glyph.height / 2, width: glyph.width, height: glyph.height), tint: tint)
        }
        guard text.length > 0 else { return }
        let x = iconTrails ? left : left + glyph.width + gap
        text.draw(in: NSRect(origin: NSPoint(x: x, y: (bounds.midY - textSize.height / 2).rounded(.up)), size: textSize), withAttributes: attributes)
    }

    private func draw(_ image: NSImage, in rect: NSRect, tint: NSColor) {
        guard image.isTemplate, let context = NSGraphicsContext.current?.cgContext else {
            image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            return
        }
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        tint.setFill()
        rect.fill(using: .sourceIn)
        context.endTransparencyLayer()
    }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        hover.updateTrackingArea()
    }

    public override func mouseEntered(with _: NSEvent) { hover.mouseEntered() }
    public override func mouseExited(with _: NSEvent) { hover.mouseExited() }

    public override func highlight(_ flag: Bool) {
        super.highlight(flag)
        updateVisualState()
    }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateVisualState(animated: false)
        updateFocusOutline(animated: false)
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            visualTask?.cancel()
            visualTask = nil
            MarkdownPopups.presenter?.setTooltip(nil, for: self)
        }
        updateVisualState(animated: false)
        updateFocusOutline(animated: false)
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateFocusOutline(animated: false)
    }

    private func updateVisualState(animated: Bool = true) {
        let look = look(for: !isEnabled ? .rest : isHighlighted ? .press : isHovered ? .hover : .rest)
        contentTintColor = look.ink
        spinner.tintColor = look.ink
        guard destination != look || !animated else { return }
        destination = look
        visualTask?.cancel()
        guard animated, window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion, let start = displayed else {
            displayed = look
            needsDisplay = true
            return
        }
        let clock = ContinuousClock()
        let startTime = clock.now
        visualTask = Task { @MainActor [weak self] in
            while let self, !Task.isCancelled {
                let progress = min(1, max(0, startTime.duration(to: clock.now) / .milliseconds(160)))
                displayed = start.mixed(with: look, amount: Self.buttonTiming(progress))
                needsDisplay = true
                if progress >= 1 { break }
                do { try await Task.sleep(for: .milliseconds(16)) } catch { break }
            }
        }
    }

    private func look(for state: MarkdownButtonState) -> MarkdownButtonLook {
        var look = MarkdownButtonLook.transparent
        effectiveAppearance.performAsCurrentDrawingAppearance {
            look = MarkdownButtonLook(variant: variant, state: state, isActive: isActive || isShowingCopyFeedback,
                                      isDestructive: isDestructive, showsTitle: showsTitle)
        }
        return look
    }

    private func resolved(_ color: NSColor) -> NSColor {
        var result = NSColor.clear
        effectiveAppearance.performAsCurrentDrawingAppearance { result = color.usingColorSpace(.sRGB) ?? .clear }
        return result
    }

    private static func buttonTiming(_ progress: Double) -> CGFloat {
        var lower = 0.0
        var upper = 1.0
        for _ in 0..<18 {
            let t = (lower + upper) / 2
            let x = 3 * (1 - t) * (1 - t) * t * 0.32 + t * t * t
            if x < progress { lower = t } else { upper = t }
        }
        let t = (lower + upper) / 2
        return CGFloat(3 * (1 - t) * (1 - t) * t * 0.72 + 3 * (1 - t) * t * t + t * t * t)
    }

    private func installFocusOutline() {
        guard focusOutline.superlayer !== layer else { return }
        focusOutline.name = "markdown.focus"
        focusOutline.fillColor = nil
        focusOutline.lineWidth = 2
        focusOutline.opacity = 0
        layer?.masksToBounds = false
        layer?.addSublayer(focusOutline)
    }

    private func updateFocusOutline(animated: Bool, forceVisible: Bool? = nil) {
        installFocusOutline()
        let focused = isEnabled && (forceVisible ?? (window?.firstResponder === self))
        let wasVisible = focusOutline.opacity > 0
        let radius = cornerRadius
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: -3, dy: -3), xRadius: radius + 3, yRadius: radius + 3).cgPath
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        focusOutline.frame = bounds
        focusOutline.contentsScale = window?.backingScaleFactor ?? 2
        focusOutline.strokeColor = resolved(MarkdownStyle.focusRing).cgColor
        focusOutline.path = path
        focusOutline.opacity = focused ? 1 : 0
        CATransaction.commit()
        if !focused { focusOutline.removeAllAnimations(); return }
        guard animated, !wasVisible, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let arrival = CAAnimationGroup()
        let offset = CABasicAnimation(keyPath: "path")
        offset.fromValue = NSBezierPath(roundedRect: bounds.insetBy(dx: -6, dy: -6), xRadius: radius + 6, yRadius: radius + 6).cgPath
        offset.toValue = path
        offset.duration = 0.2
        let opacity = CABasicAnimation(keyPath: "opacity")
        opacity.fromValue = 0
        opacity.toValue = 1
        opacity.duration = 0.2
        arrival.animations = [offset, opacity]
        arrival.duration = 0.2
        arrival.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1, 0.36, 1)
        focusOutline.add(arrival, forKey: "markdown.focus.arrival")
    }

    public override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted {
            updateFocusOutline(animated: true, forceVisible: true)
            onFocusChanged?(true)
        }
        return accepted
    }

    public override func resignFirstResponder() -> Bool {
        let accepted = super.resignFirstResponder()
        if accepted {
            updateFocusOutline(animated: false, forceVisible: false)
            onFocusChanged?(false)
        }
        return accepted
    }
}
