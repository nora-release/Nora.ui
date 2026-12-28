import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

private struct TableActionButton: View {
    var body: some View {
        ActionIcon(icon: .moreHorizontal, title: "Actions", variant: .filled, size: .small)
    }
}

// MARK: Rows that open

struct TableExpandDemo: View {
    enum Position: String, CaseIterable { case start, afterName = "after name", hidden }
    enum Inside: String, CaseIterable { case text, table = "nested table" }

    private struct Build: Identifiable {
        let id: Int
        let date = "2026-10-13 23:12:00"
    }

    private static let people: [PersonRow] = [
        .init(id: "1", name: "John Brown", age: 32, address: "New York No. 1 Lake Park"),
        .init(id: "2", name: "Jim Green", age: 42, address: "London No. 1 Lake Park"),
        .init(id: "3", name: "Not Expandable", age: 29, address: "Jiangsu No. 1 Lake Park"),
        .init(id: "4", name: "Joe Black", age: 32, address: "Sydney No. 1 Lake Park"),
    ]

    @State private var position = Position.start
    @State private var inside = Inside.text
    @State private var byClick = false
    @State private var limits = true
    @State private var selects = false
    @State private var size = TableSize.middle

    var body: some View {
        ExampleBlock(
            title: "Expandable row",
            note: "Text or another table under a row. .expand and .selection among the columns say where the arrows and the checkboxes go.",
            code: TableCode.expand
        ) {
            ExampleControl(name: "position", values: Position.allCases, value: $position)
            ExampleControl(name: "content", values: Inside.allCases, value: $inside)
            ExampleControl(name: "expandRowByClick", value: $byClick)
            ExampleControl(name: "isExpandable", value: $limits)
            ExampleControl(name: "selection", value: $selects)
            ExampleControl(name: "size", values: TableSize.allCases, value: $size)
        } content: {
            NoraUI.Table(
                Self.people, columns: columns, size: size, pagination: nil, selection: selects ? .init() : nil,
                expandable: .init(
                    isTable: inside == .table, expandRowByClick: byClick, showColumn: position != .hidden,
                    isExpandable: { !limits || $0.name != "Not Expandable" }
                ) { person in
                    if inside == .text {
                        SwiftUI.Text("My name is \(person.name), I am \(person.age) years old, living in \(person.address).")
                    } else {
                        builds
                    }
                }
            )
        }
    }

    private var columns: [TableColumnType<PersonRow>] {
        var columns: [TableColumnType<PersonRow>] = [.init("Name", value: \.name)]
        if position == .afterName { columns.append(.expand) }
        columns.append(.init("Age", value: \.age))
        if selects { columns.append(.selection) }
        columns.append(.init("Address", value: \.address))
        columns.append(.init("Action", align: .trailing) { _ in
            ActionIcon(icon: .delete02, title: "Delete", variant: .filled, size: .small, danger: true)
        })
        return columns
    }

    private var builds: some View {
        NoraUI.Table(
            (1 ... 3).map { Build(id: $0) },
            columns: [
                .init("Date", value: \.date), .init("Name") { SwiftUI.Text("Build #\($0.id)") },
                .init("Status") { _ in Badge(status: .success, text: "Finished") },
                .init("Action", align: .trailing) { _ in ActionIcon(icon: .stop, title: "Stop", variant: .filled, size: .small) },
            ],
            size: size, pagination: nil
        )
    }
}

struct TableTreeDemo: View {
    @State private var strictly = false
    @State private var indent = 15.0

    var body: some View {
        ExampleBlock(
            title: "Tree data",
            note: "Rows under rows. Sorting and filtering reach every level, a parent stays while a row under it passes, and pages count the rows at the top.",
            code: TableCode.tree(strictly: strictly)
        ) {
            ExampleControl(name: "checkStrictly", value: $strictly)
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    NoraUI.Text("indentSize")
                    NoraUI.InputNumber(value: Binding { indent } set: { indent = $0 ?? 0 }, min: 0, size: .small).frame(width: 96)
                }
                NoraUI.Table(
                    PersonRow.family,
                    columns: [
                        .init("Name", value: \.name),
                        .init("Age", value: \.age, width: .percent(14)).sorter(by: \.age),
                        .init("Address", value: \.address, width: .percent(35))
                            .filters([.init("New York"), .init("London")]) { $1.address.hasPrefix($0) },
                    ],
                    selection: .init(checkStrictly: strictly),
                    expandable: .init(children: \.children, initial: ["1"], indentSize: indent)
                )
            }
        }
    }
}

