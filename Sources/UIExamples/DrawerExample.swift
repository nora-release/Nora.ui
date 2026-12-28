import SwiftUI
import ThemeKit
import NoraUI

/// Drawer, laid out as LobeHub UI documents it: placement, sidebar and nested push, the notes,
/// then the parameters.
struct DrawerExample: View {
    var body: some View {
        ExamplePage(
            title: "Drawer",
            summary: "Edge-anchored panel with four placements, an optional sidebar layout, and nested push behaviour."
        ) {
            ExampleBlock(title: "Placement", code: DrawerCode.placement) {
                DrawerPlacementDemo()
            }
            ExampleBlock(title: "Sidebar", code: DrawerCode.sidebar) {
                DrawerSidebarDemo()
            }
            ExampleBlock(title: "Nested Push", code: DrawerCode.nested) {
                DrawerNestedDemo()
            }
            DrawerNotes()
            DrawerAPIs()
        }
    }
}

private struct DrawerPlacementDemo: View {
    private struct Release: Hashable {
        let date: String
        let status: String
        let title: String
    }

    private static let releases = [
        Release(date: "Mar 12", status: "Shipped", title: "Streaming tool calls"),
        Release(date: "Mar 08", status: "Shipped", title: "Workspace-level model routing"),
        Release(date: "Mar 01", status: "Rolled back", title: "Inline citation previews"),
        Release(date: "Feb 24", status: "Shipped", title: "Prompt library sharing"),
    ]

    @State private var placement = DrawerPlacement.right
    @State private var open = false

    var body: some View {
        Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
            ForEach(DrawerPlacement.allCases, id: \.self) { item in
                NoraUI.Button("Open from \(item.rawValue)") {
                    placement = item
                    open = true
                }
            }
        }
        .background {
            Drawer(open: open, onClose: { open = false }, placement: placement, title: "Release history") {
                VStack(alignment: .leading, spacing: 16) {
                    NoraUI.Text("Deployments to production over the last three weeks.", as: .p)
                        .opacity(0.65)
                    ForEach(Self.releases, id: \.self) { release in
                        VStack(alignment: .leading, spacing: 4) {
                            NoraUI.Text(release.title, weight: .value(.semibold))
                            NoraUI.Text("\(release.date) · \(release.status)", fontSize: 12)
                                .opacity(0.55)
                        }
                        .padding(.leading, 12)
                        .overlay(alignment: .leading) {
                            Rectangle().fill(Color.themed { $0.label.separator }).frame(width: 2)
                        }
                    }
                }
            } footer: {
                NoraUI.Button("Close") { open = false }
                NoraUI.Button("Export changelog", variant: .primary)
            }
        }
    }
}

private struct DrawerSidebarDemo: View {
    private static let sections: [(String, String)] = [
        ("Appearance", "Theme, density, and font preferences applied across every workspace you belong to."),
        ("Data controls", "Retention windows, export requests, and training opt-out for this workspace."),
        ("General", "Workspace name, default locale, and the landing surface members see on sign-in."),
        ("Members", "Seat allocation, invite links, and per-role permission overrides."),
        ("Models", "Provider keys, routing rules, and fallbacks used when a primary model is unavailable."),
    ]

    @State private var open = false
    @State private var active = "General"

    var body: some View {
        NoraUI.Button("Workspace settings") { open = true }
            .background {
                Drawer(open: open, onClose: { open = false }, width: .capped(920, fraction: 0.9), title: "Settings") {
                    VStack(alignment: .leading, spacing: 12) {
                        NoraUI.Text(active, as: .h3)
                        NoraUI.Text(Self.sections.first { $0.0 == active }?.1 ?? "", as: .p)
                            .opacity(0.65)
                    }
                } sidebar: {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Self.sections, id: \.0) { key, _ in
                            NoraUI.Text(key, weight: active == key ? .value(.semibold) : nil)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(active == key ? Color.themed { $0.content.controlHover } : .clear)
                                )
                                .contentShape(Rectangle())
                                .onTapGesture { active = key }
                        }
                    }
                }
            }
    }
}

private struct DrawerNestedDemo: View {
    private static let timeline = [
        "09:14 · Alert fired on p99 latency",
        "09:18 · On-call acknowledged",
        "09:26 · Routing change identified",
        "09:31 · Rollback deployed",
        "09:38 · Metrics back to baseline",
    ]

    @State private var outer = false
    @State private var inner = false

