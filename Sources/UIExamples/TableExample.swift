import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Table, laid out as LobeHub UI documents it: a playground, each way to use it, then its
/// parameters.
struct TableExample: View {
    var body: some View {
        ExamplePage(
            title: "Table",
            summary: "Rows in columns that sort, filter, page, select, open onto more, stay pinned and scroll, ten thousand at a time if need be."
        ) {
            TablePlayground()
            TableBasicDemo()
            TableSelectionDemo()
            TableFilterDemo()
            TableResetDemo()
            TablePanelDemo()
            TableServerDemo()
            TableExpandDemo()
            TableTreeDemo()
            TablePinnedDemo()
            TableLoadingDemo()
            TableSurfacesDemo()
            TableMergingDemo()
            TableGroupingDemo()
            TableEditDemo()
            TableColumnDragDemo()
            TableRowDragDemo()
            TableEllipsisDemo()
            TableSummaryDemo()
            TableVirtualDemo()
            TableStickyDemo()
            TableBarDemo()
            TableAPI()
        }
    }
}

/// What the examples lie on, which hides what scrolls under a pinned column.
extension Color {
    static var exampleSurface: Color { .themed { $0.window.background } }
}

/// A name drawn as a link, as in LobeHub UI's demos.
struct TableLink: View {
    let title: String

    var body: some View {
        SwiftUI.Text(title).foregroundStyle(Color.themed { $0.content.primary })
    }
}

// MARK: Playground

private struct TablePlayground: View {
    enum Selection: String, CaseIterable { case none, checkbox, radio, menu = "checkbox + items" }
    enum ScrollX: String, CaseIterable { case unset, scroll, fixed = "fixed columns" }
    enum Top: String, CaseIterable { case topStart, topCenter, topEnd, none }
    enum Bottom: String, CaseIterable { case bottomStart, bottomCenter, bottomEnd, none }

    @State private var variant = TableVariant.borderless
    @State private var size = TableSize.middle
    @State private var selection = Selection.none
    @State private var layout = TableLayoutMode.auto
    @State private var scrollX = ScrollX.scroll
    @State private var scrolls = false
    @State private var virtual = false
    @State private var hasTitle = false
    @State private var hasFooter = false
    @State private var showHeader = true
    @State private var loading = false
    @State private var hasData = true
    @State private var customEmpty = false
    @State private var expandable = false
    @State private var ellipsis = false
    @State private var hidesDescription = false
    @State private var top = Top.none
    @State private var bottom = Bottom.bottomEnd
    @State private var pagerDisabled = false
    @State private var quickJumper = false
    @State private var showTotal = true

    var body: some View {
        ExampleBlock(
            title: "Playground",
            note: "Every switch of the whole table. A sorted, a filtered and an aligned column are among them; scrollY keeps the header in view, and fixed columns pins Model and Action.",
            code: TableCode.playground(variant: variant, size: size)
        ) {
            ExampleControl(name: "variant", values: TableVariant.allCases, value: $variant)
            ExampleControl(name: "size", values: TableSize.allCases, value: $size)
            ExampleControl(name: "selection", values: Selection.allCases, value: $selection)
            ExampleControl(name: "layout", values: TableLayoutMode.allCases, value: $layout)
            Group {
                ExampleControl(name: "title", value: $hasTitle)
                ExampleControl(name: "footer", value: $hasFooter)
                ExampleControl(name: "showHeader", value: $showHeader)
                ExampleControl(name: "loading", value: $loading)
                ExampleControl(name: "hasData", value: $hasData)
                ExampleControl(name: "customEmpty", value: $customEmpty)
                ExampleControl(name: "expandable", value: $expandable)
                ExampleControl(name: "ellipsis", value: $ellipsis)
                ExampleControl(name: "hideDescription", value: $hidesDescription)
            }
            Group {
                ExampleControl(name: "scrollX", values: ScrollX.allCases, value: $scrollX)
                ExampleControl(name: "scrollY", value: $scrolls)
                ExampleControl(name: "virtual", value: $virtual)
            }
            Group {
                ExampleControl(name: "paginationTop", values: Top.allCases, value: $top)
                ExampleControl(name: "paginationBottom", values: Bottom.allCases, value: $bottom)
                ExampleControl(name: "disabled", value: $pagerDisabled)
                ExampleControl(name: "showQuickJumper", value: $quickJumper)
                ExampleControl(name: "showTotal", value: $showTotal)
            }
        } content: {
            table
        }
    }

