import ContentKit
import CoreGraphics
import Foundation
import Metal
import QuartzCore
import ThemeKit

#if canImport(AppKit)
import AppKit
public typealias RevealPlatformView = NSView
#elseif canImport(UIKit)
import UIKit
public typealias RevealPlatformView = UIView
#endif

/// The wait and the arrival of one generated picture: dots, status, then the reveal.
@MainActor
public final class RevealBoxView: RevealPlatformView {
    public var onRetry: (() -> Void)?
    public var onOpen: (() -> Void)?

    private let metalLayer = CAMetalLayer()
    private let statusHost = RevealPlatformView()
    private let statusDim = RevealLabel()
    private let statusInk = RevealLabel()
    private let statusWindow = RevealPlatformView()
    private let retryButton = RevealButton()
    private var generation: ImageGeneration?
    private var image: CGImage?
    private var imageTexture: MTLTexture?
    private var patternTexture: MTLTexture?
    private var patternStill = false
    private var displayLink: RevealDisplayLink?
    private var revealStarted: CFTimeInterval?
    private var decodedAt: CFTimeInterval?
    private var requestStarted = CACurrentMediaTime()
    private var skipDots = false
    private var settledDrawn = false
    private var frameInFlight = false
    private var lastSize = CGSize.zero

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public func configure(_ generation: ImageGeneration) {
        let changed = self.generation?.callID != generation.callID || self.generation?.index != generation.index
        self.generation = generation
        if changed {
            image = nil
            imageTexture = nil
            revealStarted = nil
            decodedAt = nil
            skipDots = false
            settledDrawn = false
            requestStarted = CACurrentMediaTime()
            ImageRevealMemory.shared.noteLive(callID: generation.callID, startedAt: generation.startedAt)
        }
        if case let .failed(message) = generation.phase {
            statusDim.string = message
            statusInk.string = message
            statusHost.isHidden = false
            retryButton.isHidden = false
            needsLayoutChrome()
            stopLink()
            drawFrame()
            return
        }
        retryButton.isHidden = true
        statusHost.isHidden = generation.phase == .settled
        if generation.phase == .settled { settledDrawn = false }
        needsLayoutChrome()
        startLink()
        if ImageRevealTuning.shared.showsDebugPanel {
            RevealPanel.noteVisible(pattern: generation.pair.pattern)
        }
    }

    public func present(image: CGImage) {
        self.image = image
        imageTexture = RevealRenderer.shared.makeImageTexture(from: image)
        decodedAt = CACurrentMediaTime()
        let elapsed = (decodedAt! - requestStarted) * 1000
        skipDots = elapsed < ImageGenerationTiming.skipDotsWithinMs && generation?.phase != .settled
        if generation?.phase == .settled || ImageRevealMemory.shared.isSettled(callID: generation?.callID ?? "", index: generation?.index ?? 0) {
            revealStarted = CACurrentMediaTime() - 10
            statusHost.isHidden = true
        }
        startLink()
    }

    public func clear() {
        generation = nil
        image = nil
        imageTexture = nil
        stopLink()
    }

