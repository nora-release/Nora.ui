import SwiftUI
import ThemeKit

// After LobeHub UI's SortableList (MIT, see LICENSE).

/// Rows the person puts in an order of their own, by dragging a row's `SortableDragHandle` or with
/// the keys. Draw each row as a `SortableItem` with a handle in it.
public struct SortableList<Item: Identifiable, Row: View>: View {
    @Binding private var items: [Item]
    private let gap: CGFloat
    private let onChange: (([Item]) -> Void)?
    private let row: (Item) -> Row
    private var overlay: ((Item) -> AnyView)?

    @State private var model = SortableModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - items: The rows' items, set in their new order as a row is dropped.
    ///   - gap: The room between rows.
    ///   - onChange: Called with the new order.
    public init(
        _ items: Binding<[Item]>,
        gap: CGFloat = 8,
        onChange: (([Item]) -> Void)? = nil,
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        _items = items
        self.gap = gap
        self.onChange = onChange
        self.row = row
    }

    /// Draws the copy that follows the pointer your way; without it that is the row itself.
    public func renderOverlay(@ViewBuilder _ render: @escaping (Item) -> some View) -> Self {
        var copy = self
        copy.overlay = { AnyView(render($0)) }
        return copy
    }

    public var body: some View {
        let _ = connect()
        VStack(alignment: .leading, spacing: gap) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                SortableRow(model: model, id: AnyHashable(item.id), index: index, content: row(item))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SortableProbe(scroller: model.scroller))
        .overlay(alignment: .topLeading) {
            SortableOverlay(model: model) { id in
                if let item = items.first(where: { AnyHashable($0.id) == id }) {
                    if let overlay { overlay(item) } else { row(item) }
                }
            }
        }
        .coordinateSpace(.named(SortableSpace.list))
        // Over what comes after the list, which a row may be dragged across.
        .zIndex(model.active == nil ? 0 : 1)
        .onChange(of: items.map { AnyHashable($0.id) }) { _, ids in
            if model.isMoving { model.cancel() }
            model.frames = model.frames.filter { ids.contains($0.key) }
        }
        .onDisappear { model.cancel() }
    }

    private func connect() {
        model.ids = items.map { AnyHashable($0.id) }
        model.gap = gap
        model.reduceMotion = reduceMotion
        model.move = { from, to in
            guard items.indices.contains(from), items.indices.contains(to) else { return }
            let moved = SortableMath.moved(items, from: from, to: to)
            items = moved
            onChange?(moved)
        }
    }
}

enum SortableSpace { case list }

/// What a handle moves.
struct SortableHandleTarget {
    let model: SortableModel
    let id: AnyHashable
}

extension EnvironmentValues {
    /// Nil in the copy that follows the pointer, whose handle does nothing.
    @Entry var sortableTarget: SortableHandleTarget?
}

/// A row in its place, making room for the one being moved.
private struct SortableRow<Content: View>: View {
    let model: SortableModel
    let id: AnyHashable
    let index: Int
    let content: Content

    var body: some View {
        content
            .environment(\.sortableTarget, SortableHandleTarget(model: model, id: id))
            .frame(maxWidth: .infinity, alignment: .leading)
            .opacity(model.active == id ? 0.4 : 1)
            .offset(y: model.shift(index))
            // Outside the shift, which would otherwise count towards the row's place and undo itself.
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(SortableSpace.list)) } action: { model.frames[id] = $0 }
    }
}

/// The copy that follows the pointer.
private struct SortableOverlay<Content: View>: View {
    let model: SortableModel
    @ViewBuilder let content: (AnyHashable) -> Content

    var body: some View {
        if let active = model.active {
            content(active)
                .environment(\.sortableTarget, nil)
                .frame(maxWidth: .infinity, alignment: .leading)
                .offset(y: model.top)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .transition(.identity)
        }
    }
}
