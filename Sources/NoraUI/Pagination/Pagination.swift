import Hugeicons
import SwiftUI
import ThemeKit

/// Page navigation with a windowed page list, previous and next arrows, and an optional
/// page-size changer, as LobeHub UI's Pagination (antd's props): the first and last pages and two
/// on each side of the current one (one with `showLessItems`), the rest folded into dots that jump
/// five pages (three). `current` and `pageSize` are bound when given, else kept here from
/// `defaultCurrent` and `defaultPageSize`; a page count that shrinks below the current page moves
/// it to the last one and says so through `onChange`.
public struct Pagination: View {
    private let total: Int
    private let current: Binding<Int>?
    private let pageSize: Binding<Int>?
    private let onChange: ((Int, Int) -> Void)?
    private let onPageSizeChange: ((Int, Int) -> Void)?
    private let options: Options

    @State private var ownCurrent: Int
    @State private var ownPageSize: Int
    @State private var jumperText = ""
    @State private var simpleText: String?

    /// Everything but the values and what is told of their changes.
    struct Options {
        var pageSizeOptions: [Int]
        var showSizeChanger: Bool?
        var totalBoundaryShowSizeChanger: Int
        var showQuickJumper: PaginationQuickJumper
        var simple: PaginationSimple
        var showLessItems: Bool
        var showTitle: Bool
        var showTotal: ((Int, (Int, Int)) -> String)?
        var size: PaginationSize
        var align: PaginationAlign?
        var disabled: Bool
        var hideOnSinglePage: Bool
        var itemRender: ((Int, PaginationItemType, AnyView) -> AnyView)?
    }

    public init(
        total: Int,
        current: Binding<Int>? = nil,
        defaultCurrent: Int = 1,
        pageSize: Binding<Int>? = nil,
        defaultPageSize: Int = 10,
        onChange: ((_ page: Int, _ pageSize: Int) -> Void)? = nil,
        onPageSizeChange: ((_ current: Int, _ size: Int) -> Void)? = nil,
        pageSizeOptions: [Int] = [10, 20, 50, 100],
        showSizeChanger: Bool? = nil,
        totalBoundaryShowSizeChanger: Int = 50,
        showQuickJumper: PaginationQuickJumper = false,
        simple: PaginationSimple = false,
        showLessItems: Bool = false,
        showTitle: Bool = true,
        showTotal: ((_ total: Int, _ range: (Int, Int)) -> String)? = nil,
        size: PaginationSize = .middle,
        align: PaginationAlign? = nil,
        disabled: Bool = false,
        hideOnSinglePage: Bool = false,
        itemRender: ((_ page: Int, _ type: PaginationItemType, _ element: AnyView) -> AnyView)? = nil
    ) {
        self.total = total
        self.current = current
        self.pageSize = pageSize
        self.onChange = onChange
        self.onPageSizeChange = onPageSizeChange
        options = Options(
            pageSizeOptions: pageSizeOptions, showSizeChanger: showSizeChanger,
            totalBoundaryShowSizeChanger: totalBoundaryShowSizeChanger, showQuickJumper: showQuickJumper,
            simple: simple, showLessItems: showLessItems, showTitle: showTitle, showTotal: showTotal,
            size: size, align: align, disabled: disabled, hideOnSinglePage: hideOnSinglePage, itemRender: itemRender
        )
        _ownCurrent = State(initialValue: defaultCurrent)
        _ownPageSize = State(initialValue: defaultPageSize)
    }