    private var table: some View {
        var table = NoraUI.Table(
            hasData ? UsageRow.all : [], columns: columns, variant: variant, size: size,
            layout: layout == .fixed ? .fixed : nil,
            pagination: .init(
                placement: [TablePaginationPlacement(rawValue: top.rawValue), TablePaginationPlacement(rawValue: bottom.rawValue)].compactMap(\.self),
                showQuickJumper: .init(booleanLiteral: quickJumper), disabled: pagerDisabled,
                showTotal: showTotal ? { "\($1.0)-\($1.1) of \($0) items" } : nil
            ),
            selection: selection == .none ? nil : .init(type: selection == .radio ? .radio : .checkbox, items: selection == .menu ? [.all, .invert, .none] : []),
            expandable: expandable ? .init { SwiftUI.Text($0.description) } : nil,
            scroll: .init(x: scrollX == .unset && !virtual ? nil : 1200, y: scrolls || virtual ? 320 : nil),
            virtual: virtual, loading: loading, title: hasTitle ? "Model usage" : nil, showHeader: showHeader,
            surface: .exampleSurface
        )
        if hasFooter { table = table.footer { SwiftUI.Text("\($0.count) rows on this page") } }
        if customEmpty {
            table = table.empty {
                Empty(
                    "No usage yet", description: "Connect a data source to see usage here.", icon: .databaseZap,
                    actions: { NoraUI.Button("Connect a source", size: .small) }
                )
                .padding(.vertical, 16)
            }
        }
        return table
    }

    private var columns: [TableColumnType<UsageRow>] {
        let pins = scrollX == .fixed
        let cut: TableEllipsis? = ellipsis ? true : nil
        return [
            .init("Model", value: \.model, width: 200, fixed: pins ? .start : nil, ellipsis: cut).sorter(by: \.model),
            .init("Provider", width: 140, ellipsis: cut) { Tag($0.provider) }
                .filters(UsageRow.providers.map { .init($0) }) { $1.provider == $0 },
            .init("Calls", value: { $0.calls.formatted() }, width: 120, align: .trailing, ellipsis: cut).sorter(by: \.calls),
            .init("Spend", value: { "$" + $0.spend.formatted(.number.precision(.fractionLength(2))) }, width: 120, align: .trailing, ellipsis: cut)
                .sorter(by: \.spend, initial: .descend, directions: [.descend, .ascend]),
            .init("Description", value: \.description, ellipsis: cut, hidden: hidesDescription),
            .init("Action", width: 80, align: .trailing, fixed: pins ? .end : nil) { _ in
                ActionIcon(icon: .moreHorizontal, title: "Details", variant: .filled, size: .small)
            },
        ]
    }
}

// MARK: Basic usage

private struct TableBasicDemo: View {
    private static func color(_ tag: String) -> TagColor {
        tag == "kawaii" ? .volcano : tag.count > 5 ? .geekblue : .green
    }

    var body: some View {
        ExampleBlock(title: "Basic usage", note: "A column says a value of each row, or draws its cell.", code: TableCode.basic) {
            NoraUI.Table(Array(PersonRow.few.prefix(3)), columns: [
                .init("Name") { TableLink(title: $0.name) },
                .init("Age", value: \.age),
                .init("Address", value: \.address),
                .init("Tags") { person in
                    HStack(spacing: 8) {
                        ForEach(person.tags, id: \.self) { Tag($0.uppercased(), color: Self.color($0)) }
                    }
                },
                .init("Action", align: .trailing) { _ in
                    HStack(spacing: 4) {
                        ActionIcon(icon: .userAdd01, title: "Invite", variant: .filled, size: .small)
                        ActionIcon(icon: .delete02, title: "Delete", variant: .filled, size: .small, danger: true)
                    }
                },
            ])
        }
    }
}

// MARK: Row selection

private struct TableSelectionDemo: View {
    enum Items: String, CaseIterable { case none, presets, custom }

    @State private var selected: [String] = []
    @State private var type = TableSelectionType.checkbox
    @State private var items = Items.custom
    @State private var disablesRow = true
    @State private var hideSelectAll = false
    @State private var fixed = false
    @State private var loading = false

    var body: some View {
        ExampleBlock(
            title: "Row selection",
            note: "⇧-click selects every row up to it. The menu beside the checkbox selects every page, turns the page around, or runs an item of your own.",
            code: TableCode.selection(type: type)
        ) {
            ExampleControl(name: "type", values: TableSelectionType.allCases, value: $type)
            ExampleControl(name: "items", values: Items.allCases, value: $items)
            ExampleControl(name: "isDisabled", value: $disablesRow)
            ExampleControl(name: "hideSelectAll", value: $hideSelectAll)
            ExampleControl(name: "fixed", value: $fixed)
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    NoraUI.Button("Reload", variant: .primary, disabled: selected.isEmpty, loading: loading, action: reload)
                    if !selected.isEmpty { NoraUI.Text("Selected \(selected.count) items") }
                }
                NoraUI.Table(
                    PersonRow.park,
                    columns: [
                        .init("Name") { TableLink(title: $0.name) }, .init("Age", value: \.age), .init("Address", value: \.address),
                    ],
                    selection: .init(
                        $selected, type: type, items: menu, hideSelectAll: hideSelectAll, fixed: fixed,
                        isDisabled: { disablesRow && $0.name == "Disabled User" }
                    )
                )
            }
        }
    }

    private var menu: [TableSelectionItem<String>] {
        switch items {
        case .none: []
        case .presets: [.all, .invert, .none]
        case .custom:
            [
                .all, .invert, .none,
                .custom("Select odd rows") { ids in selected = ids.enumerated().filter { $0.offset % 2 == 0 }.map(\.element) },
                .custom("Select even rows") { ids in selected = ids.enumerated().filter { $0.offset % 2 == 1 }.map(\.element) },
            ]
        }
    }

    private func reload() {
        loading = true
        Task {
            try? await Task.sleep(for: .seconds(1))
            selected = []
            loading = false
        }
    }
}