    #if canImport(AppKit)
    public override var isFlipped: Bool { true }
    public override func layout() {
        super.layout()
        layoutChrome()
    }
    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stopLink() } else { startLink() }
    }
    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        settledDrawn = false
        drawFrame()
    }
    public override func mouseDown(with event: NSEvent) {
        if image != nil, generation?.phase != .waiting { onOpen?() }
    }
    #else
    public override func layoutSubviews() {
        super.layoutSubviews()
        layoutChrome()
    }
    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopLink() } else { startLink() }
    }
    #endif

    private func setUp() {
        #if canImport(AppKit)
        wantsLayer = true
        statusWindow.wantsLayer = true
        #endif
        metalLayer.device = RevealRenderer.shared.device
        metalLayer.pixelFormat = .bgra8Unorm
        metalLayer.framebufferOnly = true
        metalLayer.isOpaque = false
        #if canImport(AppKit)
        layer?.addSublayer(metalLayer)
        statusWindow.layer?.masksToBounds = true
        #else
        layer.addSublayer(metalLayer)
        statusWindow.layer.masksToBounds = true
        #endif
        statusDim.fontSize = 13
        statusInk.fontSize = 13
        statusHost.addSubview(statusDim)
        statusWindow.addSubview(statusInk)
        statusHost.addSubview(statusWindow)
        addSubview(statusHost)
        retryButton.title = ImageGenerationTiming.retry
        retryButton.isHidden = true
        retryButton.onPress = { [weak self] in self?.onRetry?() }
        addSubview(retryButton)
        #if canImport(UIKit)
        let tap = UITapGestureRecognizer(target: self, action: #selector(opened))
        addGestureRecognizer(tap)
        #endif
    }

    #if canImport(UIKit)
    @objc private func opened() {
        if image != nil { onOpen?() }
    }
    #endif

    private func layoutChrome() {
        let statusHeight: CGFloat = statusHost.isHidden ? 0 : 28
        statusHost.frame = CGRect(x: 0, y: 0, width: bounds.width, height: statusHeight)
        metalLayer.frame = CGRect(x: 0, y: statusHeight, width: bounds.width, height: max(0, bounds.height - statusHeight))
        let scale = min(2, windowScale)
        metalLayer.contentsScale = scale
        metalLayer.drawableSize = CGSize(width: metalLayer.frame.width * scale, height: metalLayer.frame.height * scale)
        statusDim.frame = statusHost.bounds
        statusInk.frame = statusHost.bounds
        retryButton.frame = CGRect(x: 12, y: bounds.height - 36, width: 72, height: 28)
        if lastSize != bounds.size {
            lastSize = bounds.size
            patternTexture = nil
            settledDrawn = false
        }
        drawFrame()
    }

    private func needsLayoutChrome() {
        #if canImport(AppKit)
        needsLayout = true
        #else
        setNeedsLayout()
        #endif
    }

    private var windowScale: CGFloat {
        #if canImport(AppKit)
        window?.backingScaleFactor ?? 2
        #else
        window?.screen.scale ?? 2
        #endif
    }

    private func startLink() {
        guard displayLink == nil, window != nil else { return }
        displayLink = RevealDisplayLink { [weak self] in self?.tick() }
        displayLink?.start()
    }

    private func stopLink() {
        displayLink?.stop()
        displayLink = nil
    }

    private func tick() {
        updateStatus()
        drawFrame()
        if shouldStop() { stopLink() }
    }

    private func shouldStop() -> Bool {
        guard let generation else { return true }
        if case .failed = generation.phase { return true }
        if generation.phase == .settled, image != nil { return settledDrawn }
        guard let revealStarted, image != nil else { return false }
        let settings = ImageRevealTuning.shared.settings(for: generation.pair.pattern)
        let duration = reducedMotion ? ImageGenerationTiming.reducedFadeMs : settings.revealMs
        return (CACurrentMediaTime() - revealStarted) * 1000 >= duration + generation.arrivalDelayMs && settledDrawn
    }

    private func updateStatus() {
        guard let generation, generation.phase != .settled else { return }
        if case let .failed(message) = generation.phase {
            statusDim.string = message
            statusInk.string = message
            return
        }
        let elapsed = (CACurrentMediaTime() - requestStarted) * 1000
        let text = ImageGenerationTiming.status(elapsedMs: elapsed, decoded: decodedAt != nil, failed: nil)
        statusDim.string = text
        statusInk.string = text
        let period = ImageGenerationTiming.sheenPeriodMs / 1000
        let travel = CGFloat((CACurrentMediaTime().truncatingRemainder(dividingBy: period)) / period)
        let windowWidth = CGFloat(ImageGenerationTiming.sheenWindow)
        let x = travel * (statusHost.bounds.width + windowWidth) - windowWidth
        statusWindow.frame = CGRect(x: x, y: 0, width: windowWidth, height: statusHost.bounds.height)
        statusInk.frame = CGRect(x: -x, y: 0, width: statusHost.bounds.width, height: statusHost.bounds.height)
        #if canImport(AppKit)
        statusDim.alphaValue = 0.45
        #else
        statusDim.alpha = 0.45
        #endif
        if reducedMotion {
            statusWindow.isHidden = true
            statusInk.isHidden = true
        } else {
            statusWindow.isHidden = false
            statusInk.isHidden = false
        }
    }

    private func drawFrame() {
        guard !frameInFlight, let generation, RevealRenderer.shared.isAvailable,
              metalLayer.drawableSize.width > 1, metalLayer.drawableSize.height > 1,
              let drawable = metalLayer.nextDrawable()
        else { return }
        let settings = ImageRevealTuning.shared.settings(for: generation.pair.pattern)
        let box = metalLayer.frame.size
        let pitch = CGFloat(settings.pitch)
        let columns = max(1, Int((box.width / pitch).rounded(.down)))
        let rows = max(1, Int((box.height / pitch).rounded(.down)))
        if patternTexture == nil || patternTexture?.width != columns || patternTexture?.height != rows {
            patternTexture = RevealRenderer.shared.makePatternTexture(columns: columns, rows: rows)
            patternStill = false
        }
        guard let patternTexture else { return }

        let now = CACurrentMediaTime()
        let elapsed = (now - requestStarted) * 1000
        let reduced = reducedMotion
        let breathing = reduced ? 0 : settings.breathing / 100
        let time = Float(now * breathing)
        var reveal: Float = 0
        var dotsFade = Float(min(1, elapsed / ImageGenerationTiming.dotsFadeMs))
        if skipDots { dotsFade = 0 }
        if let decodedAt, image != nil {
            let wait = generation.arrivalDelayMs
            let since = (now - decodedAt) * 1000 - wait
            if since >= 0 {
                if revealStarted == nil { revealStarted = now }
                let duration = reduced || skipDots ? ImageGenerationTiming.reducedFadeMs : settings.revealMs
                let raw = min(1, max(0, since / duration))
                reveal = Float(reduced || skipDots ? raw : ImageGenerationTiming.easeReveal(raw))
                if raw >= 1 {
                    ImageRevealMemory.shared.markSettled(callID: generation.callID, index: generation.index)
                }
            }
        }
        if generation.phase == .settled { reveal = 1; dotsFade = 0; statusHost.isHidden = true }
        if case .failed = generation.phase { reveal = 0 }

        let dark = isDark
        let palette = Theme.current.palette(isDark: dark)
        let uniforms = RevealUniforms(
            boxSize: SIMD2(Float(box.width), Float(box.height)),
            pitch: Float(settings.pitch),
            time: time,
            reveal: reveal,
            pattern: Float(generation.pair.pattern.rawValue),
            revealKind: Float(generation.pair.reveal.rawValue),
            dark: dark ? 1 : 0,
            reduced: reduced ? 1 : 0,
            dotSize: Float(settings.dotSize / 100),
            noiseScale: Float(settings.noiseScale),
            zoom: Float(settings.zoom / 100),
            blur: Float(settings.blur / 50),
            dispersion: Float(settings.dispersion / 100),
            bend: Float(settings.bend),
            edgeGlow: dark ? Float(settings.edgeGlow / 100) : 0,
            dotGlow: dark ? Float(settings.dotGlow / 100) : 0,
            hasImage: imageTexture == nil ? 0 : 1,
            dotsFade: dotsFade,
            corner: 14,
            skipBlur: generation.pair.reveal.skipsSharedBlur ? 1 : 0,
            shockwave: generation.pair.reveal.sendsShockwave ? 1 : 0,
            grid: SIMD2(Float(columns), Float(rows)),
            imageAspect: image.map { Float($0.width) / Float(max($0.height, 1)) } ?? 0,
            boxColor: palette.content.layoutBackground.simd,
            inkColor: palette.label.primary.simd,
            ring0: palette.hue.blue.simd,
            ring1: palette.hue.purple.simd,
            ring2: palette.hue.pink.simd,
            ring3: palette.hue.orange.simd
        )
        let stillPattern = reduced || (patternStill && reveal >= 1)
        frameInFlight = true
        RevealRenderer.shared.draw(
            uniforms: uniforms,
            patternTexture: patternTexture,
            imageTexture: imageTexture,
            drawable: drawable,
            still: stillPattern && patternTexture.width > 0 && reveal > 0 && patternStill
        ) { [weak self] in
            guard let self else { return }
            self.frameInFlight = false
            if reduced { self.patternStill = true }
            if reveal >= 1, self.image != nil { self.settledDrawn = true }
        }
    }

    private var reducedMotion: Bool {
        #if canImport(AppKit)
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        #else
        UIAccessibility.isReduceMotionEnabled
        #endif
    }

    private var isDark: Bool {
        switch ImageRevealTuning.shared.theme {
        case .dark: return true
        case .light: return false
        case .auto:
            #if canImport(AppKit)
            return effectiveAppearance.isDark
            #else
            return traitCollection.userInterfaceStyle == .dark
            #endif
        }
    }
}