// MARK: Pinned columns

struct TablePinnedDemo: View {
    enum Pinning: String, CaseIterable { case adjacent, stacked }

    @State private var variant = TableVariant.outlined
    @State private var pinning = Pinning.adjacent
    @State private var scrolls = false
    @State private var size = TableSize.middle

    private var columns: [TableColumnType<PersonRow>] {
        let isStacked = pinning == .stacked
        let middle: [TableColumnType<PersonRow>] = (1 ... 8).map { index in
            .init(
                "Column \(index)", value: \.address, width: 150,
                fixed: !isStacked ? nil : [1, 3].contains(index) ? .start : [6, 8].contains(index) ? .end : nil
            )
        }
        return [
            .init("Full Name", value: \.name, width: 130, fixed: .start),
            .init("Age", value: \.age, width: 80, fixed: isStacked ? nil : .start),
        ] + middle + [.init("Action", width: 80, align: .trailing, fixed: .end) { _ in TableActionButton() }]
    }

    var body: some View {
        ExampleBlock(
            title: "Fixed columns",
            note: "Columns that stay at an edge while the table scrolls sideways; a shade shows what is under them. Stacked, they need not stand side by side.",
            code: TableCode.pinned(variant: variant)
        ) {
            ExampleControl(name: "variant", values: TableVariant.allCases, value: $variant)
            ExampleControl(name: "pinning", values: Pinning.allCases, value: $pinning)
            ExampleControl(name: "scrollY", value: $scrolls)
            ExampleControl(name: "size", values: TableSize.allCases, value: $size)
        } content: {
            NoraUI.Table(
                Array(PersonRow.park.prefix(10)), columns: columns, variant: variant, size: size, pagination: nil,
                scroll: .init(x: 1500, y: scrolls ? 240 : nil), surface: .exampleSurface
            )
        }
    }
}

struct TableLoadingDemo: View {
    @State private var loading = true
    @State private var hasData = false

    var body: some View {
        ExampleBlock(
            title: "Loading with fixed columns",
            note: "Placeholder rows while there are none yet, and a spinner over those there are.",
            code: TableCode.loading
        ) {
            ExampleControl(name: "loading", value: $loading)
            ExampleControl(name: "withData", value: $hasData)
        } content: {
            NoraUI.Table(
                hasData ? Array(PersonRow.park.prefix(6)) : [],
                columns: [.init("ID", value: \.id, width: 120, fixed: .start), .init("Name", value: \.name, width: 220)]
                    + (1 ... 5).map { .init("Target \($0)", value: \.address, width: 220) }
                    + [.init("Action", width: 80, align: .trailing, fixed: .end) { _ in TableActionButton() }],
                pagination: nil, scroll: .init(x: 1600), loading: loading, loadingTip: "Loading", surface: .exampleSurface
            )
        }
    }
}

// MARK: Surfaces

struct TableSurfacesDemo: View {
    @State private var scrolls = true
    @State private var selects = true
    @State private var sums = true

    private static let columns: [TableColumnType<SurfaceRow>] = {
        let tokens: [TableColumnType<SurfaceRow>] = (1 ... 4).map { .init("Tokens \($0)", value: \.tokens, width: 140) }
        return [
            .init("Model", value: \.model, width: 140, fixed: .start),
            .init("Provider", value: \.provider, width: 160),
            .init("Note", value: \.note, width: 320),
        ] + tokens + [
            .init("Spend", value: { "$" + $0.spend.formatted(.number.precision(.fractionLength(2))) }, width: 120, align: .trailing, fixed: .end),
        ]
    }()

    var body: some View {
        ExampleBlock(
            title: "Variants and surfaces",
            note: "The three variants with everything that lies on another: the header, pinned columns, lit and selected rows, and a total that stays.",
            code: TableCode.surfaces
        ) {
            ExampleControl(name: "scrollY", value: $scrolls)
            ExampleControl(name: "selection", value: $selects)
            ExampleControl(name: "summary", value: $sums)
        } content: {
            VStack(alignment: .leading, spacing: 24) {
                ForEach([TableVariant.filled, .outlined, .borderless], id: \.self) { variant in
                    VStack(alignment: .leading, spacing: 8) {
                        NoraUI.Text("variant: .\(variant.rawValue)", type: .secondary)
                        table(variant)
                    }
                }
            }
        }
    }