// MARK: Filter and sorter

private struct TableFilterDemo: View {
    enum Search: String, CaseIterable { case off, on, custom }

    @State private var mode = TableFilterMode.menu
    @State private var multiple = true
    @State private var search = Search.on
    @State private var sortsTogether = false
    @State private var tooltip = TableSorterTooltip.fullHeader
    @State private var state = "sorted by Math: descend"

    var body: some View {
        ExampleBlock(
            title: "Filter and sorter",
            note: "Closing the panel applies what is ticked, as OK does. Name only sorts one way; with multiple, columns sort together, the highest first.",
            code: TableCode.filter(mode: mode)
        ) {
            ExampleControl(name: "mode", values: TableFilterMode.allCases, value: $mode)
            ExampleControl(name: "multiple", value: $multiple)
            ExampleControl(name: "search", values: Search.allCases, value: $search)
            ExampleControl(name: "sorter multiple", value: $sortsTogether)
            ExampleControl(name: "sorterTooltip", values: TableSorterTooltip.allCases, value: $tooltip)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                NoraUI.Table(ScoreRow.all, columns: columns, pagination: nil, sorterTooltip: tooltip) { query, _ in state = describe(query) }
                    .id(sortsTogether)
                NoraUI.Text(state, type: .secondary, fontSize: 12)
            }
        }
    }

    private var columns: [TableColumnType<ScoreRow>] {
        [
            .init("Name", value: \.name)
                .sorter(by: \.name.count, multiple: sortsTogether ? 3 : nil, directions: [.descend])
                .filters(
                    [.init("Joe"), .init("Jim / Joe colors", value: "colors", children: [.init("Green"), .init("Black")])],
                    mode: mode, multiple: multiple, search: .init(booleanLiteral: search != .off)
                ) { $1.name.contains($0) },
            .init("Math", value: \.math).sorter(by: \.math, multiple: sortsTogether ? 2 : nil, initial: .descend),
            .init("English", value: \.english).sorter(by: \.english, multiple: sortsTogether ? 1 : nil),
            .init("Address", value: \.address, width: .percent(35))
                .filters(
                    [.init("London"), .init("New York")],
                    search: search == .custom ? .matching { $1.value.lowercased().hasPrefix($0.lowercased()) } : .init(booleanLiteral: search == .on)
                ) { $1.address.hasPrefix($0) },
        ]
    }

    private func describe(_ query: TableQuery) -> String {
        let sorts = query.sorts.map { "\($0.key): \($0.order)" }.joined(separator: ", ")
        let filters = query.filters.map { "\($0): \($1.joined(separator: ", "))" }.sorted().joined(separator: "; ")
        return "sorted by \(sorts.isEmpty ? "nothing" : sorts) · filters \(filters.isEmpty ? "none" : filters)"
    }
}

// MARK: Reset

private struct TableResetDemo: View {
    @State private var query = TableQuery()

    var body: some View {
        ExampleBlock(
            title: "Reset filters and sorters",
            note: "query holds the sorting, the filters and the page, so they can be changed from outside. In the second table Reset goes back to what it starts with.",
            code: TableCode.reset
        ) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    NoraUI.Button("Sort age") { query.sorts = [.init("Age", .descend)] }
                    NoraUI.Button("Clear filters") { query.filters = [:] }
                    NoraUI.Button("Clear filters and sorters") { query = .init() }
                }
                NoraUI.Table(
                    PersonRow.few,
                    columns: [
                        .init("Name", value: \.name, ellipsis: true).sorter(by: \.name.count)
                            .filters([.init("Joe"), .init("Jim")]) { $1.name.contains($0) },
                        .init("Age", value: \.age, ellipsis: true).sorter(by: \.age),
                        .init("Address", value: \.address, ellipsis: true).sorter(by: \.address.count)
                            .filters([.init("London"), .init("New York")]) { $1.address.contains($0) },
                    ],
                    query: $query, pagination: nil
                )
                NoraUI.Text("initial + resetsToInitial", type: .secondary)
                NoraUI.Table(
                    PersonRow.few,
                    columns: [
                        .init("Name", value: \.name), .init("Age", value: \.age),
                        .init("Address", value: \.address).filters(
                            [.init("London"), .init("New York"), .init("Sydney")], initial: ["London"], resetsToInitial: true
                        ) { $1.address.contains($0) },
                    ],
                    pagination: nil
                )
            }
        }
    }
}

