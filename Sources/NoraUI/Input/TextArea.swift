import AppKit
import SwiftUI
import ThemeKit

/// How tall a text area grows: `false` keeps it at its rows, `true` grows it with its text, and
/// `.rows(min:max:)` grows it between those rows, scrolling past the most.
public enum TextAreaAutoSize: ExpressibleByBooleanLiteral, Equatable, Sendable {
    case off
    case on
    case rows(min: Int?, max: Int?)

    public init(booleanLiteral value: Bool) {
        self = value ? .on : .off
    }

    var minRows: Int { if case let .rows(min, _) = self { min ?? 2 } else { 2 } }
    var maxRows: Int? { if case let .rows(_, max) = self { max } else { nil } }
}

/// The count a text area shows: its characters, an emoji counting as one, against `maxLength`.
public enum TextAreaCount {
    public static func label(_ text: String, maxLength: Int?) -> String {
        guard let maxLength else { return "\(text.count)" }
        return "\(text.count) / \(maxLength)"
    }
}

/// A multi-line text field, as LobeHub UI's TextArea: a variant and a shadow as Input's, two
/// rows tall unless `autoSize` grows it, a grip to drag it taller with `resize`, a clear button,
/// a character count, and a label above. `onPressEnter` is told on Return, which still starts a
/// new line, and never while an input method is composing; with `submitsOnReturn` only
/// Shift-Return starts a line, as in a chat's composer.
public struct TextArea: View {
    private let value: Binding<String>?
    private let placeholder: String?
    private let label: String?
    private let variant: InputVariant?
    private let shadow: Bool
    private let autoSize: TextAreaAutoSize
    private let resize: Bool
    private let allowClear: Bool
    private let showCount: Bool
    private let maxLength: Int?
    private let autoFocus: Bool
    private let disabled: Bool
    private let readOnly: Bool
    private let onChange: ((String) -> Void)?
    private let onClear: (() -> Void)?
    private let onPressEnter: (() -> Void)?
    private let submitsOnReturn: Bool
    private let onFocus: (() -> Void)?
    private let onBlur: (() -> Void)?

    @State private var own: String
    @State private var dragged: CGFloat?
    @State private var natural: CGFloat = 0
    @FocusState private var focused: Bool
    @State private var isHovered = false
    @Environment(\.formFieldLabel) private var fieldLabel

    private static let fontSize: CGFloat = 14
    /// One line of the editor's text, as its layout manager lays it.
    /// A row is 1.5 times the type, as LobeHub UI's; the editor makes up the rest between lines.
    @MainActor private static var lineHeight: CGFloat {
        NSFont.app(ofSize: fontSize).pointSize * 1.5
    }

    @MainActor private static var lineGap: CGFloat {
        max(0, lineHeight - NSLayoutManager().defaultLineHeight(for: .app(ofSize: fontSize)))
    }

    public init(
        value: Binding<String>? = nil,
        defaultValue: String = "",
        placeholder: String? = nil,
        label: String? = nil,
        variant: InputVariant? = nil,
        shadow: Bool = false,
        autoSize: TextAreaAutoSize = false,
        resize: Bool = false,
        allowClear: Bool = false,
        showCount: Bool = false,
        maxLength: Int? = nil,
        autoFocus: Bool = false,
        disabled: Bool = false,
        readOnly: Bool = false,
        submitsOnReturn: Bool = false,
        onChange: ((String) -> Void)? = nil,
        onClear: (() -> Void)? = nil,
        onPressEnter: (() -> Void)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
    ) {
        self.value = value
        self.placeholder = placeholder
        self.label = label
        self.variant = variant
        self.shadow = shadow
        self.autoSize = autoSize
        self.resize = resize
        self.allowClear = allowClear
        self.showCount = showCount
        self.maxLength = maxLength
        self.autoFocus = autoFocus
        self.disabled = disabled
        self.readOnly = readOnly
        self.onChange = onChange
        self.onClear = onClear
        self.onPressEnter = onPressEnter
        self.submitsOnReturn = submitsOnReturn
        self.onFocus = onFocus
        self.onBlur = onBlur
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        InputField(label: label) {
            editor
                .frame(height: height)
                .padding(.bottom, showCount ? 22 : 0)
                .inputShell(variant: variant, size: .middle, shadow: shadow, focused: focused, multiline: true)
                .overlay(alignment: .topTrailing) {
                    if showsClear { InputClearButton(action: clear).padding(10) }
                }
                .overlay(alignment: .bottomTrailing) { corner }
                .onHover { isHovered = $0 }
                .onTapGesture { focused = true }
                .disabled(disabled)
                .formFocus($focused)
                .onChange(of: focused) { _, now in now ? onFocus?() : onBlur?() }
                .onAppear {
                    // Once its window is there to give it the keyboard.
                    if autoFocus { DispatchQueue.main.async { focused = true } }
                }
        }
    }

