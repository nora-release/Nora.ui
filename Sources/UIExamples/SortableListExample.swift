import SwiftUI
import ThemeKit
import NoraUI

/// SortableList, laid out as LobeHub UI documents it: the default, a long list in a scroll area,
/// then its parameters.
struct SortableListExample: View {
    private struct Entry: Identifiable { let id: String }

    @State private var items = (1 ... 4).map { Entry(id: "Item \($0)") }
    @State private var many = (1 ... 24).map { Entry(id: "Item \($0)") }
    @State private var gap: CGFloat = 4
    @State private var variant = BlockVariant.borderless
    @State private var customOverlay = false

    var body: some View {
        ExamplePage(
            title: "SortableList",
            summary: "A list whose rows the person puts in order, by dragging them or with the keys."
        ) {
            ExampleBlock(
                title: "Default",
                note: "Drag a row by its handle; Escape puts it back. With a handle focused, Space picks its row up, the arrows move it, Space drops it. renderOverlay draws the copy that follows the pointer.",
                code: SortableListCode.playground(gap: gap, variant: variant, customOverlay: customOverlay)
            ) {
                ExampleControl(name: "gap", values: [0, 4, 8, 12, 20], label: { "\(Int($0))" }, value: $gap)
                ExampleControl(name: "variant", values: BlockVariant.allCases, value: $variant)
                ExampleControl(name: "useCustomOverlay", value: $customOverlay)
            } content: {
                Group {
                    if customOverlay {
                        list($items).renderOverlay { SortableTicket(name: $0.id) }
                    } else {
                        list($items)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 220)
            }
            ExampleBlock(
                title: "In a scroll area",
                note: "A row held by an edge of the scroll view the list is in scrolls it.",
                code: SortableListCode.scroll
            ) {
                ScrollArea {
                    SortableList($many, gap: 4) { item in
                        SortableItem(variant: .filled) {
                            SortableDragHandle()
                            NoraUI.Text(item.id)
                        }
                    }
                    .padding(12)
                }
                .frame(height: 240)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                section("SortableList", [
                    .init(property: "items", description: "The rows' items, set in their new order as a row is dropped", type: "Binding<[Identifiable]>", defaultValue: "-"),
                    .init(property: "gap", description: "The room between rows", type: "CGFloat", defaultValue: "8"),
                    .init(property: "onChange", description: "Called with the new order", type: "(([Item]) -> Void)?", defaultValue: "-"),
                    .init(property: "row", description: "Draws an item, as a SortableItem", type: "(Item) -> View", defaultValue: "-"),
                    .init(property: ".renderOverlay", description: "Draws the copy that follows the pointer; the row itself without it", type: "(Item) -> View", defaultValue: "-"),
                ])
                section("SortableItem", [
                    .init(property: "variant", description: "Filled, outlined, or nothing behind it", type: "BlockVariant", defaultValue: ".borderless"),
                    .init(property: "content", description: "The row, with a SortableDragHandle in it", type: "() -> View", defaultValue: "-"),
                ])
                section("SortableDragHandle", [
                    .init(property: "icon", description: "What to hold it by", type: "Hugeicon", defaultValue: ".dragDropVertical"),
                    .init(property: "size", description: "As an ActionIcon's", type: "ActionIconSize", defaultValue: ".small"),
                ])
            }
        }
    }

    private func list(_ items: Binding<[Entry]>) -> SortableList<Entry, some View> {
        SortableList(items, gap: gap) { item in
            SortableItem(variant: variant) {
                SortableDragHandle()
                NoraUI.Text(item.id)
            }
        }
    }

    @ViewBuilder private func section(_ title: String, _ rows: [APITable.Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
        APITable(rows: rows)
    }
}

/// The copy LobeHub UI's demo draws of its own: a dashed ticket, a little askew.
private struct SortableTicket: View {
    let name: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        NoraUI.Text("📦 \(name)")
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(Color.hueBlue.opacity(0.1)))
            .overlay(shape.strokeBorder(Color.hueBlue, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
            .rotationEffect(.degrees(2))
    }
}
