import AppKit
import ContentKit
import Hugeicons
import QuartzCore
import ThemeKit

@MainActor
public final class MarkdownLoadingGlyphView: NSView {
    public var isLoading = false { didSet { updateAnimation() } }
    public var tintColor: NSColor = MarkdownStyle.secondaryText { didSet { updateColor() } }
    var lineWidth: CGFloat = 1.5 { didSet { needsLayout = true } }
    var rotationDuration: TimeInterval = 0.6 { didSet { updateAnimation() } }
    private let glyphLayer = CAShapeLayer()
    public override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        setAccessibilityElement(false)
        installGlyph()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func layout() {
        super.layout()
        installGlyph()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        glyphLayer.frame = bounds
        let radius = max(0, min(bounds.width, bounds.height) / 2 - lineWidth / 2)
        let path = CGMutablePath()
        path.addArc(center: CGPoint(x: bounds.midX, y: bounds.midY), radius: radius, startAngle: -.pi / 4, endAngle: 5 * .pi / 4, clockwise: false)
        glyphLayer.path = path
        glyphLayer.lineWidth = lineWidth
        glyphLayer.contentsScale = window?.backingScaleFactor ?? 2
        CATransaction.commit()
        updateColor()
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        installGlyph()
        updateAnimation()
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsLayout = true
    }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateColor()
    }

    public override func hitTest(_: NSPoint) -> NSView? { nil }

    private func installGlyph() {
        guard glyphLayer.superlayer !== layer else { return }
        glyphLayer.fillColor = nil
        glyphLayer.lineCap = .round
        layer?.addSublayer(glyphLayer)
        needsLayout = true
    }

    private func updateColor() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        effectiveAppearance.performAsCurrentDrawingAppearance { glyphLayer.strokeColor = tintColor.usingColorSpace(.sRGB)?.cgColor }
        CATransaction.commit()
    }

    private func updateAnimation() {
        glyphLayer.removeAnimation(forKey: "markdown.loading")
        guard isLoading, window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let animation = CABasicAnimation(keyPath: "transform.rotation.z")
        animation.fromValue = 0
        animation.toValue = 2 * Double.pi
        animation.duration = rotationDuration
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        glyphLayer.add(animation, forKey: "markdown.loading")
    }
}

/// A file a message names, as the UI library's outlined button with the file's own icon.
@MainActor
public final class MarkdownAttachmentButton: MarkdownActionButton {
    private static let iconSize: CGFloat = 16
    public static let logicalHeight = MarkdownButtonSize.middle.height

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        size = .middle
        variant = .outlined
        imagePosition = .imageLeft
    }

    public static func preferredWidth(for name: String) -> CGFloat {
        MarkdownButtonSize.middle.width(title: name, icon: iconSize)
    }

    public func configure(attachment: MediaAttachment) {
        title = attachment.name
        toolTip = attachment.source.isEmpty ? attachment.name : attachment.source
        setAccessibilityLabel(attachment.name)
        image = MarkdownFileIcon.image(path: attachment.name, isDirectory: attachment.isDirectory, size: Self.iconSize)
    }

    public override func resetCursorRects() {
        super.resetCursorRects()
        guard isEnabled, let rect = MarkdownVisibility.cursorRect(for: self) else { return }
        addCursorRect(rect, cursor: .pointingHand)
    }
}
