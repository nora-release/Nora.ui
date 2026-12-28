import AppKit
import QuartzCore

@MainActor
final class MarkdownHTMLLoadingView: NSView {
    private let sheen = CAGradientLayer()
    private let badge = NSVisualEffectView()
    private let label = MarkdownNativeLabel(labelWithString: "Preparing preview…")
    private let network = MarkdownHTMLNetworkView()
    private var motionObserver: NSObjectProtocol?

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.masksToBounds = true
        sheen.startPoint = CGPoint(x: 0, y: 0.5)
        sheen.endPoint = CGPoint(x: 1, y: 0.5)
        layer?.addSublayer(sheen)
        badge.material = .popover
        badge.blendingMode = .withinWindow
        badge.state = .active
        badge.wantsLayer = true
        badge.layer?.cornerRadius = 12
        badge.layer?.masksToBounds = true
        badge.layer?.borderWidth = 1
        label.font = MarkdownFont.body(ofSize: 12)
        label.textColor = MarkdownStyle.descriptionText
        badge.addSubview(network)
        badge.addSubview(label)
        addSubview(badge)
        setAccessibilityElement(true)
        setAccessibilityRole(.progressIndicator)
        setAccessibilityLabel(label.stringValue)
        label.setAccessibilityElement(false)
        badge.setAccessibilityElement(false)
        motionObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.updateAnimation() } }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    isolated deinit {
        if let motionObserver { NSWorkspace.shared.notificationCenter.removeObserver(motionObserver) }
    }

    func setLoading(_ loading: Bool) {
        isHidden = !loading
        updateAnimation()
    }

    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); updateAnimation() }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let labelSize = (label.stringValue as NSString).size(withAttributes: [.font: MarkdownFont.body(ofSize: 12)])
        badge.frame = NSRect(x: 12, y: 12, width: 6 + 16 + 8 + labelSize.width + 10, height: max(16, labelSize.height) + 8)
        network.frame = NSRect(x: 6, y: (badge.bounds.height - 16) / 2, width: 16, height: 16)
        label.frame = NSRect(x: 30, y: (badge.bounds.height - labelSize.height) / 2, width: labelSize.width, height: labelSize.height)
        effectiveAppearance.performAsCurrentDrawingAppearance {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            sheen.frame = NSRect(x: -2 * bounds.width, y: 0, width: 2 * bounds.width, height: bounds.height)
            sheen.colors = [NSColor.clear.cgColor, MarkdownStyle.text.withAlphaComponent(0.04).cgColor, NSColor.clear.cgColor]
            badge.layer?.backgroundColor = MarkdownStyle.surface.cgColor
            badge.layer?.borderColor = MarkdownStyle.border.cgColor
            CATransaction.commit()
        }
        network.needsLayout = true
        updateAnimation()
    }

    override func hitTest(_: NSPoint) -> NSView? { nil }

    private func updateAnimation() {
        let active = !isHidden && window != nil && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        network.setAnimating(active)
        guard active else { sheen.removeAllAnimations(); return }
        guard sheen.animation(forKey: "markdown.html.sheen") == nil, bounds.width > 0 else { return }
        let animation = CABasicAnimation(keyPath: "transform.translation.x")
        animation.fromValue = 0
        animation.toValue = 4 * bounds.width
        animation.duration = 1.6
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(controlPoints: 0.645, 0.045, 0.355, 1)
        sheen.add(animation, forKey: "markdown.html.sheen")
    }
}