    public var body: some View {
        if !(options.hideOnSinglePage && pageCount <= 1) {
            row
                .disabled(options.disabled)
                .frame(maxWidth: options.align == nil ? nil : .infinity, alignment: frameAlignment)
                .onChange(of: pageCount) { old, new in
                    guard new < old, mergedCurrent > new else { return }
                    commit(new, size: mergedPageSize)
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Pagination")
        }
    }

    private var row: some View {
        HStack(spacing: 4) {
            if let showTotal = options.showTotal {
                SwiftUI.Text(verbatim: showTotal(total, PaginationMath.range(current: displayCurrent, pageSize: mergedPageSize, total: total)))
                    .font(.app(size: 12))
                    .foregroundStyle(.textTertiary)
                    .fixedSize()
                    .padding(.trailing, 8)
            }
            arrow(forward: false)
            if options.simple.isOn {
                simplePager
            } else {
                ForEach(entries, id: \.self, content: entry)
            }
            arrow(forward: true)
            if !options.simple.isOn {
                if showsSizeChanger { sizeChanger.padding(.leading, 8) }
                if options.showQuickJumper.isOn { quickJumper.padding(.leading, 8) }
            }
        }
    }

    // MARK: Values

    private var mergedCurrent: Int { current?.wrappedValue ?? ownCurrent }
    private var mergedPageSize: Int { pageSize?.wrappedValue ?? ownPageSize }
    private var pageCount: Int { PaginationMath.pageCount(total: total, pageSize: mergedPageSize) }
    private var displayCurrent: Int { PaginationMath.clamp(mergedCurrent, pageCount: pageCount) }
    private var jumpStep: Int { options.showLessItems ? 3 : 5 }
    private var showsSizeChanger: Bool { options.showSizeChanger ?? (total > options.totalBoundaryShowSizeChanger) }

    private var entries: [PaginationEntry] {
        PaginationMath.entries(current: displayCurrent, pageCount: pageCount, buffer: options.showLessItems ? 1 : 2)
    }

    private var frameAlignment: Alignment {
        switch options.align {
        case .center: .center
        case .end: .trailing
        case .start, nil: .leading
        }
    }

    private func commit(_ page: Int, size: Int) {
        current?.wrappedValue = page
        ownCurrent = page
        onChange?(page, size)
    }

    private func goTo(_ page: Int) {
        commit(PaginationMath.clamp(page, pageCount: pageCount), size: mergedPageSize)
    }

    private func changePageSize(_ size: Int) {
        let next = PaginationMath.clamp(displayCurrent, pageCount: PaginationMath.pageCount(total: total, pageSize: size))
        pageSize?.wrappedValue = size
        ownPageSize = size
        commit(next, size: size)
        onPageSizeChange?(next, size)
    }

    private func render(_ page: Int, _ type: PaginationItemType, _ element: some View) -> AnyView {
        options.itemRender?(page, type, AnyView(element)) ?? AnyView(element)
    }

    private func title(_ text: String) -> String {
        options.showTitle ? text : ""
    }

    // MARK: Items

    private func arrow(forward: Bool) -> some View {
        let target = forward ? min(pageCount, displayCurrent + 1) : max(1, displayCurrent - 1)
        let iconSize: IconSize = options.size == .small ? 14 : 16
        return SwiftUI.Button { goTo(forward ? displayCurrent + 1 : displayCurrent - 1) } label: {
            render(target, forward ? .next : .prev, Icon(forward ? .arrowRight01 : .arrowLeft01, size: iconSize))
        }
        .buttonStyle(PaginationButtonStyle(size: options.size))
        .disabled(forward ? displayCurrent >= pageCount : displayCurrent <= 1)
        .help(title(forward ? "Next Page" : "Previous Page"))
        .accessibilityLabel(forward ? "Next page" : "Previous page")
    }

    @ViewBuilder
    private func entry(_ entry: PaginationEntry) -> some View {
        switch entry {
        case let .page(page):
            SwiftUI.Button { goTo(page) } label: {
                render(page, .page, SwiftUI.Text(verbatim: "\(page)"))
            }
            .buttonStyle(PaginationButtonStyle(size: options.size, isCurrent: page == displayCurrent))
            .help(title("\(page)"))
            .accessibilityAddTraits(page == displayCurrent ? .isSelected : [])
        case .ellipsisPrev, .ellipsisNext:
            let forward = entry == .ellipsisNext
            let target = forward ? min(pageCount, displayCurrent + jumpStep) : max(1, displayCurrent - jumpStep)
            PaginationJump(forward: forward, size: options.size, content: { render(target, forward ? .jumpNext : .jumpPrev, $0) }) {
                goTo(target)
            }
            .help(title(forward ? "Next \(jumpStep) Pages" : "Previous \(jumpStep) Pages"))
        }
    }

    // MARK: Extras

    private var simplePager: some View {
        HStack(spacing: 6) {
            if options.simple.readOnly {
                SwiftUI.Text(verbatim: "\(displayCurrent)")
            } else {
                PaginationPageField(
                    text: Binding(get: { simpleText ?? "\(displayCurrent)" }, set: { simpleText = $0 }),
                    label: "Current page",
                    size: options.size,
                    disabled: options.disabled,
                    appliesOnBlur: true,
                    apply: applySimple
                )
            }
            SwiftUI.Text(verbatim: "/").foregroundStyle(.textQuaternary)
            SwiftUI.Text(verbatim: "\(pageCount)")
        }
        .font(.app(size: 13).monospacedDigit())
        .foregroundStyle(.textSecondary)
        .fixedSize()
        .help(title("\(displayCurrent)/\(pageCount)"))
    }

    private func applySimple() {
        guard let text = simpleText else { return }
        simpleText = nil
        if let page = PaginationMath.typedPage(text, pageCount: pageCount), page != displayCurrent { goTo(page) }
    }

    private var sizeChanger: some View {
        Select(
            options: options.pageSizeOptions.map { .option("\($0) / page", value: $0) },
            value: Binding(get: { mergedPageSize }, set: { if let size = $0 { changePageSize(size) } }),
            size: options.size == .small ? .small : .middle,
            disabled: options.disabled,
            popupMatchSelectWidth: .fitOptions
        )
        .fixedSize()
    }

    private var quickJumper: some View {
        HStack(spacing: 6) {
            SwiftUI.Text("Go to")
            PaginationPageField(
                text: $jumperText,
                label: "Go to page",
                size: options.size,
                disabled: options.disabled,
                appliesOnBlur: options.showQuickJumper.goButton == nil,
                apply: jump
            )
            if let go = options.showQuickJumper.goButton {
                SwiftUI.Button(go, action: jump).buttonStyle(PaginationButtonStyle(size: options.size))
            } else {
                SwiftUI.Text("Page")
            }
        }
        .font(.app(size: 13))
        .foregroundStyle(.textSecondary)
        .fixedSize()
    }

    /// As rc-pagination: text that is not a whole number is ignored, a number is held to the
    /// pages there are, and the field empties either way.
    private func jump() {
        let text = jumperText
        jumperText = ""
        if let page = PaginationMath.typedPage(text, pageCount: pageCount), page != displayCurrent { goTo(page) }
    }
}
