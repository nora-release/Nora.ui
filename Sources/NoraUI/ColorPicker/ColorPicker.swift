import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's ColorPicker (MIT, see LICENSE).

/// How a colour picker's trigger looks.
public enum ColorPickerTrigger: String, CaseIterable, Sendable {
    /// A tile of the colour.
    case swatch
    /// An input-like control with the hex, the alpha and a caret, for forms.
    case field
    /// A pill, for toolbars.
    case chip
}

/// Picks a colour, given and told as lowercase hex: from an area of saturation and brightness with
/// hue and alpha sliders, from the screen, as HEX, RGB or HSL, or from presets and recent colours.
public struct ColorPicker<Label: View>: View {
    private let value: Binding<String>?
    private let alpha: Bool
    private let presets: [String]
    private let recent: Bool
    private let size: InputSize
    private let trigger: ColorPickerTrigger
    private let disabled: Bool
    private let onChange: ((String) -> Void)?
    private let onChangeComplete: ((String) -> Void)?
    private let label: Label?
    private var labelRadius: CGFloat = 8

    @State private var model: ColorPickerModel
    @State private var presenter = PopupCardPresenter()
    @FocusState private var focused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formLink) private var formLink

    /// A picker opened by a view of your own.
    ///
    /// - Parameters:
    ///   - value: The colour as hex, kept by you; empty is no colour. Else it starts at `defaultValue`.
    ///   - alpha: Lets the colour be seen through; the hex then has 8 digits.
    ///   - defaultFormat: How the panel writes the colour at first.
    ///   - presets: Colours to pick from in the panel.
    ///   - recent: Offers the colours picked since the app started.
    ///   - disabled: Greys it out and stops it.
    ///   - onChange: Called with each new colour, as it is dragged.
    ///   - onChangeComplete: Called with the colour once the drag is over or a field is done.
    ///   - label: What opens the panel.
    public init(
        value: Binding<String>? = nil,
        defaultValue: String = "#000000",
        alpha: Bool = false,
        defaultFormat: ColorPickerFormat = .hex,
        presets: [String] = [],
        recent: Bool = true,
        disabled: Bool = false,
        onChange: ((String) -> Void)? = nil,
        onChangeComplete: ((String) -> Void)? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            value: value, defaultValue: defaultValue, alpha: alpha, defaultFormat: defaultFormat, presets: presets,
            recent: recent, size: .middle, trigger: .swatch, disabled: disabled, onChange: onChange,
            onChangeComplete: onChangeComplete, custom: label()
        )
    }

    fileprivate init(
        value: Binding<String>?, defaultValue: String, alpha: Bool, defaultFormat: ColorPickerFormat, presets: [String],
        recent: Bool, size: InputSize, trigger: ColorPickerTrigger, disabled: Bool, onChange: ((String) -> Void)?,
        onChangeComplete: ((String) -> Void)?, custom: Label?
    ) {
        self.value = value
        self.alpha = alpha
        self.presets = presets
        self.recent = recent
        self.size = size
        self.trigger = trigger
        self.disabled = disabled
        self.onChange = onChange
        self.onChangeComplete = onChangeComplete
        label = custom
        _model = State(initialValue: ColorPickerModel(hex: value?.wrappedValue ?? defaultValue, format: defaultFormat))
    }

    public var body: some View {
        Group {
            if let label {
                opener(RoundedRectangle(cornerRadius: labelRadius, style: .continuous)) { label }
            } else {
                switch trigger {
                case .swatch, .field:
                    opener(RoundedRectangle(cornerRadius: trigger == .field ? InputMetrics.radius(size) : 8, style: .continuous)) { face }
                case .chip:
                    opener(Capsule()) { face }
                }
            }
        }
        .onChange(of: value?.wrappedValue) { _, hex in if let hex { model.take(hex) } }
        .onChange(of: isOn) { _, now in if !now { presenter.close() } }
        .onChange(of: model.shape) { _, _ in if presenter.isOpen { place() } }
        .onChange(of: formLink?.focusRequest) { _, _ in focused = true }
        .onAppear { formLink?.tracksFocus = true }
        .onDisappear { presenter.dismiss() }
    }

    /// The corners of a view of your own that opens it, which the ring round it follows.
    func labelRadius(_ radius: CGFloat) -> ColorPicker {
        var picker = self
        picker.labelRadius = radius
        return picker
    }

    private var face: ColorTriggerFace {
        ColorTriggerFace(
            hex: value?.wrappedValue ?? model.hex, alpha: alpha ? model.hsva.a : nil, trigger: trigger, size: size
        )
    }

    private func opener(_ shape: some InsettableShape, @ViewBuilder content: () -> some View) -> some View {
        content()
            .modifier(PopupTrigger(
                shape: shape, isOn: isOn, focused: $focused, keys: [.space, .return],
                anchor: { presenter.anchor = $0 }, show: show, toggle: { presenter.isOpen ? presenter.close() : show() }
            ))
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Pick colour")
            .accessibilityValue(model.hex.isEmpty ? "No colour" : model.hex)
            .accessibilityAction { if isOn { show() } }
    }

    private var isOn: Bool { isEnabled && !disabled }

    private func show() {
        guard isOn, !presenter.isOpen else { return }
        model.alpha = alpha
        model.presets = presets
        model.showsRecent = recent
        if let value { model.take(value.wrappedValue) }
        model.changed = { hex in
            value?.wrappedValue = hex
            onChange?(hex)
        }
        model.completed = { onChangeComplete?($0) }
        presenter.acceptsKey = true
        presenter.closesOnHoverEnd = false
        presenter.onClose = { formLink?.blurred() }
        place()
        guard presenter.isOpen else { return }
        presenter.takeKeyboard()
        model.open()
    }

    private func place() {
        let panel = ColorPanel(model: model) { Task { await pickFromScreen() } }
        let card = PopoverCard(content: panel, arrow: false, model: presenter.model, padding: 16, radius: 16)
        presenter.open(AnyView(card), placement: .bottomLeft, gap: PopoverMetrics.gap)
    }

    private func pickFromScreen() async {
        guard !presenter.isHeld else { return }
        presenter.isHeld = true
        let picked = await NSColorSampler().sample()?.usingColorSpace(.sRGB)
        presenter.isHeld = false
        presenter.takeKeyboard()
        guard let picked else { return }
        model.apply(HSVA(
            red: picked.redComponent, green: picked.greenComponent, blue: picked.blueComponent,
            alpha: model.hsva.a, fallbackHue: model.hsva.h
        ))
    }
}