    var body: some View {
        NoraUI.Button("Review incident") { outer = true }
            .background {
                Drawer(open: outer, onClose: { outer = false }, title: "INC-2481 · Elevated p99 latency") {
                    VStack(alignment: .leading, spacing: 12) {
                        NoraUI.Text(
                            "Latency on the inference gateway crossed the 1.2s threshold for 14 minutes. Rollback of the routing change restored baseline.",
                            as: .p
                        )
                        .opacity(0.65)
                        NoraUI.Button("Open timeline") { inner = true }
                    }
                    .background {
                        Drawer(open: inner, onClose: { inner = false }, width: 320, title: "Timeline") {
                            VStack(alignment: .leading, spacing: 12) {
                                ForEach(Self.timeline, id: \.self) { entry in
                                    NoraUI.Text(entry, fontSize: 13).opacity(0.7)
                                }
                            }
                        }
                    }
                }
            }
    }
}

private struct DrawerNotes: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("Notes").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            note("Drawer slides from an edge of the window rather than sitting in its middle. It shows in a window of its own over its view's window, so drawers opened inside it stack above it.")
            note("The surface adapts to how the drawer is being used rather than applying one fixed elevation. The shadow casts along the placement axis toward the content it covers, only the edges facing that content are rounded, and the weight shifts per scenario: a drawer filling the window drops both shadow and radius, mask: false deepens the cast because there is no backdrop doing the separating, and an ancestor pushed aside by a nested drawer lightens so stacked panels don't silt up.")
            note("Nested drawers push their ancestors aside by 180 points along the placement axis. Pass push: .off to opt out, or push: .on(distance:) to change the offset. The push only reaches drawers whose content holds the nested one.")
            note("sidebar switches the body to a two-column layout with independently scrolling columns; sidebarWidth sets the fixed column.")
            note("containerMaxWidth centres and constrains the header, body, and footer content, which keeps line length readable on full-width drawers.")
        }
    }

    private func note(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            SwiftUI.Text("•").foregroundStyle(.textTertiary)
            SwiftUI.Text(text)
                .foregroundStyle(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.app(size: 13))
    }
}

/// Drawer's parameters, as LobeHub UI's documentation lists them.
private struct DrawerAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "open", description: "Whether the drawer shows", type: "Bool", defaultValue: "-"),
                .init(property: "onClose", description: "Asked to close it by the close button, mask or Escape", type: "() -> Void", defaultValue: "-"),
                .init(property: "placement", description: "The edge it slides from", type: "DrawerPlacement", defaultValue: ".right"),
                .init(property: "width", description: "Width from the left or right", type: "WindowLength?", defaultValue: "378"),
                .init(property: "height", description: "Height from the top or bottom", type: "WindowLength?", defaultValue: "378"),
                .init(property: "title", description: "The header's title", type: "String?", defaultValue: "-"),
                .init(property: "noHeader", description: "Leaves the header out", type: "Bool", defaultValue: "false"),
                .init(property: "mask", description: "Dims the window behind it", type: "Bool", defaultValue: "true"),
                .init(property: "maskClosable", description: "A click on the mask closes it", type: "Bool", defaultValue: "true"),
                .init(property: "keyboard", description: "Escape closes it", type: "Bool", defaultValue: "true"),
                .init(property: "closable", description: "Shows the close button", type: "Bool", defaultValue: "true"),
                .init(property: "closeIcon", description: "The close button's icon", type: "Hugeicon?", defaultValue: ".cancel01"),
                .init(property: "push", description: "How far a nested drawer pushes it aside", type: "DrawerPush", defaultValue: ".default (180)"),
                .init(property: "containerMaxWidth", description: "Centres header, body and footer within this width", type: "CGFloat?", defaultValue: "1024"),
                .init(property: "sidebarWidth", description: "The sidebar's width", type: "CGFloat?", defaultValue: "280"),
                .init(property: "afterOpenChange", description: "Called once it has slid in or out", type: "((Bool) -> Void)?", defaultValue: "-"),
                .init(property: "content", description: "The body", type: "() -> some View", defaultValue: "-"),
                .init(property: "extra", description: "Views beside the close button", type: "() -> some View", defaultValue: "-"),
                .init(property: "footer", description: "The footer's views, at its end", type: "() -> some View", defaultValue: "-"),
                .init(property: "sidebar", description: "A column beside the body", type: "() -> some View", defaultValue: "-"),
            ])
            SwiftUI.Text("WindowLength").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            ExampleCodeText("enum WindowLength { case points(CGFloat), fraction(CGFloat), capped(CGFloat, fraction: CGFloat) }")
        }
    }
}
