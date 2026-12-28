import SwiftUI
import ThemeKit
import NoraUI

/// DraggablePanel, laid out as LobeHub UI documents it: the panel and what changes it, folding it
/// with a drag, moving its edge with the keys, its parts, then its parameters.
struct DraggablePanelExample: View {
    @State private var placement = DraggablePanelPlacement.left
    @State private var mode = DraggablePanelMode.fixed
    @State private var minWidth: Double? = 100
    @State private var minHeight: Double? = 0
    @State private var defaultExpand = true
    @State private var expandable = true
    @State private var showBorder = true
    @State private var showHandleWhenCollapsed = false

    var body: some View {
        ExamplePage(
            title: "DraggablePanel",
            summary: "An edge-anchored panel that can be resized by dragging, by keyboard, or collapsed."
        ) {
            ExampleBlock(title: "Default", code: code) {
                ExampleControl(name: "placement", values: DraggablePanelPlacement.allCases, value: $placement)
                ExampleControl(name: "mode", values: DraggablePanelMode.allCases, value: $mode)
                ExampleControl(name: "defaultExpand", value: $defaultExpand)
                ExampleControl(name: "expandable", value: $expandable)
                ExampleControl(name: "showBorder", value: $showBorder)
                ExampleControl(name: "showHandleWhenCollapsed", value: $showHandleWhenCollapsed)
                ExampleNumberControl(name: "minWidth", value: $minWidth, min: 0)
                ExampleNumberControl(name: "minHeight", value: $minHeight, min: 0)
            } content: {
                DraggablePanelStage(placement: placement) {
                    DraggablePanel(
                        placement: placement,
                        mode: mode,
                        min: isVertical ? minHeight.map { CGFloat($0) } : minWidth.map { CGFloat($0) },
                        defaultExpand: defaultExpand,
                        expandable: expandable,
                        showBorder: showBorder,
                        showHandleWhenCollapsed: showHandleWhenCollapsed
                    ) {
                        DraggablePanelWords("Draggable Panel")
                    }
                    .id("\(placement) \(defaultExpand)")
                } content: {
                    DraggablePanelWords("Content")
                }
            }
            ExampleBlock(
                title: "Drag to Collapse",
                note: "collapseThreshold folds the panel once a drag leaves it smaller. Dragged back before letting go, it stays open.",
                code: DraggablePanelCode.collapse
            ) {
                DraggablePanelCollapseDemo()
            }
            ExampleBlock(
                title: "Keyboard",
                note: "The edge is a separator for VoiceOver. With the system's keyboard navigation on, Tab reaches it.",
                code: DraggablePanelCode.keyboard
            ) {
                DraggablePanelKeyboardDemo()
            }
            ExampleBlock(title: "Composition", code: DraggablePanelCode.composition) {
                DraggablePanelStage {
                    DraggablePanel(defaultSize: 320, placement: .left, min: 220, max: 520) {
                        VStack(spacing: 0) {
                            DraggablePanelHeader("Panel")
                            DraggablePanelBody { SwiftUI.Text("Composed from its parts.") }
                            DraggablePanelFooter { SwiftUI.Text("Footer") }
                        }
                        .font(.app(size: 14))
                        .foregroundStyle(.textPrimary)
                    }
                } content: {
                    DraggablePanelWords("Content")
                }
            }
            DraggablePanelAPIs()
        }
    }

    private var isVertical: Bool { placement == .top || placement == .bottom }

    private var code: String {
        DraggablePanelCode.default(
            placement: placement, mode: mode, min: isVertical ? minHeight : minWidth, defaultExpand: defaultExpand,
            expandable: expandable, showBorder: showBorder, showHandleWhenCollapsed: showHandleWhenCollapsed
        )
    }
}

private struct DraggablePanelCollapseDemo: View {
    @State private var expand = true

    var body: some View {
        DraggablePanelStage {
            DraggablePanel(
                defaultSize: 300, placement: .left, min: 180, expand: $expand,
                collapseThreshold: 240, showHandleWhenCollapsed: true
            ) {
                DraggablePanelWords("Drag to Collapse", [
                    "Drag below 240 to see it fold; drag back before letting go to keep it.",
                    "Let go while it is folded and it stays so. The arrow opens it again.",
                    "Double-click the edge for its default size, 300.",
                ])
            }
        } content: {
            DraggablePanelWords("Panel is \(expand ? "expanded" : "collapsed")")
        }
    }
}

private struct DraggablePanelKeyboardDemo: View {
    @State private var width: CGFloat = 320

