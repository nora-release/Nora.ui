import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's ChipSelect (MIT, see LICENSE), itself adapted from the
// CopilotKit playground's. Its class names and styles props belong to the web.

/// One chip of a `ChipSelect`; a string literal is a value that is its own label.
public struct ChipSelectOption: Identifiable, Hashable, Sendable, ExpressibleByStringLiteral {
    public var value: String
    /// The chip's text; the value when nil.
    public var label: String?
    public var disabled: Bool

    public var id: String { value }

    public init(value: String, label: String? = nil, disabled: Bool = false) {
        self.value = value
        self.label = label
        self.disabled = disabled
    }

    public init(stringLiteral value: String) {
        self.init(value: value)
    }
}

/// Chips of which any number may be picked, under a label with an "N selected" counter: extras,
/// interests, notification topics. Picked chips carry a check, and the picked values keep the
/// options' order.
public struct ChipSelect: View {
    private let options: [ChipSelectOption]
    private let binding: Binding<[String]>?
    private let label: String?
    private let disabled: Bool
    private let showCount: Bool
    private let selectedText: String
    private let onChange: (([String]) -> Void)?

    @State private var local: [String]

    /// - Parameters:
    ///   - options: The chips.
    ///   - value: The picked values, when you keep them.
    ///   - label: A field label above the chips.
    ///   - disabled: Stops every chip.
    ///   - showCount: Shows how many are picked at the right of the label's row, while any is.
    ///   - selectedText: The counter's text; `{count}` becomes the number picked.
    ///   - onChange: Called with the next picked values.
    public init(
        options: [ChipSelectOption],
        value: Binding<[String]>,
        label: String? = nil,
        disabled: Bool = false,
        showCount: Bool = true,
        selectedText: String = "{count} selected",
        onChange: (([String]) -> Void)? = nil
    ) {
        self.options = options
        binding = value
        _local = State(initialValue: value.wrappedValue)
        self.label = label
        self.disabled = disabled
        self.showCount = showCount
        self.selectedText = selectedText
        self.onChange = onChange
    }

    /// Chips that keep their own picks, starting at `defaultValue`.
    public init(
        options: [ChipSelectOption],
        defaultValue: [String] = [],
        label: String? = nil,
        disabled: Bool = false,
        showCount: Bool = true,
        selectedText: String = "{count} selected",
        onChange: (([String]) -> Void)? = nil
    ) {
        self.options = options
        binding = nil
        _local = State(initialValue: defaultValue)
        self.label = label
        self.disabled = disabled
        self.showCount = showCount
        self.selectedText = selectedText
        self.onChange = onChange
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if label != nil || count != nil { head }
            Flexbox(horizontal: true, align: .center, gap: 6, wrap: .wrap) {
                ForEach(options) { option in
                    ChipSelectChip(
                        title: option.label ?? option.value,
                        on: selection.contains(option.value),
                        disabled: disabled || option.disabled
                    ) { toggle(option.value) }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(label ?? "")
        }
    }

    private var head: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            SwiftUI.Text(label ?? "")
                .font(.app(size: 14, weight: .medium))
                .foregroundStyle(.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 0)
            if let count {
                SwiftUI.Text(count)
                    .font(.app(size: 12))
                    .monospacedDigit()
                    .foregroundStyle(.textTertiary)
                    .fixedSize()
            }
        }
    }

    private var count: String? {
        guard showCount else { return nil }
        return ChipSelectLogic.count(selection.count, text: selectedText)
    }

    private var selection: [String] {
        binding?.wrappedValue ?? local
    }

    private func toggle(_ value: String) {
        let next = ChipSelectLogic.toggled(selection, value: value, order: options.map(\.value))
        if let binding { binding.wrappedValue = next } else { local = next }
        onChange?(next)
    }
}

enum ChipSelectLogic {
    /// The picks without `value` when it is picked; otherwise with it, in the options' order.
    static func toggled(_ picked: [String], value: String, order: [String]) -> [String] {
        if picked.contains(value) { return picked.filter { $0 != value } }
        return order.filter { $0 == value || picked.contains($0) }
    }

    /// The counter's text; nil while nothing is picked.
    static func count(_ count: Int, text: String) -> String? {
        count > 0 ? text.replacingOccurrences(of: "{count}", with: String(count)) : nil
    }
}

/// One chip: a bordered button that fills and gains a check when picked.
private struct ChipSelectChip: View {
    let title: String
    let on: Bool
    let disabled: Bool
    let toggle: () -> Void

    @State private var hovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        SwiftUI.Button(action: toggle) {
            HStack(spacing: 4) {
                if on {
                    Icon(.tick02, size: .custom(size: 12, strokeWidth: 2.75), color: .textPrimary)
                }
                SwiftUI.Text(title).font(.app(size: 14)).lineLimit(1)
            }
            .foregroundStyle(on ? Color.textPrimary : .textSecondary)
            .padding(.horizontal, 10)
            .frame(minWidth: 32, minHeight: 28, maxHeight: 28)
            .background(CrossfadeFill(shape: shape, tint: tint, showsTint: on || (hovered && !disabled)))
            .overlay(shape.strokeBorder(border, lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.5 : 1)
        .onHover { inside in
            hovered = inside
            if inside { (disabled ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .animation(.easeOut(duration: 0.15), value: hovered)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var tint: Color {
        guard on else { return .themed { $0.content.controlBackground } }
        return hovered && !disabled ? .themed { $0.content.controlActive } : .themed { $0.content.controlHover }
    }

    private var border: Color {
        on ? .themed { $0.content.border } : .themed { $0.content.controlActive }
    }
}
