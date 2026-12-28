import Hugeicons
import Observation
import SwiftUI
import ThemeKit

/// What is picked in a filter panel before it is applied, and how to apply it.
@MainActor
@Observable
public final class TableFilterDraft {
    /// The picked values.
    public var keys: [String] = []
    var search = ""

    @ObservationIgnored var initial: [String] = []
    @ObservationIgnored var apply: ([String]) -> Void = { _ in }
    @ObservationIgnored var dismiss: () -> Void = {}

    /// Applies what is picked, and closes the panel unless `closes` is off.
    public func confirm(closes: Bool = true) {
        apply(keys)
        if closes { dismiss() }
    }

    /// Picks nothing, or what the column starts with if it resets to that.
    public func clear(confirms: Bool = false, closes: Bool = false) {
        keys = initial
        search = ""
        if confirms { apply(keys) }
        if closes { dismiss() }
    }

    public func close() { dismiss() }
}

/// The button in a header that opens its column's filter.
struct TableFilterButton<Row>: View {
    let column: TableColumnType<Row>
    let filter: TableColumnType<Row>.Filter
    let applied: [String]
    let apply: ([String]) -> Void

    @State private var draft = TableFilterDraft()
    @State private var isOpen = false

    var body: some View {
        Popover(
            trigger: .click, placement: .bottomRight, open: $isOpen, padding: 0,
            onOpenChange: { $0 ? open() : closed() }
        ) {
            if let panel = filter.panel {
                panel(draft)
            } else {
                TableFilterPanel(filter: filter, draft: draft)
            }
        } label: {
            ActionIcon(
                icon: filter.icon, size: .small, active: isOpen,
                color: applied.isEmpty ? nil : Color.themed { $0.content.primary }
            )
            .accessibilityLabel("Filter \(column.title)")
        }
    }

    private func open() {
        draft.keys = applied
        draft.search = ""
        draft.initial = filter.resetsToInitial ? filter.initial : []
        draft.apply = { keys in if keys != applied { apply(keys) } }
        draft.dismiss = { isOpen = false }
    }

    private func closed() {
        if filter.appliesOnClose { draft.confirm(closes: false) }
    }
}

