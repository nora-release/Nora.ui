import SwiftUI
import ThemeKit

/// A one-time code field, as LobeHub UI's InputOTP: `length` cells, one character each, that
/// take a pasted code whole. `mask` hides what is typed; `onComplete` is told once every cell
/// holds a character.
public struct InputOTP: View {
    private let value: Binding<String>?
    private let length: Int
    private let mask: Bool
    private let variant: InputVariant?
    private let size: InputSize
    private let shadow: Bool
    private let disabled: Bool
    private let onChange: ((String) -> Void)?
    private let onComplete: ((String) -> Void)?

    @State private var own: String
    @FocusState private var focused: Bool

    public init(
        value: Binding<String>? = nil,
        defaultValue: String = "",
        length: Int = 6,
        mask: Bool = false,
        variant: InputVariant? = nil,
        size: InputSize = .middle,
        shadow: Bool = false,
        disabled: Bool = false,
        onChange: ((String) -> Void)? = nil,
        onComplete: ((String) -> Void)? = nil
    ) {
        self.value = value
        self.length = Swift.max(1, length)
        self.mask = mask
        self.variant = variant
        self.size = size
        self.shadow = shadow
        self.disabled = disabled
        self.onChange = onChange
        self.onComplete = onComplete
        _own = State(initialValue: Self.code(from: defaultValue, length: Swift.max(1, length)))
    }

    /// What a typed or pasted text leaves in the cells: its letters and digits, up to `length`.
    public nonisolated static func code(from text: String, length: Int) -> String {
        String(text.filter { $0.isLetter || $0.isNumber }.prefix(length))
    }

    public var body: some View {
        HStack(spacing: 8) {
            ForEach(0 ..< length, id: \.self) { index in
                cell(index)
            }
        }
        .background(
            TextField("", text: text)
                .textFieldStyle(.plain)
                .labelsHidden()
                .focused($focused)
                .foregroundStyle(.clear)
                .tint(.clear)
                .opacity(0.02)
                .accessibilityLabel("One-time code")
        )
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
        .disabled(disabled)
    }

    private func cell(_ index: Int) -> some View {
        let characters = Array(current)
        let character = index < characters.count ? String(characters[index]) : ""
        let active = focused && index == Swift.min(characters.count, length - 1)
        return ZStack {
            SwiftUI.Text(verbatim: mask && !character.isEmpty ? "•" : character)
                .monospacedDigit()
            if active, character.isEmpty {
                InputCaret(height: InputMetrics.fontSize(size) + 2)
            }
        }
        .frame(width: size == .small ? 24 : 32)
        .inputShell(variant: variant, size: size, shadow: shadow, focused: active, horizontalPadding: 0)
    }

    private var current: String { value?.wrappedValue ?? own }

    private var text: Binding<String> {
        Binding(get: { current }, set: { typed in
            let code = Self.code(from: typed, length: length)
            let wasComplete = current.count == length
            let changed = code != current
            if let value { value.wrappedValue = code } else { own = code }
            if changed { onChange?(code) }
            if code.count == length, !wasComplete { onComplete?(code) }
        })
    }
}

/// A blinking caret for fields that draw their own text.
struct InputCaret: View {
    let height: CGFloat

    @State private var on = true

    var body: some View {
        Rectangle()
            .fill(Color.textPrimary)
            .frame(width: 1.5, height: height)
            .opacity(on ? 1 : 0)
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(530))
                    on.toggle()
                }
            }
    }
}