private extension ThemeColor {
    var simd: SIMD4<Float> { SIMD4(Float(red), Float(green), Float(blue), Float(alpha)) }
}

#if canImport(AppKit)
private extension NSAppearance {
    var isDark: Bool { bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
}
#endif

@MainActor
private final class RevealLabel: RevealPlatformView {
    var string = "" { didSet { refresh() } }
    var fontSize: CGFloat = 13 { didSet { refresh() } }
    #if canImport(AppKit)
    private let field = NSTextField(labelWithString: "")
    #else
    private let field = UILabel()
    #endif

    override init(frame: CGRect) {
        super.init(frame: frame)
        #if canImport(AppKit)
        field.font = .systemFont(ofSize: fontSize)
        field.textColor = .textSecondary
        field.drawsBackground = false
        #else
        field.font = .systemFont(ofSize: fontSize)
        field.textColor = .textSecondary
        #endif
        addSubview(field)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    #if canImport(AppKit)
    override func layout() { super.layout(); field.frame = bounds }
    #else
    override func layoutSubviews() { super.layoutSubviews(); field.frame = bounds }
    #endif

    private func refresh() {
        #if canImport(AppKit)
        field.stringValue = string
        field.font = .systemFont(ofSize: fontSize)
        #else
        field.text = string
        field.font = .systemFont(ofSize: fontSize)
        #endif
    }
}

@MainActor
private final class RevealButton: RevealPlatformView {
    var title = "" { didSet { refresh() } }
    var onPress: (() -> Void)?
    #if canImport(AppKit)
    private let button = NSButton(title: "", target: nil, action: nil)
    #else
    private let button = UIButton(type: .system)
    #endif

