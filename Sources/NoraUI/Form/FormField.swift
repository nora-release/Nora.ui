import Hugeicons
import SwiftUI
import ThemeKit

/// One row of a form: a label, and the control bound to a value of the form's.
///
///     FormField(\Profile.name, label: "Name", required: true) { Input(value: $0) }
public struct FormField<Control: View>: View {
    private let label: FormFieldLabel
    private let extra: String?
    private let divider: Bool
    private let layout: FormLayout?
    private let minWidth: CGFloat?
    private let bare: Bool
    private let control: Control

    @Environment(\.formLook) private var look

    /// - Parameters:
    ///   - path: The value it edits, such as `\Profile.name`.
    ///   - label: The field's name.
    ///   - desc: A line under the name, for what should be read at a glance.
    ///   - tooltip: What the field is for, shown while the pointer is on a question mark after the name.
    ///   - extra: A line under the control.
    ///   - tag: A tag after the name.
    ///   - avatar: Before the name.
    ///   - required: Whether it must be filled in, or the message for when it is not.
    ///   - validateOn: When it is checked; nil is as its form.
    ///   - validateDebounce: How long a pause in typing comes before it is checked.
    ///   - deps: Fields whose change has this one checked again.
    ///   - bare: Only the control, with no label, layout or message.
    ///   - divider: A line above it.
    ///   - layout: The label beside or above the control; nil is as its form.
    ///   - minWidth: The width of a control beside its label; nil is as its form.
    ///   - validate: What is wrong with the value, or nil. It may take its time.
    public init<Values: Equatable, Value: Equatable, Input: View>(
        _ path: WritableKeyPath<Values, Value>,
        label: String? = nil,
        desc: String? = nil,
        tooltip: String? = nil,
        extra: String? = nil,
        tag: String? = nil,
        avatar: AnyView? = nil,
        required: FormRequired = false,
        validateOn: FormValidateOn? = nil,
        validateDebounce: Duration = .zero,
        deps: [PartialKeyPath<Values>] = [],
        bare: Bool = false,
        divider: Bool = false,
        layout: FormLayout? = nil,
        minWidth: CGFloat? = nil,
        validate: (@MainActor (Value, Values) async -> String?)? = nil,
        @ViewBuilder control: @escaping (Binding<Value>) -> Input
    ) where Control == FormControl<Values, Value, Input> {
        self.init(
            FormPath(path), label: label, desc: desc, tooltip: tooltip, extra: extra, tag: tag, avatar: avatar, required: required,
            validateOn: validateOn, validateDebounce: validateDebounce, deps: deps, bare: bare, divider: divider,
            layout: layout, minWidth: minWidth, validate: validate, render: { control($0.value) }
        )
    }

    /// A field that draws its control from its whole state, or one of a list's row: `row[\.key]`.
    public init<Values: Equatable, Value: Equatable, Input: View>(
        _ path: FormPath<Values, Value>,
        label: String? = nil,
        desc: String? = nil,
        tooltip: String? = nil,
        extra: String? = nil,
        tag: String? = nil,
        avatar: AnyView? = nil,
        required: FormRequired = false,
        validateOn: FormValidateOn? = nil,
        validateDebounce: Duration = .zero,
        deps: [PartialKeyPath<Values>] = [],
        bare: Bool = false,
        divider: Bool = false,
        layout: FormLayout? = nil,
        minWidth: CGFloat? = nil,
        validate: (@MainActor (Value, Values) async -> String?)? = nil,
        @ViewBuilder render: @escaping (FormFieldState<Value>) -> Input
    ) where Control == FormControl<Values, Value, Input> {
        self.label = FormFieldLabel(title: label, desc: desc, tooltip: tooltip, tag: tag, avatar: avatar, isRequired: required != .optional)
        self.extra = extra
        self.divider = divider
        self.layout = layout
        self.minWidth = minWidth
        self.bare = bare
        control = FormControl(
            path: path, required: required, validateOn: validateOn, debounce: validateDebounce, deps: deps,
            showsError: !bare, validate: validate, content: render
        )
    }

    /// A row laid out as a field whose control keeps its own state.
    public init(
        label: String,
        desc: String? = nil,
        tooltip: String? = nil,
        extra: String? = nil,
        tag: String? = nil,
        avatar: AnyView? = nil,
        divider: Bool = false,
        layout: FormLayout? = nil,
        minWidth: CGFloat? = nil,
        @ViewBuilder control: () -> Control
    ) {
        self.label = FormFieldLabel(title: label, desc: desc, tooltip: tooltip, tag: tag, avatar: avatar, isRequired: false)
        self.extra = extra
        self.divider = divider
        self.layout = layout
        self.minWidth = minWidth
        bare = false
        self.control = control()
    }

    public var body: some View {
        row(of: look).environment(\.formFieldLabel, label.title)
    }

    @ViewBuilder private func row(of look: FormLook) -> some View {
        if bare {
            control
        } else if look.variant == .plain {
            // A dialog's fields have their labels above them, but for one that asks to be a row,
            // such as a switch.
            if layout == .horizontal { row } else { plain }
        } else {
            row.formRow(look, divider: divider)
        }
    }