    private func table(_ variant: TableVariant) -> some View {
        NoraUI.Table(
            SurfaceRow.all, columns: Self.columns, variant: variant, pagination: nil,
            selection: selects ? .init(initial: [1, 2]) : nil, scroll: .init(x: 1400, y: scrolls ? 240 : nil), surface: .exampleSurface
        )
        .summary(fixed: .bottom) { rows in
            guard sums else { return [] }
            let total = rows.map(\.spend).reduce(0, +)
            return [.init([
                .init("Total", columns: selects ? 2 : 1), .init(columns: 6),
                .init("$" + total.formatted(.number.precision(.fractionLength(2))), align: .trailing),
            ])]
        }
    }
}

// MARK: Merged cells and headers

struct TableMergingDemo: View {
    @State private var variant = TableVariant.outlined

    var body: some View {
        ExampleBlock(
            title: "colSpan and rowSpan",
            note: "span says how many columns and rows a cell takes, and zero leaves it out. headerSpan does so for the header.",
            code: TableCode.merging
        ) {
            ExampleControl(name: "variant", values: TableVariant.allCases, value: $variant)
        } content: {
            NoraUI.Table(
                RegionRow.all,
                columns: [
                    .init("Provider", value: \.provider, width: 140, fixed: .start).span(RegionRow.span(\.provider)),
                    .init("Model", value: \.model, width: 180),
                    .init("Region", value: \.region, width: 140).span(RegionRow.span(\.region)),
                    .init("Usage", value: { $0.tokens.formatted() }, width: 120, headerSpan: 2),
                    .init("Bar", width: 200, headerSpan: 0) { row in
                        Capsule().fill(Color.themed { $0.content.primary }).frame(width: CGFloat(row.tokens) / 100, height: 6)
                    },
                ] + (1 ... 3).map { .init("Extra \($0)", value: { _ in "—" }, width: 160) },
                variant: variant, pagination: nil, scroll: .init(x: 1300), surface: .exampleSurface
            )
        }
    }
}

struct TableGroupingDemo: View {
    private struct Resident: Identifiable {
        let id: Int
        var name: String { id.isMultiple(of: 2) ? "John Brown" : "Joe Black" }
        var age: Int { id + 1 }
    }

    var body: some View {
        ExampleBlock(
            title: "Grouping table head", note: "Columns under columns, as deep as they go. Sorting, filters and pinning work among them.",
            code: TableCode.grouping
        ) {
            NoraUI.Table(
                (0 ..< 100).map { Resident(id: $0) },
                columns: [
                    .init("Name", value: \.name, width: 130, fixed: .start)
                        .filters([.init("Joe"), .init("John")]) { $1.name.hasPrefix($0) },
                    .init("Other", children: [
                        .init("Age", value: \.age, width: 110).sorter(by: \.age),
                        .init("Address", children: [
                            .init("Street", value: { _ in "Lake Park" }, width: 150),
                            .init("Block", children: [
                                .init("Building", value: { _ in "C" }, width: 100),
                                .init("Door No.", value: { _ in 2035 }, width: 100),
                            ]),
                        ]),
                    ]),
                    .init("Company", children: [
                        .init("Company Address", value: { _ in "Lake Street 42" }, width: 200),
                        .init("Company Name", value: { _ in "SoftLake Co" }, width: 200),
                    ]),
                    .init("Gender", value: { _ in "M" }, width: 80, fixed: .end),
                ],
                variant: .outlined, size: .small, scroll: .init(x: 1100, y: 240), surface: .exampleSurface
            )
        }
    }
}

// MARK: Editing

struct TableEditDemo: View {
    @State private var people: [PersonRow] = (0 ..< 100).map { .init(id: "\($0)", name: "Edward \($0)", age: 32, address: "London Park no. \($0)") }
    @State private var draft: PersonRow?
    @State private var age: Double? = 0
    @State private var asks = false

