import SwiftUI
import ThemeKit
import NoraUI

/// Pagination, laid out as LobeHub UI documents it: pagers, then its parameters.
struct PaginationExample: View {
    @State private var current = 6
    @State private var size = PaginationSize.middle
    @State private var showLessItems = false
    @State private var showSizeChanger = false
    @State private var quickJumper = PaginationJumperChoice.off
    @State private var simple = false
    @State private var disabled = false
    @State private var total = 230

    @State private var basicCurrent = 3
    @State private var basicPageSize = 10

    var body: some View {
        ExamplePage(
            title: "Pagination",
            summary: "Page navigation with a windowed page list, prev/next controls, and an optional page-size changer."
        ) {
            ExampleBlock(
                title: "Default",
                note: "Hover the dots to jump five pages (three with showLessItems).",
                code: PaginationCode.default(
                    total: total, size: size, showLessItems: showLessItems, showSizeChanger: showSizeChanger,
                    jumper: quickJumper, simple: simple, disabled: disabled
                )
            ) {
                ExampleControl(name: "total", values: [0, 30, 230, 1000], label: { "\($0)" }, value: $total)
                ExampleControl(name: "size", values: PaginationSize.allCases, label: \.rawValue, value: $size)
                ExampleControl(name: "showLessItems", value: $showLessItems)
                ExampleControl(name: "showSizeChanger", value: $showSizeChanger)
                ExampleControl(name: "showQuickJumper", values: PaginationJumperChoice.allCases, label: \.label, value: $quickJumper)
                ExampleControl(name: "simple", value: $simple)
                ExampleControl(name: "disabled", value: $disabled)
            } content: {
                Pagination(
                    total: total,
                    current: $current,
                    showSizeChanger: showSizeChanger,
                    showQuickJumper: quickJumper.value,
                    simple: simple ? true : false,
                    showLessItems: showLessItems,
                    size: size,
                    disabled: disabled
                )
                .padding(16)
                .frame(minHeight: 120)
            }
            ExampleBlock(title: "Basic", code: PaginationCode.basic) {
                Flexbox(align: .start, gap: 16, padding: 16) {
                    Pagination(
                        total: 230,
                        current: $basicCurrent,
                        pageSize: $basicPageSize,
                        showSizeChanger: true,
                        showTotal: { total, range in "\(range.0)-\(range.1) of \(total)" }
                    )
                    Pagination(total: 80, defaultCurrent: 1, defaultPageSize: 10, size: .small)
                    Pagination(total: 100, defaultPageSize: 10, disabled: true)
                }
            }
            ExampleBlock(
                title: "Simple",
                note: "simple is the compact prev [current] / pages next pager; .readOnly shows the current page as text.",
                code: PaginationCode.simple
            ) {
                Flexbox(align: .start, gap: 16, padding: 16) {
                    Pagination(total: 50, defaultCurrent: 2, simple: true)
                    Pagination(total: 50, defaultCurrent: 2, simple: .readOnly)
                }
            }
            ExampleBlock(
                title: "Quick Jumper",
                note: "A \"Go to\" field after the pager. Text that is not a whole number is ignored, and a page past either end goes to that end.",
                code: PaginationCode.jumper
            ) {
                Flexbox(align: .start, gap: 16, padding: 16) {
                    Pagination(total: 500, showQuickJumper: true)
                    Pagination(total: 500, showQuickJumper: .goButton(), showLessItems: true)
                }
            }
            ExampleBlock(title: "Align", note: "align lays the pager out as a full-width row.", code: PaginationCode.align) {
                Flexbox(gap: 12, padding: 16) {
                    ForEach(PaginationAlign.allCases, id: \.self) { align in
                        Pagination(total: 50, align: align)
                    }
                }
            }
            PaginationAPIs()
        }
    }
}

enum PaginationJumperChoice: CaseIterable, Hashable, Sendable {
    case off, on, goButton

    var value: PaginationQuickJumper {
        switch self {
        case .off: false
        case .on: true
        case .goButton: .goButton()
        }
    }

    var label: String {
        switch self {
        case .off: "false"
        case .on: "true"
        case .goButton: ".goButton()"
        }
    }
}

/// Pagination's parameters, as LobeHub UI's documentation lists them.
private struct PaginationAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("current and pageSize are bound when given, else kept by the pager from defaultCurrent and defaultPageSize.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: Self.rows)
        }
    }

    static let rows: [APITable.Row] = [
        .init(property: "total", description: "How many items there are", type: "Int", defaultValue: "-"),
        .init(property: "current", description: "The page shown", type: "Binding<Int>?", defaultValue: "-"),
        .init(property: "defaultCurrent", description: "The first page shown when current is not bound", type: "Int", defaultValue: "1"),
        .init(property: "pageSize", description: "Items on a page", type: "Binding<Int>?", defaultValue: "-"),
        .init(property: "defaultPageSize", description: "Items on a page when pageSize is not bound", type: "Int", defaultValue: "10"),
        .init(property: "onChange", description: "Told the page and the page size when either changes", type: "((Int, Int) -> Void)?", defaultValue: "-"),
        .init(property: "onPageSizeChange", description: "Told the page and the new size when the size changes", type: "((Int, Int) -> Void)?", defaultValue: "-"),
        .init(property: "pageSizeOptions", description: "The sizes offered", type: "[Int]", defaultValue: "[10, 20, 50, 100]"),
        .init(property: "showSizeChanger", description: "Shows the page-size Select; nil shows it when total is above totalBoundaryShowSizeChanger", type: "Bool?", defaultValue: "-"),
        .init(property: "totalBoundaryShowSizeChanger", description: "total above which showSizeChanger defaults to on", type: "Int", defaultValue: "50"),
        .init(property: "showQuickJumper", description: "Shows a \"Go to\" page field; .goButton() adds a confirm button", type: "PaginationQuickJumper", defaultValue: "false"),
        .init(property: "simple", description: "The compact prev [current] / pages next pager; .readOnly shows the page as text", type: "PaginationSimple", defaultValue: "false"),
        .init(property: "showLessItems", description: "One page on each side of the current page instead of two", type: "Bool", defaultValue: "false"),
        .init(property: "showTitle", description: "Native tooltips on the items", type: "Bool", defaultValue: "true"),
        .init(property: "showTotal", description: "Text before the pager, given total and the range shown", type: "((Int, (Int, Int)) -> String)?", defaultValue: "-"),
        .init(property: "size", description: "Size of the items", type: "small | middle", defaultValue: "middle"),
        .init(property: "align", description: "Lays the pager out as a full-width row aligned to start, center or end", type: "PaginationAlign?", defaultValue: "-"),
        .init(property: "disabled", description: "Disables every item", type: "Bool", defaultValue: "false"),
        .init(property: "hideOnSinglePage", description: "Shows nothing when there is one page", type: "Bool", defaultValue: "false"),
        .init(property: "itemRender", description: "Custom content of each item; element is the default content", type: "((Int, PaginationItemType, AnyView) -> AnyView)?", defaultValue: "-"),
    ]
}