    override init(frame: CGRect) {
        super.init(frame: frame)
        #if canImport(AppKit)
        button.bezelStyle = .rounded
        button.target = self
        button.action = #selector(pressed)
        #else
        button.addTarget(self, action: #selector(pressed), for: .touchUpInside)
        #endif
        addSubview(button)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    #if canImport(AppKit)
    override func layout() { super.layout(); button.frame = bounds }
    #else
    override func layoutSubviews() { super.layoutSubviews(); button.frame = bounds }
    #endif

    @objc private func pressed() { onPress?() }

    private func refresh() {
        #if canImport(AppKit)
        button.title = title
        #else
        button.setTitle(title, for: .normal)
        #endif
    }
}

@MainActor
private final class RevealDisplayLink {
    private let tick: () -> Void
    #if canImport(AppKit)
    private var timer: Timer?
    #else
    private var link: CADisplayLink?
    #endif

    init(tick: @escaping () -> Void) { self.tick = tick }

    func start() {
        #if canImport(AppKit)
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        #else
        let link = CADisplayLink(target: self, selector: #selector(fire))
        link.add(to: .main, forMode: .common)
        self.link = link
        #endif
    }

    func stop() {
        #if canImport(AppKit)
        timer?.invalidate()
        timer = nil
        #else
        link?.invalidate()
        link = nil
        #endif
    }

    #if canImport(UIKit)
    @objc private func fire() { tick() }
    #endif
}