/// The 3×3 network glyph used by HtmlPreview's 16px loading badge.
@MainActor
private final class MarkdownHTMLNetworkView: NSView {
    private let lines = CAShapeLayer()
    private let ring = CAShapeLayer()
    private let core = CALayer()
    private var nodes: [CALayer] = (0 ..< 9).map { _ in CALayer() }
    private var particles: [CALayer] = (0 ..< 3).map { _ in CALayer() }
    private var isAnimating = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.addSublayer(lines)
        for node in nodes { layer?.addSublayer(node) }
        for particle in particles { layer?.addSublayer(particle) }
        layer?.addSublayer(core)
        layer?.addSublayer(ring)
        setAccessibilityElement(false)
    }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        let scale = bounds.width / 100
        var color = NSColor.clear.cgColor
        effectiveAppearance.performAsCurrentDrawingAppearance {
            color = MarkdownStyle.secondaryText.usingColorSpace(.sRGB)?.cgColor ?? NSColor.clear.cgColor
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let path = CGMutablePath()
        for column in 0 ..< 2 { for from in 0 ..< 3 { for to in 0 ..< 3 {
            path.move(to: CGPoint(x: CGFloat(25 + column * 25) * scale, y: CGFloat(25 + from * 25) * scale))
            path.addLine(to: CGPoint(x: CGFloat(50 + column * 25) * scale, y: CGFloat(25 + to * 25) * scale))
        } } }
        lines.frame = bounds
        lines.path = path
        lines.fillColor = nil
        lines.strokeColor = color
        lines.lineWidth = 0.5 * scale
        lines.opacity = 0.3
        for (index, node) in nodes.enumerated() {
            let size = max(6 * scale, 2)
            node.frame = NSRect(x: CGFloat(25 + index / 3 * 25) * scale - size / 2, y: CGFloat(25 + index % 3 * 25) * scale - size / 2, width: size, height: size)
            node.cornerRadius = size / 2
            node.backgroundColor = color
            node.opacity = 0.3
        }
        for particle in particles {
            let size = max(3 * scale, 1.5)
            particle.frame = NSRect(x: 25 * scale - size / 2, y: 50 * scale - size / 2, width: size, height: size)
            particle.cornerRadius = size / 2
            particle.backgroundColor = color
            particle.opacity = 0.5
        }
        core.frame = NSRect(x: 47 * scale, y: 47 * scale, width: 6 * scale, height: 6 * scale)
        core.backgroundColor = color
        core.opacity = 0.5
        ring.frame = bounds.insetBy(dx: 10 * scale, dy: 10 * scale)
        ring.path = CGPath(ellipseIn: ring.bounds, transform: nil)
        ring.strokeColor = color
        ring.fillColor = nil
        ring.lineWidth = scale
        ring.lineDashPattern = [NSNumber(value: Double(2 * scale)), NSNumber(value: Double(2 * scale))]
        ring.opacity = 0.4
        CATransaction.commit()
        updateAnimations()
    }

    func setAnimating(_ animating: Bool) { isAnimating = animating; updateAnimations() }

    private func updateAnimations() {
        let layers = nodes + particles + [core, ring]
        guard isAnimating else { for item in layers { item.removeAllAnimations() }; return }
        guard nodes[0].animation(forKey: "pulse") == nil else { return }
        for (index, node) in nodes.enumerated() {
            node.add(pulse(values: [0.3, 1, 0.3], delay: Double(index) * 0.2), forKey: "pulse")
        }
        for (index, particle) in particles.enumerated() {
            let move = CABasicAnimation(keyPath: "transform.translation.x")
            move.fromValue = 0
            move.toValue = bounds.width / 2
            move.duration = 2
            move.repeatCount = .infinity
            move.beginTime = CACurrentMediaTime() + Double(index) * 0.6
            move.timingFunction = CAMediaTimingFunction(name: .default)
            particle.add(move, forKey: "flow")
            particle.add(pulse(values: [0.5, 1, 0.5], delay: Double(index) * 0.6), forKey: "pulse")
        }
        core.add(pulse(values: [0.5, 1, 0.5], delay: 0), forKey: "pulse")
        let breath = CAKeyframeAnimation(keyPath: "transform.scale")
        breath.values = [0.8, 1, 0.8]
        breath.duration = 2
        breath.repeatCount = .infinity
        breath.timingFunctions = [CAMediaTimingFunction(name: .default), CAMediaTimingFunction(name: .default)]
        core.add(breath, forKey: "breath")
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = CGFloat.pi * 2
        spin.duration = 20
        spin.repeatCount = .infinity
        spin.timingFunction = CAMediaTimingFunction(name: .linear)
        ring.add(spin, forKey: "spin")
    }

    private func pulse(values: [Double], delay: TimeInterval) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: "opacity")
        animation.values = values
        animation.duration = 2
        animation.repeatCount = .infinity
        animation.beginTime = CACurrentMediaTime() + delay
        animation.timingFunctions = [CAMediaTimingFunction(name: .default), CAMediaTimingFunction(name: .default)]
        return animation
    }
}