    var body: some View {
        ExampleBlock(
            title: "Editable rows", note: "A cell draws a field while its row is edited. Another page gives the edit up.", code: TableCode.edit
        ) {
            NoraUI.Table(
                people,
                columns: [
                    .init("Name", width: .percent(25)) { field($0, \.name, "Name") },
                    .init("Age", width: .percent(15)) { person in
                        if isEditing(person) { InputNumber(value: $age, min: 0) } else { SwiftUI.Text("\(person.age)") }
                    },
                    .init("Address", width: .percent(40)) { field($0, \.address, "Address") },
                    .init("Action", align: .trailing) { actions($0) },
                ],
                variant: .outlined, surface: .exampleSurface
            ) { _, action in if action == .paginate { draft = nil } }
        }
    }

    private func isEditing(_ person: PersonRow) -> Bool { draft?.id == person.id }

    @ViewBuilder private func field(_ person: PersonRow, _ value: WritableKeyPath<PersonRow, String>, _ name: String) -> some View {
        if isEditing(person) {
            VStack(alignment: .leading, spacing: 4) {
                Input(value: Binding { draft?[keyPath: value] ?? "" } set: { draft?[keyPath: value] = $0 })
                if draft?[keyPath: value].isEmpty == true { NoraUI.Text("Please enter the \(name.lowercased())", type: .danger, fontSize: 12) }
            }
        } else {
            SwiftUI.Text(person[keyPath: value])
        }
    }

    @ViewBuilder private func actions(_ person: PersonRow) -> some View {
        if isEditing(person) {
            HStack(spacing: 4) {
                ActionIcon(icon: .tick02, title: "Save", variant: .filled, size: .small, action: save)
                Popover(trigger: .click, open: $asks) {
                    VStack(alignment: .leading, spacing: 12) {
                        NoraUI.Text("Sure to cancel?")
                        HStack(spacing: 8) {
                            NoraUI.Button("Cancel", size: .small) { asks = false }
                            NoraUI.Button("OK", variant: .primary, size: .small) { (asks, draft) = (false, nil) }
                        }
                    }
                } label: {
                    ActionIcon(icon: .cancel01, variant: .filled, size: .small) { asks.toggle() }
                }
            }
        } else {
            ActionIcon(icon: .pencilEdit02, title: "Edit", variant: .filled, size: .small, disabled: draft != nil) {
                draft = person
                age = Double(person.age)
            }
        }
    }

    private func save() {
        guard var draft, let age, !draft.name.isEmpty, !draft.address.isEmpty,
              let index = people.firstIndex(where: { $0.id == draft.id }) else { return }
        draft.age = Int(age)
        people[index] = draft
        self.draft = nil
    }
}

// MARK: Dragging

struct TableColumnDragDemo: View {
    @State private var order = ["Name", "Gender", "Age", "Email", "Address"]

    var body: some View {
        ExampleBlock(title: "Drag column sorting", note: "Drag a header to move its column.", code: TableCode.columnDrag) {
            NoraUI.Table(
                PersonRow.few,
                columns: order.map { title in .init(title) { SwiftUI.Text(text($0, title)) } },
                pagination: nil
            )
            .onReorderColumns { order = $0 }
        }
    }

    private func text(_ person: PersonRow, _ title: String) -> String {
        switch title {
        case "Name": person.name
        case "Gender": person.age > 40 ? "female" : "male"
        case "Age": "\(person.age)"
        case "Email": person.name.lowercased().replacingOccurrences(of: " ", with: ".") + "@example.com"
        default: person.address
        }
    }
}

struct TableRowDragDemo: View {
    @State private var people = Array(PersonRow.few.prefix(3))

    var body: some View {
        ExampleBlock(title: "Drag sorting with handler", note: "A TableDragHandle in a cell moves its row.", code: TableCode.rowDrag) {
            NoraUI.Table(people, columns: [
                .init("", key: "sort", width: 64, align: .center) { _ in TableDragHandle() },
                .init("Name", value: \.name), .init("Age", value: \.age), .init("Address", value: \.address),
            ])
            .onReorder { people = $0 }
        }
    }
}

// MARK: One line

struct TableEllipsisDemo: View {
    enum Tip: String, CaseIterable { case title = "whole text", custom = "custom tooltip" }

    @State private var variant = TableVariant.borderless
    @State private var ellipsis = true
    @State private var tip = Tip.title