// MARK: A panel of your own

private struct TablePanelDemo: View {
    @State private var query = TableQuery()

    var body: some View {
        ExampleBlock(
            title: "Customized filter panel",
            note: "filterPanel draws the panel over a draft: set its keys, then confirm, clear or close it. What was found is marked.",
            code: TableCode.panel
        ) {
            NoraUI.Table(
                PersonRow.few,
                columns: [
                    column("Name", width: .percent(30), \.name),
                    column("Age", width: .percent(20)) { "\($0.age)" },
                    column("Address", width: nil, \.address).sorter(by: \.address.count, directions: [.descend, .ascend]),
                ],
                query: $query, pagination: nil
            )
        }
    }

    private func column(_ title: String, width: TableColumnWidth?, _ value: @escaping (PersonRow) -> String) -> TableColumnType<PersonRow> {
        TableColumnType(title, width: width) { row in
            SwiftUI.Text(marked(value(row), query.filters[title]?.first ?? ""))
        }
        .filterPanel(icon: .search01, matches: { value($1).localizedCaseInsensitiveContains($0) }) { draft in
            SearchPanel(title: title, draft: draft)
        }
    }

    private func marked(_ text: String, _ search: String) -> AttributedString {
        var marked = AttributedString(text)
        guard !search.isEmpty else { return marked }
        var rest = marked.startIndex ..< marked.endIndex
        while let match = marked[rest].range(of: search, options: .caseInsensitive) {
            marked[match].backgroundColor = Color.themed { $0.hue.yellow }.opacity(0.35)
            rest = match.upperBound ..< marked.endIndex
        }
        return marked
    }

    private struct SearchPanel: View {
        let title: String
        @Bindable var draft: TableFilterDraft

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Input(
                    value: Binding { draft.keys.first ?? "" } set: { draft.keys = $0.isEmpty ? [] : [$0] },
                    placeholder: "Search \(title.lowercased())", onPressEnter: { draft.confirm() }
                )
                HStack(spacing: 8) {
                    NoraUI.Button("Search", variant: .primary, size: .small, icon: .search01) { draft.confirm() }
                    NoraUI.Button("Reset", size: .small) { draft.clear(confirms: true) }
                    NoraUI.Button("Filter", variant: .link, size: .small) { draft.confirm(closes: false) }
                    NoraUI.Button("Close", variant: .link, size: .small) { draft.close() }
                }
            }
            .padding(8)
            .frame(width: 280)
        }
    }
}

// MARK: A server's rows

private struct TableServerDemo: View {
    @State private var query = TableQuery()
    @State private var action = "none"
    @State private var rows: [UserRow] = []
    @State private var total = 0
    @State private var loading = true

    var body: some View {
        ExampleBlock(
            title: "Ajax",
            note: "A sorter or a filter with nothing to compare by leaves the rows alone, and pagination's total says how many the server has. Filtering goes back to the first page; sorting stays on it.",
            code: TableCode.server
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    NoraUI.Text("Last change:")
                    Tag(action)
                    NoraUI.Text(description, type: .secondary, fontSize: 12)
                }
                NoraUI.Table(
                    rows,
                    columns: [
                        .init("Name", key: "name", value: \.name, width: .percent(30)).sorter(),
                        .init("Gender", key: "gender", value: \.gender, width: .percent(20))
                            .filters([.init("Male", value: "male"), .init("Female", value: "female")]),
                        .init("Email", key: "email", value: \.email).sorter(),
                    ],
                    query: $query,
                    pagination: .init(total: total, pageSizeOptions: [5, 10, 20], showSizeChanger: true) { "\($1.0)-\($1.1) of \($0) users" },
                    scroll: .init(y: 360), loading: loading, surface: .exampleSurface
                ) { action = $1.rawValue }
            }
            .task(id: query) {
                loading = true
                guard let page = try? await UserRow.fetch(query) else { return }
                (rows, total, loading) = (page.rows, page.total, false)
            }
        }
    }

    private var description: String {
        let sort = query.sorts.first.map { "\($0.key) \($0.order)" } ?? "none"
        return "page \(query.page) · size \(query.pageSize) · sort \(sort) · gender \(query.filters["gender"]?.joined(separator: ", ") ?? "all")"
    }
}
