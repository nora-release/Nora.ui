import ContentKit
import Foundation

#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Debug-only panel: one row per number, live, kept per pattern.
@MainActor
public enum RevealPanel {
    public static var isEnabled: Bool {
        get { ImageRevealTuning.shared.showsDebugPanel }
        set { ImageRevealTuning.shared.showsDebugPanel = newValue }
    }
    private static var pattern: ImagePattern = .fbmBreath
    #if canImport(AppKit)
    private static var panel: NSPanel?
    #endif

    public static func noteVisible(pattern: ImagePattern) {
        self.pattern = pattern
        guard ImageRevealTuning.shared.showsDebugPanel else { return }
        #if canImport(AppKit)
        showMacPanel()
        #endif
    }

    #if canImport(AppKit)
    private static func showMacPanel() {
        if panel == nil {
            let panel = NSPanel(
                contentRect: NSRect(x: 80, y: 80, width: 320, height: 520),
                styleMask: [.titled, .closable, .utilityWindow],
                backing: .buffered,
                defer: false
            )
            panel.title = "Image reveal"
            panel.isFloatingPanel = true
            panel.contentView = RevealPanelView(frame: NSRect(x: 0, y: 0, width: 320, height: 520))
            Self.panel = panel
        }
        (panel?.contentView as? RevealPanelView)?.pattern = pattern
        panel?.orderFront(nil)
    }
    #endif
}

#if canImport(AppKit)
@MainActor
final class RevealPanelView: NSView {
    var pattern: ImagePattern = .fbmBreath { didSet { reload() } }
    private var rows: [RevealSliderRow] = []
    private let reset = NSButton(title: "Reset", target: nil, action: nil)
    private let theme = NSSegmentedControl(labels: ["Auto", "Dark", "Light"], trackingMode: .selectOne, target: nil, action: nil)

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        reset.target = self
        reset.action = #selector(resetPattern)
        theme.target = self
        theme.action = #selector(themeChanged)
        theme.selectedSegment = 0
        addSubview(theme)
        addSubview(reset)
        for spec in RevealSliderRow.specs {
            let row = RevealSliderRow(spec: spec)
            row.onChange = { [weak self] in self?.apply() }
            rows.append(row)
            addSubview(row)
        }
        reload()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layout() {
        super.layout()
        theme.frame = NSRect(x: 12, y: bounds.height - 36, width: 200, height: 24)
        reset.frame = NSRect(x: 220, y: bounds.height - 36, width: 80, height: 24)
        for (index, row) in rows.enumerated() {
            row.frame = NSRect(x: 8, y: bounds.height - 72 - CGFloat(index) * 36, width: bounds.width - 16, height: 32)
        }
    }

    private func reload() {
        let settings = ImageRevealTuning.shared.settings(for: pattern)
        for row in rows { row.show(settings) }
        reset.isHidden = !ImageRevealTuning.shared.isChanged(pattern)
        needsLayout = true
    }

    private func apply() {
        var settings = ImageRevealTuning.shared.settings(for: pattern)
        for row in rows { row.write(into: &settings) }
        ImageRevealTuning.shared.set(settings, for: pattern)
        reset.isHidden = !ImageRevealTuning.shared.isChanged(pattern)
    }

    @objc private func resetPattern() {
        ImageRevealTuning.shared.reset(pattern)
        reload()
    }

    @objc private func themeChanged() {
        ImageRevealTuning.shared.theme = [.auto, .dark, .light][max(0, theme.selectedSegment)]
    }
}

@MainActor
final class RevealSliderRow: NSView {
    struct Spec {
        var name: String
        var unit: String
        var min: Double
        var max: Double
        var key: WritableKeyPath<ImageRevealSettings, Double>
        var darkOnly: Bool
    }

    static let specs: [Spec] = [
        .init(name: "Breathing", unit: "%", min: 0, max: 300, key: \.breathing, darkOnly: false),
        .init(name: "Reveal time", unit: "ms", min: 400, max: 3000, key: \.revealMs, darkOnly: false),
        .init(name: "Dot pitch", unit: "px", min: 12, max: 36, key: \.pitch, darkOnly: false),
        .init(name: "Dot size", unit: "%", min: 5, max: 30, key: \.dotSize, darkOnly: false),
        .init(name: "Noise scale", unit: "px", min: 80, max: 360, key: \.noiseScale, darkOnly: false),
        .init(name: "Zoom in", unit: "%", min: 0, max: 30, key: \.zoom, darkOnly: false),
        .init(name: "Blur in", unit: "%", min: 0, max: 100, key: \.blur, darkOnly: false),
        .init(name: "Dispersion", unit: "%", min: 0, max: 100, key: \.dispersion, darkOnly: false),
        .init(name: "Edge bend", unit: "px", min: 0, max: 20, key: \.bend, darkOnly: false),
        .init(name: "Edge glow", unit: "%", min: 0, max: 100, key: \.edgeGlow, darkOnly: true),
        .init(name: "Dot glow", unit: "%", min: 0, max: 100, key: \.dotGlow, darkOnly: true),
    ]

    let spec: Spec
    var onChange: (() -> Void)?
    private let label = NSTextField(labelWithString: "")
    private let slider = NSSlider()
    private let value = NSTextField(labelWithString: "")

    init(spec: Spec) {
        self.spec = spec
        super.init(frame: .zero)
        label.stringValue = spec.name
        label.font = .systemFont(ofSize: 11)
        slider.minValue = spec.min
        slider.maxValue = spec.max
        slider.target = self
        slider.action = #selector(changed)
        slider.isContinuous = true
        value.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        value.alignment = .right
        addSubview(label)
        addSubview(slider)
        addSubview(value)
        let click = NSClickGestureRecognizer(target: self, action: #selector(restore))
        click.numberOfClicksRequired = 2
        addGestureRecognizer(click)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layout() {
        super.layout()
        label.frame = NSRect(x: 0, y: 6, width: 88, height: 18)
        slider.frame = NSRect(x: 90, y: 4, width: bounds.width - 160, height: 22)
        value.frame = NSRect(x: bounds.width - 66, y: 6, width: 66, height: 18)
    }

    func show(_ settings: ImageRevealSettings) {
        slider.doubleValue = settings[keyPath: spec.key]
        value.stringValue = "\(Int(slider.doubleValue.rounded()))\(spec.unit)"
        isHidden = spec.darkOnly && ImageRevealTuning.shared.theme == .light
    }

    func write(into settings: inout ImageRevealSettings) {
        settings[keyPath: spec.key] = slider.doubleValue
    }

    @objc private func changed() {
        value.stringValue = "\(Int(slider.doubleValue.rounded()))\(spec.unit)"
        onChange?()
    }

    @objc private func restore() {
        onChange?()
    }
}
#endif