    var body: some View {
        DraggablePanelStage {
            DraggablePanel(size: $width, defaultSize: 320, placement: .left, min: 200, max: 520) {
                DraggablePanelWords("Keyboard Resize", [
                    "Focus the edge with Tab, then use the left and right arrows.",
                    "Hold Shift, or use Page Up and Page Down, for larger steps.",
                    "Home and End go to the smallest and the largest size.",
                    "Return folds the panel; Escape gives up a drag.",
                ])
            }
        } content: {
            DraggablePanelWords("Width: \(Int(width))")
        }
    }
}

/// A view with a panel at one of its sides.
private struct DraggablePanelStage<Panel: View, Content: View>: View {
    var placement = DraggablePanelPlacement.left
    @ViewBuilder let panel: Panel
    @ViewBuilder let content: Content

    var body: some View {
        Group {
            switch placement {
            case .left: HStack(spacing: 0) { panel; filling }
            case .right: HStack(spacing: 0) { filling; panel }
            case .top: VStack(spacing: 0) { panel; filling }
            case .bottom: VStack(spacing: 0) { filling; panel }
            }
        }
        .frame(height: 320)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    private var filling: some View {
        content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct DraggablePanelWords: View {
    let title: String
    let lines: [String]

    init(_ title: String, _ lines: [String] = []) {
        self.title = title
        self.lines = lines
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SwiftUI.Text(title).font(.app(size: 14)).foregroundStyle(.textPrimary)
            ForEach(lines, id: \.self) { line in
                SwiftUI.Text(line)
                    .font(.app(size: 12))
                    .foregroundStyle(.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(24)
    }
}

/// DraggablePanel's parameters, as LobeHub UI's documentation lists them.
private struct DraggablePanelAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("LobeHub UI's parts (Root, Content, Toggle, Handle) are how a web page builds one; here they are the one view, and its Container is a VStack without spacing. minWidth and minHeight are min, maxWidth and maxHeight max: only the side that moves has one.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            APITable(rows: [
                .init(property: "size", description: "Its width, or height at the top or bottom, when you keep it", type: "Binding<CGFloat>", defaultValue: "-"),
                .init(property: "defaultSize", description: "What it starts at, and a double click on its edge goes back to", type: "CGFloat?", defaultValue: "280, or 180 high"),
                .init(property: "placement", description: "The side it is anchored to; the edge across from it resizes it", type: "DraggablePanelPlacement", defaultValue: ".right"),
                .init(property: "mode", description: "Takes its own room, or lies over what is beside it", type: "DraggablePanelMode", defaultValue: ".fixed"),
                .init(property: "min", description: "The smallest it gets", type: "CGFloat?", defaultValue: "0"),
                .init(property: "max", description: "The largest it gets", type: "CGFloat?", defaultValue: "-"),
                .init(property: "expand", description: "Whether it is open, when you keep it", type: "Binding<Bool>?", defaultValue: "-"),
                .init(property: "defaultExpand", description: "Whether it starts open", type: "Bool", defaultValue: "true"),
                .init(property: "expandable", description: "Shows the arrow that folds and unfolds it while it is pointed at", type: "Bool", defaultValue: "true"),
                .init(property: "collapseThreshold", description: "A drag below this folds it when let go there", type: "CGFloat?", defaultValue: "-"),
                .init(property: "backgroundColor", description: "What it is filled with", type: "Color?", defaultValue: "none, or the surface when it floats"),
                .init(property: "showBorder", description: "Draws a line at its edge", type: "Bool", defaultValue: "true"),
                .init(property: "showHandleWhenCollapsed", description: "Keeps the arrow in sight while it is folded", type: "Bool", defaultValue: "false"),
                .init(property: "showHandleWideArea", description: "Its edge is taken hold of within 8 points rather than 4", type: "Bool", defaultValue: "true"),
                .init(property: "handleLabel", description: "The edge's name for VoiceOver", type: "String", defaultValue: "Resize panel"),
                .init(property: "onExpandChange", description: "Called when it folds or unfolds", type: "((Bool) -> Void)?", defaultValue: "-"),
                .init(property: "onSizeChange", description: "Called with the size and how much it changed, once a drag ends or a key moved the edge", type: "((CGFloat, CGFloat) -> Void)?", defaultValue: "-"),
                .init(property: "onSizeDragging", description: "Called with the same as it is dragged", type: "((CGFloat, CGFloat) -> Void)?", defaultValue: "-"),
            ])
            SwiftUI.Text("Parts").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
            APITable(rows: [
                .init(property: "DraggablePanelHeader", description: "A button that folds the panel, its title, and views after it", type: "(String?, onCollapse, extra)", defaultValue: "-"),
                .init(property: "DraggablePanelBody", description: "Its content, which scrolls when it is longer than the panel", type: "() -> some View", defaultValue: "-"),
                .init(property: "DraggablePanelFooter", description: "A row at its end", type: "() -> some View", defaultValue: "-"),
            ])
        }
    }
}