    var body: some View {
        ExampleBlock(
            title: "Ellipsis column",
            note: "Cells and headers keep to one line, and what they say shows on hover. Without showTitle a cell shows a tooltip of its own.",
            code: TableCode.ellipsis
        ) {
            ExampleControl(name: "variant", values: TableVariant.allCases, value: $variant)
            ExampleControl(name: "ellipsis", value: $ellipsis)
            ExampleControl(name: "tooltip", values: Tip.allCases, value: $tip)
        } content: {
            NoraUI.Table(
                Array(PersonRow.few.prefix(3)),
                columns: [
                    .init("Name") { TableLink(title: $0.name) },
                    .init("Age", value: \.age, width: 80),
                    .init("Location", children: [.init("City") { SwiftUI.Text($0.address.components(separatedBy: " No.")[0]) }, long("Address", key: "1")]),
                    long("Long Column Long Column Long Column", key: "2"), long("Long Column", key: "3"),
                ],
                variant: variant, pagination: nil, scroll: .init(x: 760), surface: .exampleSurface
            )
        }
    }

    private func long(_ title: String, key: String) -> TableColumnType<PersonRow> {
        guard tip == .custom else {
            return .init(title, key: key, value: { "\($0.address), \($0.address)" }, ellipsis: .init(ellipsis))
        }
        return .init(title, key: key, ellipsis: .init(ellipsis, showTitle: false)) { person in
            Tooltip("\(person.address), \(person.address)", placement: .topLeft) {
                SwiftUI.Text("\(person.address), \(person.address)")
            }
        }
    }
}

// MARK: Totals

struct TableSummaryDemo: View {
    private struct Note: Identifiable {
        let id: Int
        var name: String { ["Light", "Bamboo", "Little"][id % 3] }
    }

    var body: some View {
        ExampleBlock(
            title: "Summary", note: "Rows that sum up those of the page. Fixed, they stay under the rows, or under the header, while those scroll.",
            code: TableCode.summary
        ) {
            VStack(spacing: 24) {
                NoraUI.Table(
                    LoanRow.all, columns: [.init("Name", value: \.name), .init("Borrow", value: \.borrow), .init("Repayment", value: \.repayment)],
                    variant: .outlined, pagination: nil, surface: .exampleSurface
                )
                .summary { rows in
                    let (borrow, repayment) = (rows.map(\.borrow).reduce(0, +), rows.map(\.repayment).reduce(0, +))
                    return [
                        .init([.init("Total"), .init { NoraUI.Text("\(borrow)", type: .danger) }, .init("\(repayment)")]),
                        .init([.init("Balance"), .init(columns: 2, align: .center) { NoraUI.Text("\(borrow - repayment)", type: .danger) }]),
                    ]
                }
                NoraUI.Table(
                    (0 ..< 20).map { Note(id: $0) },
                    columns: [
                        .init("Name", value: \.name, width: 100, fixed: .start),
                        .init("Description", value: { _ in "Everything that has a beginning, has an end." }),
                    ],
                    variant: .outlined, pagination: nil, scroll: .init(x: 2000, y: 300), surface: .exampleSurface
                )
                .summary(fixed: .bottom) { _ in [.init([.init("Summary"), .init("This is a summary content")])] }
            }
        }
    }
}

// MARK: Ten thousand rows

struct TableVirtualDemo: View {
    enum Count: String, CaseIterable { case none = "0", some = "100", many = "10000" }

    private struct Record: Identifiable {
        let id: Int
        var hex: String { String(id, radix: 16) }
    }

    @State private var variant = TableVariant.outlined
    @State private var fixed = true
    @State private var expands = false
    @State private var selects = true
    @State private var count = Count.many
    @State private var records = (0 ..< 10000).map { Record(id: $0) }
    @State private var proxy = TableProxy()

    private var columns: [TableColumnType<Record>] {
        let start: TableColumnFixed? = fixed ? .start : nil
        let first = TableColumnType<Record>("FirstName", value: { "First_\($0.hex)" }, width: 100, fixed: start)
        return [
            .init("ID", value: \.id, width: 72, fixed: start),
            // Open rows would break the cells that take four.
            expands ? first : first.span { _, index in .init(rows: index % 4 == 0 ? 4 : 0) },
            .init("LastName", value: { "Last_\($0.hex)" }, width: 100, fixed: start),
            .init("Group", value: { $0.id / 4 }, width: 120),
            .init("Address 1", value: { "New York No. \($0.id) Lake Park" }, width: 300),
            .init("Address 2", value: { "London No. \($0.id) Lake Park" }, width: 300),
            .init("Address 3", value: { "Sydney No. \($0.id) Lake Park" }, width: 300),
            .init("Action", width: 80, align: .trailing, fixed: fixed ? .end : nil) { _ in TableActionButton() },
        ]
    }