    private var editor: some View {
        TextEditor(text: text)
            .font(.app(size: Self.fontSize))
            .lineSpacing(Self.lineGap)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.never)
            .focused($focused)
            .disabled(readOnly)
            .padding(.horizontal, -5)
            .overlay(alignment: .topLeading) {
                if text.wrappedValue.isEmpty, let placeholder {
                    SwiftUI.Text(verbatim: placeholder)
                        .font(.app(size: Self.fontSize))
                        .foregroundStyle(.textPlaceholder)
                        .allowsHitTesting(false)
                }
            }
            .background(measure)
            .onKeyPress(keys: [.return], phases: .down) { press in
                guard !Self.isComposing else { return .ignored }
                if submitsOnReturn, press.modifiers.contains(.shift) { return .ignored }
                onPressEnter?()
                return submitsOnReturn ? .handled : .ignored
            }
            .accessibilityLabel(label ?? fieldLabel ?? placeholder ?? "")
    }

    /// The text laid out as the editor lays it, to find how tall it wants to be.
    private var measure: some View {
        SwiftUI.Text(verbatim: text.wrappedValue + " ")
            .font(.app(size: Self.fontSize))
            .lineSpacing(Self.lineGap)
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { natural = $0 }
    }

    private var height: CGFloat {
        if let dragged { return dragged }
        let least = CGFloat(autoSize.minRows) * Self.lineHeight
        guard autoSize != .off else { return least }
        let most = autoSize.maxRows.map { CGFloat($0) * Self.lineHeight } ?? .infinity
        return Swift.min(Swift.max(natural, least), most)
    }

    @ViewBuilder private var corner: some View {
        HStack(spacing: 6) {
            if showCount { count }
            if resize { grip }
        }
        .padding(.trailing, resize && !showCount ? 2 : 8)
        .padding(.bottom, resize && !showCount ? 2 : 6)
    }

    private var count: some View {
        let over = maxLength.map { text.wrappedValue.count > $0 } ?? false
        return SwiftUI.Text(verbatim: TextAreaCount.label(text.wrappedValue, maxLength: maxLength))
            .font(.app(size: 11, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(over ? Color.onAccent : .textSecondary)
            .padding(.horizontal, 8)
            .frame(height: 20)
            .background(Capsule().fill(over ? Color.themed { $0.status.error } : Color.themed { $0.content.controlBackground }))
            .allowsHitTesting(false)
    }

    private var grip: some View {
        Canvas { context, size in
            for offset in [4.0, 8.0] {
                var line = Path()
                line.move(to: CGPoint(x: size.width - offset, y: size.height))
                line.addLine(to: CGPoint(x: size.width, y: size.height - offset))
                context.stroke(line, with: .color(.textQuaternary), lineWidth: 1)
            }
        }
        .frame(width: 12, height: 12)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { drag in
                        let start = dragStart ?? height
                        dragStart = start
                        dragged = Swift.max(Self.lineHeight, start + drag.translation.height)
                    }
                    .onEnded { _ in dragStart = nil }
            )
            .onHover { inside in
                if inside { NSCursor.resizeUpDown.push() } else { NSCursor.pop() }
            }
            .accessibilityHidden(true)
    }

    @State private var dragStart: CGFloat?

    private var text: Binding<String> {
        let current = value ?? $own
        return Binding(get: { current.wrappedValue }, set: { typed in
            let kept = maxLength.map { String(typed.prefix($0)) } ?? typed
            let changed = kept != current.wrappedValue
            current.wrappedValue = kept
            if changed { onChange?(kept) }
        })
    }

    private var showsClear: Bool {
        allowClear && !disabled && !readOnly && !text.wrappedValue.isEmpty && (isHovered || focused)
    }

    private func clear() {
        text.wrappedValue = ""
        onClear?()
        focused = true
    }

    /// Whether an input method holds marked text, so Return picks a candidate rather than enters.
    @MainActor static var isComposing: Bool {
        (NSApp.keyWindow?.firstResponder as? NSTextView)?.hasMarkedText() ?? false
    }
}
