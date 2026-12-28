import SwiftUI
import ThemeKit

/// A column of a form list's table: the value of each row it shows, and the control for it.
@MainActor
public struct FormListColumn<Values: Equatable, Row: Equatable> {
    let title: String
    let flex: CGFloat
    let cell: (WritableKeyPath<Values, [Row]>, Int) -> AnyView

    /// - Parameters:
    ///   - path: The value of a row, such as `\.key`.
    ///   - title: The column's name.
    ///   - flex: Its share of the width.
    ///   - required: Whether each row must have one.
    ///   - validate: What is wrong with a value, or nil.
    public init<Value: Equatable>(
        _ path: WritableKeyPath<Row, Value>,
        title: String,
        flex: CGFloat = 1,
        required: FormRequired = false,
        validate: (@MainActor (Value, Values) async -> String?)? = nil,
        @ViewBuilder control: @escaping (Binding<Value>) -> some View
    ) {
        self.title = title
        self.flex = flex
        cell = { list, index in
            AnyView(FormField(
                FormPath(list: list, index: index, field: path), required: required, bare: true, validate: validate
            ) { control($0.value).help($0.error ?? "") }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("\(title) \(index + 1)"))
        }
    }
}

/// A row of a form's list, for a layout of your own: `FormField(row[\.key], label: "Key") { … }`.
@MainActor
public struct FormListRow<Values: Equatable, Row: Equatable>: Identifiable {
    nonisolated public let id: Int
    public let index: Int
    let list: WritableKeyPath<Values, [Row]>

    /// Where one of the row's values is, `\.self` being the row itself.
    public subscript<Value: Equatable>(path: WritableKeyPath<Row, Value>) -> FormPath<Values, Value> {
        FormPath(list: list, index: index, field: path)
    }
}

/// A form list's rows and what can be done with them.
@MainActor
public struct FormListRows<Values: Equatable, Row: Equatable> {
    public let rows: [FormListRow<Values, Row>]
    public let add: (Row) -> Void
    public let remove: (_ index: Int) -> Void
    public let move: (_ from: Int, _ to: Int) -> Void
}

/// A form value that is a list: a table with a row for each and a button that adds one, or rows
/// you lay out yourself.
public struct FormList<Values: Equatable, Row: Equatable, Content: View>: View {
    private let list: WritableKeyPath<Values, [Row]>
    private let content: (FormListRows<Values, Row>) -> Content

    @Environment(FormModel<Values>.self) private var form

    /// - Parameters:
    ///   - list: The list, such as `\Values.env`.
    ///   - content: The rows, laid out by you.
    public init(
        _ list: WritableKeyPath<Values, [Row]>,
        @ViewBuilder content: @escaping (FormListRows<Values, Row>) -> Content
    ) {
        self.list = list
        self.content = content
    }

    public var body: some View {
        content(FormListRows(
            rows: form.rowKeys(list).keys.enumerated().map { FormListRow(id: $1, index: $0, list: list) },
            add: { form.append(list, $0) },
            remove: { form.remove(list, at: $0) },
            move: { form.move(list, from: $0, to: $1) }
        ))
    }
}

extension FormList where Content == FormListTable<Values, Row> {
    /// - Parameters:
    ///   - list: The list, such as `\Values.env`.
    ///   - columns: The table's columns.
    ///   - newItem: The row the button adds.
    ///   - addText: What the button says.
    ///   - emptyText: Shown while there is no row.
    public init(
        _ list: WritableKeyPath<Values, [Row]>,
        columns: [FormListColumn<Values, Row>],
        newItem: @autoclosure @escaping () -> Row,
        addText: String = "Add",
        emptyText: String = "No items yet"
    ) {
        self.init(list) { rows in
            FormListTable(list: list, rows: rows, columns: columns, newItem: newItem, addText: addText, emptyText: emptyText)
        }
    }
}

/// The table a `FormList` with columns draws.
public struct FormListTable<Values: Equatable, Row: Equatable>: View {
    let list: WritableKeyPath<Values, [Row]>
    let rows: FormListRows<Values, Row>
    let columns: [FormListColumn<Values, Row>]
    let newItem: () -> Row
    let addText: String
    let emptyText: String

    @Environment(\.formLook) private var look

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            head
            if rows.rows.isEmpty {
                VStack(spacing: 4) {
                    SwiftUI.Text(verbatim: emptyText).font(.app(size: 13)).foregroundStyle(.textSecondary)
                    addButton
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.top, 20)
                .padding(.bottom, 16)
            } else {
                ForEach(rows.rows) { row in
                    columnsRow(row).padding(4)
                    FormDivider()
                }
                addButton.padding(4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(Color.themed { $0.content.surface }))
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.themed { $0.label.separator }, lineWidth: 1))
        .padding(.top, look.variant.isBoxed ? 0 : 16)
        .padding(.bottom, look.variant == .plain ? 0 : 16)
    }

    private var head: some View {
        FormColumnsLayout(weights: columns.map(\.flex)) {
            ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                SwiftUI.Text(verbatim: column.title.uppercased())
                    .font(.app(size: 11, weight: .semibold))
                    .kerning(0.88)
                    .lineLimit(1)
                    .foregroundStyle(.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            }
            Color.clear.frame(height: 1)
        }
        .padding(.horizontal, 4)
        .background(Color.themed { $0.content.controlBackground }.opacity(0.5))
        .overlay(alignment: .bottom) { FormDivider() }
    }

    private func columnsRow(_ row: FormListRow<Values, Row>) -> some View {
        FormColumnsLayout(weights: columns.map(\.flex)) {
            ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                column.cell(list, row.index)
            }
            ActionIcon(icon: .cancel01, title: "Remove", size: .small) { rows.remove(row.index) }
        }
        .environment(\.isFormTableCell, true)
    }

    private var addButton: some View {
        NoraUI.Button(addText, variant: .text, size: .small, icon: .plus) { rows.add(newItem()) }
    }
}