/// The options of a filter, in a menu or a tree, with a search box, Reset and OK.
struct TableFilterPanel<Row>: View {
    let filter: TableColumnType<Row>.Filter
    @Bindable var draft: TableFilterDraft

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if filter.search.matches != nil {
                Input(value: $draft.search, placeholder: "Search in filters", prefix: .icon(.search01), size: .small, allowClear: true)
                    .frame(minWidth: 160)
                    .padding(8)
                Divider()
            }
            options
            Divider()
            HStack {
                NoraUI.Button("Reset", variant: .link, size: .small, disabled: draft.keys == draft.initial) { draft.clear() }
                Spacer(minLength: 16)
                NoraUI.Button("OK", variant: .primary, size: .small) { draft.confirm() }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
        }
        .frame(minWidth: 120)
        .fixedSize(horizontal: true, vertical: false)
    }

    private var query: String { draft.search.trimmingCharacters(in: .whitespaces) }

    private func passes(_ option: TableFilterOption) -> Bool {
        query.isEmpty || filter.search.matches?(query, option) != false
    }

    @ViewBuilder private var options: some View {
        let rows = filter.mode == .menu ? TableFilterMath.menu(filter.options, passes: passes) : []
        let tree = filter.mode == .tree ? TableFilterMath.tree(filter.options, passes: passes) : []
        if rows.isEmpty, tree.isEmpty {
            Empty(description: "No filters")
        } else {
            ScrollView {
                if filter.mode == .menu {
                    VStack(alignment: .leading, spacing: 0) { ForEach(rows) { menuRow($0) } }.padding(4)
                } else {
                    treeRows(tree).padding(8)
                }
            }
            .frame(maxHeight: 264)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Menu

    @ViewBuilder private func menuRow(_ row: TableFilterMath.MenuRow) -> some View {
        let indent = CGFloat(row.depth) * 20
        if row.isGroup {
            SwiftUI.Text(verbatim: row.option.text)
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .padding(.leading, indent)
        } else {
            TableFilterMenuItem(
                text: row.option.text, isOn: draft.keys.contains(row.option.value), isMultiple: filter.multiple, indent: indent
            ) { pick(row.option.value) }
        }
    }

    private func pick(_ value: String) {
        let isOn = draft.keys.contains(value)
        draft.keys = filter.multiple
            ? isOn ? draft.keys.filter { $0 != value } : draft.keys + [value]
            : [value]
    }

    // MARK: Tree

    @ViewBuilder private func treeRows(_ tree: [TreeDataNode]) -> some View {
        let all = TableFilterOption.values(filter.options)
        VStack(alignment: .leading, spacing: 4) {
            if filter.multiple {
                Checkbox(
                    "Select all items",
                    isOn: Binding { draft.keys.count == all.count } set: { draft.keys = $0 ? all : [] },
                    indeterminate: !draft.keys.isEmpty && draft.keys.count < all.count
                )
                .padding(.horizontal, 4)
            }
            // A search leaves out branches, so its boxes show what is picked as it is, and a click
            // still counts with all of them.
            Tree(
                tree, checked: Binding { draft.keys } set: { set($0) }, defaultExpandAll: true,
                options: .init(checkable: true, checkStrictly: !filter.multiple || !query.isEmpty, size: .small)
            )
        }
    }

    private func set(_ keys: [String]) {
        guard let changed = Set(keys).symmetricDifference(draft.keys).first else { return }
        guard filter.multiple else {
            draft.keys = keys.contains(changed) ? [changed] : []
            return
        }
        guard !query.isEmpty else {
            draft.keys = keys
            return
        }
        let whole = TableFilterMath.tree(filter.options) { _ in true }
        let checked = CheckTree.toggled(changed, in: whole.map(\.check), checked: draft.keys)
        draft.keys = TableFilterOption.values(filter.options).filter(checked.contains)
    }
}

private struct TableFilterMenuItem: View {
    let text: String
    let isOn: Bool
    let isMultiple: Bool
    let indent: CGFloat
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Group {
            if isMultiple {
                Checkbox(text, isOn: Binding { isOn } set: { _ in action() })
            } else {
                Radio(checked: isOn, action: action) { SwiftUI.Text(verbatim: text) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, indent)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.themed { $0.content.controlBackground }).opacity(isHovered ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
        .onHover { isHovered = $0 }
    }
}

enum TableFilterMath {
    struct MenuRow: Identifiable, Equatable {
        let option: TableFilterOption
        let depth: Int
        let isGroup: Bool
        var id: String { (isGroup ? "group " : "") + option.value }
    }

    /// The options that pass, each group before its own; one with none left is left out.
    static func menu(_ options: [TableFilterOption], depth: Int = 0, passes: (TableFilterOption) -> Bool) -> [MenuRow] {
        options.flatMap { option -> [MenuRow] in
            guard !option.children.isEmpty else {
                return passes(option) ? [MenuRow(option: option, depth: depth, isGroup: false)] : []
            }
            let rows = menu(option.children, depth: depth + 1, passes: passes)
            return rows.isEmpty ? [] : [MenuRow(option: option, depth: depth, isGroup: true)] + rows
        }
    }

    /// The options that pass, with those above them and, under one that does, all of them.
    static func tree(_ options: [TableFilterOption], above: Bool = false, passes: (TableFilterOption) -> Bool) -> [TreeDataNode] {
        options.compactMap { option in
            let isIn = above || passes(option)
            let children = tree(option.children, above: isIn, passes: passes)
            return isIn || !children.isEmpty ? TreeDataNode(option.text, key: option.value, children: children) : nil
        }
    }
}