    @ViewBuilder private var row: some View {
        if (layout ?? look.layout) == .vertical {
            VStack(alignment: .leading, spacing: 8) {
                label
                VStack(alignment: .leading, spacing: 4) {
                    control
                    note
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let width = minWidth ?? look.itemMinWidth
            FormRowLayout(controlWidth: width) {
                label
                VStack(alignment: .trailing, spacing: 4) {
                    control
                    note
                }
                .frame(maxWidth: width == nil ? nil : .infinity, alignment: .trailing)
                .environment(\.formControlAlignment, .trailing)
            }
        }
    }

    private var plain: some View {
        VStack(alignment: .leading, spacing: 6) {
            if label.title != nil {
                HStack(spacing: 8) {
                    label.name(size: 13).foregroundStyle(.textSecondary)
                    if let tag = label.tag { Tag(tag, size: .small) }
                }
            }
            control
            if let text = extra ?? label.desc { FormNote(text: text) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var note: some View {
        if let extra { FormNote(text: extra) }
    }
}

/// A field's value and what the form knows of it, for a control that draws them itself.
@MainActor
public struct FormFieldState<Value> {
    public let value: Binding<Value>
    public let error: String?
    public let touched: Bool
    public let validating: Bool
    /// Tells the form the control lost the focus. Nora's own inputs do so themselves.
    public let onBlur: () -> Void
}

/// A control bound to its form, with what is wrong under it.
public struct FormControl<Values: Equatable, Value: Equatable, Content: View>: View {
    let path: FormPath<Values, Value>
    let required: FormRequired
    let validateOn: FormValidateOn?
    let debounce: Duration
    let deps: [PartialKeyPath<Values>]
    let showsError: Bool
    let validate: (@MainActor (Value, Values) async -> String?)?
    let content: (FormFieldState<Value>) -> Content

    @Environment(FormModel<Values>.self) private var form
    @Environment(\.formControlAlignment) private var alignment
    @State private var kept = Kept()

    private final class Kept {
        /// The last value there was, for a row being taken away.
        var value: Value?
        /// The field this is on screen for. A row's changes as those before it come and go.
        var cell: FormModel<Values>.Cell?
    }

    public var body: some View {
        let cell = form.cell(for: path)
        let _ = register(cell)
        // Only a change of this value draws the field again.
        let _ = cell.link.revision
        if let shown = form.read(path) ?? kept.value {
            let _ = kept.value = shown
            VStack(alignment: alignment, spacing: 4) {
                content(state(cell, shown: shown)).environment(\.formLink, cell.link)
                if showsError, let error = cell.link.error {
                    SwiftUI.Text(verbatim: error)
                        .font(.app(size: 12))
                        .foregroundStyle(Color.themed { $0.status.error })
                        .multilineTextAlignment(alignment == .trailing ? .trailing : .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .background(SelectAnchor { cell.link.anchor = $0 })
            .onAppear { mount(cell) }
            .onChange(of: ObjectIdentifier(cell)) { _, _ in mount(cell) }
            .onDisappear { mount(nil) }
        }
    }

    private func mount(_ cell: FormModel<Values>.Cell?) {
        guard kept.cell !== cell else { return }
        if let cell { form.mount(cell) }
        if let old = kept.cell { form.unmount(old) }
        kept.cell = cell
    }

    private func state(_ cell: FormModel<Values>.Cell, shown: Value) -> FormFieldState<Value> {
        FormFieldState(
            value: Binding { form.read(path) ?? shown } set: { form.edit(path, $0) },
            error: cell.link.error, touched: cell.link.isTouched, validating: cell.link.isValidating,
            onBlur: cell.link.blurred
        )
    }

    private func register(_ cell: FormModel<Values>.Cell) {
        cell.validateOn = validateOn
        cell.debounce = debounce
        cell.deps = Set(deps)
        guard required.message != nil || validate != nil else {
            cell.validate = nil
            return
        }
        cell.validate = { [path, required, validate] values in
            guard let value = path.read(values) else { return nil }
            if let message = required.message, isEmptyFormValue(value) { return message }
            return await validate?(value, values)
        }
    }
}

struct FormFieldLabel: View {
    let title: String?
    let desc: String?
    let tooltip: String?
    let tag: String?
    let avatar: AnyView?
    let isRequired: Bool

    var body: some View {
        HStack(spacing: 8) {
            if let avatar { avatar }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    name(size: 14).foregroundStyle(.textPrimary)
                    if let tag { Tag(tag) }
                }
                if let desc { FormNote(text: desc) }
            }
        }
    }

    func name(size: CGFloat) -> some View {
        HStack(spacing: 4) {
            SwiftUI.Text(verbatim: title ?? "")
            if isRequired {
                SwiftUI.Text(verbatim: "*").foregroundStyle(Color.themed { $0.status.error }).accessibilityHidden(true)
            }
            if let tooltip {
                Icon(.helpCircle, size: 14, color: .textTertiary)
                    .besideText(size: size)
                    .contentShape(Rectangle())
                    .tooltip(tooltip)
                    .accessibilityElement()
                    .accessibilityLabel(tooltip)
                    .accessibilityAddTraits(.isImage)
            }
        }
        .font(.app(size: size, weight: .medium))
    }
}

private struct FormNote: View {
    let text: String

    var body: some View {
        SwiftUI.Text(verbatim: text)
            .font(.app(size: 12))
            .foregroundStyle(.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
