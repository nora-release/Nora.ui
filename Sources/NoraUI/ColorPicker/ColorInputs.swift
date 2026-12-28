import SwiftUI
import ThemeKit

/// The colour written out: how it is written, its hex or its three numbers, and its alpha.
struct ColorInputs: View {
    let model: ColorPickerModel

    var body: some View {
        HStack(spacing: 6) {
            format
            switch model.format {
            case .hex:
                let digits = model.hsva.hex(alpha: model.alpha).dropFirst().uppercased()
                ColorField(label: "HEX", value: digits, prefix: "#") { text in
                    guard let hex = HSVA.normalized(text) else { return }
                    var next = HSVA(hex: hex, fallbackHue: model.hsva.h)
                    // Six digits say nothing of the alpha.
                    if hex.count < 9 { next.a = model.hsva.a }
                    model.apply(next)
                }
            case .rgb:
                channels(["R", "G", "B"], values: model.hsva.rgb, max: [255, 255, 255]) { model.hsva.with(rgb: $0) }
            case .hsl:
                channels(["H", "S", "L"], values: model.hsva.hsl, max: [360, 100, 100]) { model.hsva.with(hsl: $0) }
            }
            if model.alpha {
                let percent = Int((model.hsva.a * 100).rounded())
                ColorField(label: "Alpha", value: String(percent), suffix: "%", range: 0 ... 100) { text in
                    guard let percent = Int(text) else { return }
                    var next = model.hsva
                    next.a = Double(percent) / 100
                    model.apply(next)
                }
                .frame(width: 52)
            }
        }
    }

    private var format: some View {
        Select(
            options: ColorPickerFormat.allCases.map { .option($0.rawValue.uppercased(), value: $0) },
            value: Binding(get: { model.format }, set: { if let format = $0 { model.format = format } }),
            size: .small,
            variant: .filled,
            popupMatchSelectWidth: .fixed(168),
            labelRender: { option in
                AnyView(SwiftUI.Text(option.label).font(.app(size: 11, weight: .semibold)).fixedSize())
            },
            optionRender: { option, _ in
                AnyView(HStack(spacing: 12) {
                    SwiftUI.Text(option.label)
                    Spacer(minLength: 0)
                    SwiftUI.Text(hint(option.value)).font(.app(size: 11)).monospacedDigit().foregroundStyle(.textTertiary)
                })
            }
        )
        .frame(width: 68)
        .accessibilityLabel("Colour format")
    }

    private func hint(_ format: ColorPickerFormat) -> String {
        switch format {
        case .hex: model.hsva.hex(alpha: false).uppercased()
        case .rgb: model.hsva.rgb.map(String.init).joined(separator: " ")
        case .hsl: model.hsva.hsl.map(String.init).joined(separator: " ")
        }
    }

    private func channels(_ labels: [String], values: [Int], max: [Int], colour: @escaping ([Int]) -> HSVA) -> some View {
        ForEach(labels.indices, id: \.self) { index in
            ColorField(label: labels[index], value: String(values[index]), range: 0 ... max[index]) { text in
                guard let number = Int(text) else { return }
                var next = values
                next[index] = number
                model.apply(colour(next))
            }
        }
        .id(model.format)
    }
}

/// A small field that takes effect on Return or once it is left, and goes back to the colour's own
/// value when what was typed is none. With a range it takes a number, kept within it, which the up
/// and down keys move.
private struct ColorField: View {
    let label: String
    let value: String
    var prefix: String?
    var suffix: String?
    var range: ClosedRange<Int>?
    let commit: (String) -> Void

    @State private var draft: String?
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 2) {
            if let prefix { SwiftUI.Text(verbatim: prefix).foregroundStyle(.textTertiary) }
            TextField("", text: Binding(get: { draft ?? value }, set: { if $0 != draft ?? value { draft = $0 } }))
                .textFieldStyle(.plain)
                .labelsHidden()
                .monospacedDigit()
                .multilineTextAlignment(range == nil ? .leading : .center)
                .focused($focused)
                .onSubmit(finish)
                .onKeyPress(keys: [.upArrow, .downArrow]) { press in
                    guard range != nil else { return .ignored }
                    finish((Self.number(draft ?? value) ?? 0) + (press.key == .upArrow ? 1 : -1))
                    return .handled
                }
                .accessibilityLabel(label)
            if let suffix { SwiftUI.Text(verbatim: suffix).foregroundStyle(.textTertiary) }
        }
        .inputShell(variant: .filled, size: .small, shadow: false, focused: focused, horizontalPadding: range == nil ? 8 : 4)
        .help(label)
        .onChange(of: value) { _, _ in draft = nil }
        .onChange(of: focused) { _, now in if !now { finish() } }
    }

    private func finish() {
        guard let draft else { return }
        if range == nil {
            self.draft = nil
            commit(draft)
        } else if let number = Self.number(draft) {
            finish(number)
        } else {
            self.draft = nil
        }
    }

    /// The number typed, near enough to the field's own that it can still be stepped.
    private static func number(_ text: String) -> Int? {
        InputNumberMath.parse(text).map { Int(min(max($0, -1), 1000)) }
    }

    private func finish(_ number: Int) {
        guard let range else { return }
        draft = nil
        commit(String(min(max(number, range.lowerBound), range.upperBound)))
    }
}
