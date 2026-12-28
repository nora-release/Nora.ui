import SwiftUI
import ThemeKit

private let tocListSpace = "toc-list"

/// A link of a table of contents being clicked. Call `preventDefault()` to handle the
/// navigation yourself; the table then neither scrolls nor moves its active row.
@MainActor
public final class TocClickEvent {
    public let item: FlatTocItem
    public private(set) var isDefaultPrevented = false

    init(item: FlatTocItem) {
        self.item = item
    }

    public func preventDefault() {
        isDefaultPrevented = true
    }
}

/// A table of contents that follows the scroll, as LobeHub UI's Toc: an outline rail down its
/// links that steps in beside nested headings, and a highlight that slides along it to the
/// active one. The active row is the last heading whose top has passed `offset` below the top
/// of the scroll view `scroll` follows; a nested heading also marks its section. Clicking a
/// link scrolls its heading to the top, smoothly unless motion is reduced, and keeps that link
/// active until the scroll ends. `activeKey` (an id or a key) sets the active row instead.
public struct Toc: View {
    private let items: [FlatTocItem]
    private let scroll: TocScroll?
    private let activeKey: String?
    private let offset: CGFloat
    private let onChange: ((String?) -> Void)?
    private let onClick: ((TocClickEvent) -> Void)?

    @State private var spyActiveId: String?
    @State private var rows: [Int: CGRect] = [:]

    /// A table of contents of flat headings.
    public init(
        items: [TocItem],
        scroll: TocScroll? = nil,
        activeKey: String? = nil,
        offset: CGFloat = 96,
        onChange: ((String?) -> Void)? = nil,
        onClick: ((TocClickEvent) -> Void)? = nil
    ) {
        self.init(flat: TocItems.flatten(items), scroll: scroll, activeKey: activeKey, offset: offset, onChange: onChange, onClick: onClick)
    }

    /// A table of contents of an anchor tree: sections, and sections within them.
    public init(
        items: [AnchorItem],
        scroll: TocScroll? = nil,
        activeKey: String? = nil,
        offset: CGFloat = 96,
        onChange: ((String?) -> Void)? = nil,
        onClick: ((TocClickEvent) -> Void)? = nil
    ) {
        self.init(flat: TocItems.flatten(items), scroll: scroll, activeKey: activeKey, offset: offset, onChange: onChange, onClick: onClick)
    }

    private init(
        flat: [FlatTocItem], scroll: TocScroll?, activeKey: String?, offset: CGFloat,
        onChange: ((String?) -> Void)?, onClick: ((TocClickEvent) -> Void)?
    ) {
        items = flat
        self.scroll = scroll
        self.activeKey = activeKey
        self.offset = offset
        self.onChange = onChange
        self.onClick = onClick
    }

    public var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.key) { index, item in
                    TocLink(
                        item: item,
                        active: item.id == activeId,
                        parent: item.id == parentId,
                        action: { navigate(item) }
                    )
                    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(tocListSpace)) }) { rows[index] = $0 }
                }
            }
            .coordinateSpace(.named(tocListSpace))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(alignment: .topLeading) { rail }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("On this page")
            .onChange(of: scroll?.tops, initial: true) { spy() }
            .onChange(of: scroll?.isScrollingToLink) { spy() }
        }
    }

    // MARK: Rail

    private static let glide = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.46)

    private var path: TocPath {
        guard rows.count == items.count else { return .empty }
        return TocPath.build(items.indices.map { index in
            let frame = rows[index] ?? .zero
            return TocPathRow(top: frame.minY, bottom: frame.maxY, level: items[index].level)
        })
    }

    private var rail: some View {
        let path = path
        let index = items.firstIndex { $0.id == activeId }
        let range = index.flatMap { path.ranges.indices.contains($0) ? path.ranges[$0] : nil }
        let length = max(path.length, 1)
        return ZStack(alignment: .topLeading) {
            TocRailShape(rail: path)
                .stroke(Color.themed { $0.content.border }, style: StrokeStyle(lineWidth: 1, lineCap: .round))
            if let range {
                TocRailShape(rail: path)
                    .trim(from: range.lowerBound / length, to: range.upperBound / length)
                    .stroke(Color.textPrimary, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .animation(Self.glide, value: range)
            }
        }
        .frame(width: 16)
        .frame(maxHeight: .infinity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Active row

    private var controlledId: String? {
        guard let activeKey, !activeKey.isEmpty else { return nil }
        let id = TocItems.id(from: activeKey)
        if items.contains(where: { $0.id == id }) { return id }
        return items.first { $0.key == activeKey }?.id
    }

    private var activeId: String? {
        if let controlledId { return controlledId }
        if let spyActiveId, items.contains(where: { $0.id == spyActiveId }) { return spyActiveId }
        return items.first?.id
    }

    private var parentId: String? {
        TocItems.parentId(of: activeId, in: items)
    }

    private func spy() {
        guard let scroll, !scroll.isScrollingToLink else { return }
        let next = TocItems.activeId(items, tops: scroll.tops, offset: offset)
        guard next != spyActiveId else { return }
        spyActiveId = next
        onChange?(next)
    }

    private func navigate(_ item: FlatTocItem) {
        let event = TocClickEvent(item: item)
        onClick?(event)
        guard !event.isDefaultPrevented, let scroll, scroll.tops[item.id] != nil else { return }
        spyActiveId = item.id
        onChange?(item.id)
        scroll.scroll(to: item.id)
    }
}

private struct TocRailShape: Shape {
    let rail: TocPath

    func path(in _: CGRect) -> Path {
        Path(rail.path)
    }
}

private struct TocLink: View {
    let item: FlatTocItem
    let active: Bool
    let parent: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            SwiftUI.Text(verbatim: item.title)
                .font(.app(size: 13, weight: active || parent ? .medium : .regular))
                .foregroundStyle(active || parent || isHovered ? Color.textPrimary : Color.textSecondary)
                .multilineTextAlignment(.leading)
                .frame(minHeight: 20)
                .padding(.vertical, 5)
                .padding(.leading, item.level == .h3 ? 34 : 22)
                .padding(.trailing, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .animation(.easeOut(duration: 0.16), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
