import Hugeicons
import SwiftUI
import ThemeKit

/// A table's one-line pager: "1-5 of 8 ‹ 1 / 2 ›".
struct TableCompactPager: View {
    let page: Int
    let size: Int
    let total: Int
    let go: (Int) -> Void

    var body: some View {
        let count = PaginationMath.pageCount(total: total, pageSize: size)
        HStack(spacing: 12) {
            SwiftUI.Text(verbatim: "\(total == 0 ? 0 : (page - 1) * size + 1)-\(min(total, page * size)) of \(total)")
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                ActionIcon(icon: .arrowLeft01, size: .custom(blockSize: 24, borderRadius: 8, size: 12), disabled: page <= 1) { go(page - 1) }
                    .accessibilityLabel("Previous page")
                SwiftUI.Text(verbatim: "\(page) / \(count)").frame(minWidth: 48)
                ActionIcon(icon: .arrowRight01, size: .custom(blockSize: 24, borderRadius: 8, size: 12), disabled: page >= count) { go(page + 1) }
                    .accessibilityLabel("Next page")
            }
        }
        .font(.app(size: 11))
        .monospacedDigit()
        .foregroundStyle(.textTertiary)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .overlay(alignment: .top) { Rectangle().fill(Color.separatorLine).frame(height: 1) }
    }
}

/// A bar over a table with its title, how many rows it has and a box that searches them.
struct TableTitleBar: View {
    let title: AnyView?
    let count: Int
    let search: Binding<String>?

    var body: some View {
        HStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let title { title.font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary).lineLimit(1) }
                SwiftUI.Text(verbatim: "\(count) rows")
                    .font(.app(size: 11)).monospacedDigit().foregroundStyle(.textTertiary).fixedSize()
            }
            Spacer(minLength: 0)
            if let search {
                Input(value: search, placeholder: "Search rows", prefix: .icon(.search01), size: .small, allowClear: true)
                    .frame(maxWidth: 224)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }
}

/// Finds the scroll view a table is in, for its proxy, and keeps its bar beside the rows alone.
struct TableScroller: NSViewRepresentable {
    let insets: NSEdgeInsets
    let found: @MainActor (NSScrollView) -> Void

    func makeNSView(context _: Context) -> Probe { Probe() }

    func updateNSView(_ view: Probe, context _: Context) {
        view.found = found
        view.insets = insets
        view.tell()
    }

    final class Probe: NSView {
        var found: (@MainActor (NSScrollView) -> Void)?
        var insets = NSEdgeInsetsZero

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            tell()
        }

        override func hitTest(_: NSPoint) -> NSView? { nil }

        func tell() {
            guard window != nil, let scrollView = enclosingScrollView else { return }
            scrollView.adoptNoraScrollers()
            if !NSEdgeInsetsEqual(scrollView.scrollerInsets, insets) { scrollView.scrollerInsets = insets }
            found?(scrollView)
        }
    }
}