    var body: some View {
        ExampleBlock(
            title: "Virtual list", note: "Only the rows in sight are drawn. A TableProxy scrolls to a row by its place or its id.", code: TableCode.virtual
        ) {
            ExampleControl(name: "variant", values: TableVariant.allCases, value: $variant)
            ExampleControl(name: "fixed", value: $fixed)
            ExampleControl(name: "expandable", value: $expands)
            ExampleControl(name: "selection", value: $selects)
            ExampleControl(name: "rows", values: Count.allCases, value: $count)
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    NoraUI.Button("Top", size: .small) { proxy.scrollTo(top: 0) }
                    NoraUI.Button("Index 999", size: .small) { proxy.scrollTo(index: 999) }
                    NoraUI.Button("ID 5000 (start)", size: .small) { proxy.scrollTo(id: 5000, align: .start) }
                    NoraUI.Button("Index 200 (end, offset 20)", size: .small) { proxy.scrollTo(index: 200, align: .end, offset: 20) }
                }
                NoraUI.Table(
                    records, columns: columns, variant: variant, pagination: nil, selection: selects ? .init(fixed: true) : nil,
                    expandable: expands ? .init(isExpandable: { $0.id.isMultiple(of: 2) }) { SwiftUI.Text("Expanded New York No. \($0.id) Lake Park") } : nil,
                    scroll: .init(x: 2000, y: 400), virtual: true, surface: .exampleSurface, proxy: proxy
                )
            }
        }
        .onChange(of: count) { records = (0 ..< (Int(count.rawValue) ?? 0)).map { Record(id: $0) } }
    }
}

// MARK: A header that stays with the page

struct TableStickyDemo: View {
    @State private var top = false

    var body: some View {
        ExampleBlock(
            title: "Fixed header with the page", note: "The box stands in for the page: the header and the total stay at its edges while it scrolls.",
            code: TableCode.sticky
        ) {
            ScrollView {
                NoraUI.Table(
                    PersonRow.park, columns: [.init("Full Name", value: \.name, width: 160), .init("Age", value: \.age, width: 80)]
                        + (1 ... 3).map { .init("Column \($0)", value: \.address) },
                    pagination: nil, sticky: true, surface: .exampleSurface
                )
                .summary(fixed: top ? .top : .bottom) { _ in
                    [.init([
                        .init(columns: 2) { Switch(isOn: $top, label: top ? "Fixed top" : "Fixed bottom") },
                        .init("Summary", columns: 3),
                    ])]
                }
            }
            .frame(height: 400)
        }
    }
}

// MARK: Title bar and compact pager

struct TableBarDemo: View {
    @State private var variant = TableVariant.outlined
    @State private var last = "Right-click a row"

    var body: some View {
        ExampleBlock(
            title: "Title bar, search and menu",
            note: "titleBar shows the title with how many rows there are, searchable a box that searches them, compact a pager of one line, and rowMenu a menu for each row.",
            code: TableCode.bar
        ) {
            ExampleControl(name: "variant", values: TableVariant.allCases, value: $variant)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                NoraUI.Table(
                    UsageRow.all, columns: [
                        .init("Model", value: \.model).sorter(by: \.model), .init("Provider", value: \.provider),
                        .init("Calls", value: { $0.calls.formatted() }, align: .trailing).sorter(by: \.calls),
                    ],
                    variant: variant, size: .small, pagination: .init(pageSize: 5, variant: .compact), title: "Models",
                    titleBar: true, searchable: true, surface: .exampleSurface
                )
                .rowMenu { row in
                    [
                        .init(key: "open", label: "Open \(row.model)", icon: .table) { last = "Opened \(row.model)" },
                        .init(key: "delete", label: "Delete", icon: .delete02, danger: true) { last = "Deleted \(row.model)" },
                    ]
                }
                NoraUI.Text(last, type: .secondary, fontSize: 12)
            }
        }
    }
}