extension ColorPicker where Label == EmptyView {
    /// A picker opened by a tile, a field or a pill of the colour.
    ///
    /// - Parameters:
    ///   - value: The colour as hex, kept by you; empty is no colour. Else it starts at `defaultValue`.
    ///   - alpha: Lets the colour be seen through; the hex then has 8 digits.
    ///   - defaultFormat: How the panel writes the colour at first.
    ///   - presets: Colours to pick from in the panel.
    ///   - recent: Offers the colours picked since the app started.
    ///   - size: The trigger's size.
    ///   - trigger: How the trigger looks.
    ///   - disabled: Greys it out and stops it.
    ///   - onChange: Called with each new colour, as it is dragged.
    ///   - onChangeComplete: Called with the colour once the drag is over or a field is done.
    public init(
        value: Binding<String>? = nil,
        defaultValue: String = "#000000",
        alpha: Bool = false,
        defaultFormat: ColorPickerFormat = .hex,
        presets: [String] = [],
        recent: Bool = true,
        size: InputSize = .middle,
        trigger: ColorPickerTrigger = .swatch,
        disabled: Bool = false,
        onChange: ((String) -> Void)? = nil,
        onChangeComplete: ((String) -> Void)? = nil
    ) {
        self.init(
            value: value, defaultValue: defaultValue, alpha: alpha, defaultFormat: defaultFormat, presets: presets,
            recent: recent, size: size, trigger: trigger, disabled: disabled, onChange: onChange,
            onChangeComplete: onChangeComplete, custom: nil
        )
    }
}

/// The colour as a tile, a field or a pill.
private struct ColorTriggerFace: View {
    let hex: String
    let alpha: Double?
    let trigger: ColorPickerTrigger
    let size: InputSize

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        switch trigger {
        case .swatch:
            swatch(RoundedRectangle(cornerRadius: 8, style: .continuous), side: pick(24, 28, 32))
        case .field:
            let side = pick(14, 16, 20)
            HStack(spacing: 8) {
                swatch(RoundedRectangle(cornerRadius: side / 4, style: .continuous), side: side)
                text
                Spacer(minLength: 0)
                Icon(.chevronDown, size: 14, color: .textTertiary)
            }
            .padding(.leading, pick(5, 8, 10))
            .padding(.trailing, pick(8, 10, 12))
            .inputShell(variant: nil, size: size, shadow: false, focused: false, horizontalPadding: 0)
            .frame(minWidth: pick(112, 140, 168))
            .fixedSize()
        case .chip:
            HStack(spacing: 6) {
                swatch(Circle(), side: pick(16, 20, 26))
                text
            }
            .font(.app(size: pick(12, 13, 14)))
            .padding(.leading, pick(4, 6, 8))
            .padding(.trailing, pick(8, 11, 14))
            .frame(height: pick(24, 32, 40))
            .fixedSize()
            .background(Capsule().fill(isHovered && isEnabled ? Color.themed { $0.content.controlHover } : .themed { $0.content.controlBackground }))
            .onHover { isHovered = $0 }
            .animation(.easeOut(duration: 0.16), value: isHovered)
        }
    }

    private func swatch(_ shape: some InsettableShape, side: CGFloat) -> some View {
        ColorSwatch(hex: hex, shape: shape).frame(width: side, height: side)
    }

    @ViewBuilder private var text: some View {
        if hex.isEmpty {
            SwiftUI.Text("No colour").foregroundStyle(.textTertiary).lineLimit(1)
        } else {
            SwiftUI.Text(verbatim: hex.prefix(7).uppercased()).monospacedDigit().foregroundStyle(.textPrimary).lineLimit(1)
            if let alpha {
                SwiftUI.Text(verbatim: "\(Int((alpha * 100).rounded()))%")
                    .monospacedDigit()
                    .foregroundStyle(.textTertiary)
                    .padding(.leading, 8)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(Color.themed { $0.label.separator }).frame(width: 1)
                    }
            }
        }
    }

    private func pick(_ small: CGFloat, _ middle: CGFloat, _ large: CGFloat) -> CGFloat {
        switch size {
        case .small: small
        case .middle: middle
        case .large: large
        }
    }
}
