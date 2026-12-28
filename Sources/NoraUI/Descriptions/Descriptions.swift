import SwiftUI
import ThemeKit

// After LobeHub UI's Descriptions (MIT, see LICENSE).

/// A label and its value.
public struct DescriptionsItem {
    public let key: String?
    public let label: String?
    /// The value, when it is text.
    public let value: String?
    let hint: String?
    let span: Int
    let content: AnyView

    /// - Parameters:
    ///   - key: Tells the item from the others, for `valueRender`.
    ///   - hint: A muted line under the value, such as a time zone.
    ///   - span: How many pairs' room it takes, up to a whole row.
    public init(_ label: String?, value: String, key: String? = nil, hint: String? = nil, span: Int = 1) {
        self.key = key
        self.label = label
        self.value = value
        self.hint = hint
        self.span = span
        content = AnyView(SwiftUI.Text(verbatim: value).textSelection(.enabled))
    }

    /// An item whose value is a view.
    public init(_ label: String?, key: String? = nil, hint: String? = nil, span: Int = 1, @ViewBuilder content: () -> some View) {
        self.key = key
        self.label = label
        value = nil
        self.hint = hint
        self.span = span
        self.content = AnyView(content())
    }
}

/// Label and value pairs in one or more columns, under a title if it has one.
public struct Descriptions<Extra: View>: View {
    private let title: String?
    private let items: [DescriptionsItem]
    private let column: Int
    private let bordered: Bool
    private let colon: Bool
    private let labelWidth: CGFloat?
    private let extra: Extra
    private var render: ((DescriptionsItem, Int) -> AnyView)?

    /// - Parameters:
    ///   - title: Over the pairs.
    ///   - column: How many pairs stand in a row.
    ///   - bordered: Draws the pairs as a table, with lines between them.
    ///   - colon: Puts a colon after each label.
    ///   - labelWidth: How wide the labels are; nil is as wide as the widest.
    ///   - extra: At the end of the title's row.
    public init(
        _ title: String? = nil,
        items: [DescriptionsItem],
        column: Int = 1,
        bordered: Bool = false,
        colon: Bool = true,
        labelWidth: CGFloat? = nil,
        @ViewBuilder extra: () -> Extra = { EmptyView() }
    ) {
        self.title = title
        self.items = items
        self.column = max(1, column)
        self.bordered = bordered
        self.colon = colon
        self.labelWidth = labelWidth
        self.extra = extra()
    }

    /// Draws the values your way, such as to format numbers; it is given each item and its place.
    public func valueRender(@ViewBuilder _ render: @escaping (DescriptionsItem, Int) -> some View) -> Self {
        var copy = self
        copy.render = { AnyView(render($0, $1)) }
        return copy
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if title != nil || Extra.self != EmptyView.self { header }
            if bordered { table } else { grid }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack(spacing: 12) {
            if let title {
                SwiftUI.Text(verbatim: title)
                    .font(.app(size: 14, weight: .semibold))
                    .foregroundStyle(.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 0)
            extra
        }
    }

    private var table: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        return grid
            .padding(1)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Color.separatorLine, lineWidth: 1).allowsHitTesting(false) }
    }

    private var grid: some View {
        let places = DescriptionsPlace.places(spans: items.map(\.span), columns: column)
        return DescriptionsLayout(
            places: places, columns: column, columnGap: bordered ? 0 : 12, rowGap: bordered ? 0 : 6
        ) {
            ForEach(items.indices, id: \.self) { index in
                label(items[index]).modifier(cell(isLabel: true, row: places[index].row))
                value(index).modifier(cell(isLabel: false, row: places[index].row))
            }
        }
        .font(.app(size: 13))
        .lineSpacing(DescriptionsCell.leading)
    }

    private func cell(isLabel: Bool, row: Int) -> DescriptionsCell {
        DescriptionsCell(isLabel: isLabel, isBordered: bordered, hasLine: row > 0)
    }

    private func label(_ item: DescriptionsItem) -> some View {
        SwiftUI.Text(verbatim: item.label.map { colon ? $0 + ":" : $0 } ?? "")
            .foregroundStyle(.textTertiary)
            .lineLimit(1)
            .frame(width: labelWidth, alignment: .leading)
            // It is said with the value.
            .accessibilityHidden(true)
    }

    private func value(_ index: Int) -> some View {
        let item = items[index]
        return VStack(alignment: .leading, spacing: DescriptionsCell.leading) {
            render?(item, index) ?? item.content
            if let hint = item.hint {
                SwiftUI.Text(verbatim: hint).font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
        }
        .foregroundStyle(.textPrimary)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(item.label ?? "")
    }
}

/// The room a label or a value fills, and in a table its fill and lines.
private struct DescriptionsCell: ViewModifier {
    /// What a line of type is taller than its letters by.
    static let leading: CGFloat = 3.5

    let isLabel: Bool
    let isBordered: Bool
    /// Between it and the row over it.
    let hasLine: Bool

    func body(content: Content) -> some View {
        content
            .padding(.vertical, Self.leading / 2 + (isBordered ? 8 : 0))
            .padding(.horizontal, isBordered ? 12 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                if isBordered, isLabel { Color.themed { $0.content.controlBackground }.opacity(0.5) }
            }
            .overlay(alignment: .trailing) {
                if isBordered, isLabel { Rectangle().fill(Color.separatorLine).frame(width: 1) }
            }
            .overlay(alignment: .top) {
                if isBordered, hasLine { Rectangle().fill(Color.separatorLine).frame(height: 1) }
            }
    }
}
