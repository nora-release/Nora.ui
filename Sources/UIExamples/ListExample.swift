import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// List, laid out as LobeHub UI documents it: menus and navigation, gliding hover, content
/// lists, then its parameters.
struct ListExample: View {
    @State private var active: String? = "info"
    @State private var glideActive: String? = "info"
    @State private var variant = ListVariant.borderless
    @State private var compact = false
    @State private var glide = false
    @State private var selectable = true
    @State private var marker = ListMarker.none

    var body: some View {
        ExamplePage(
            title: "List",
            summary: "A vertical list of selectable rows with icons or avatars, descriptions, trailing extras, hover actions and dividers."
        ) {
            ExampleBlock(
                title: "Default",
                code: ListCode.default(variant: variant, compact: compact, glide: glide, selectable: selectable, marker: marker)
            ) {
                ExampleControl(name: "variant", values: ListVariant.allCases, label: \.rawValue, value: $variant)
                ExampleControl(name: "compact", value: $compact)
                ExampleControl(name: "glide", value: $glide)
                ExampleControl(name: "selectable", value: $selectable)
                ExampleControl(name: "marker", values: ListMarker.allCases, label: \.rawValue, value: $marker)
            } content: {
                List(
                    items: Self.assistantRows(icons: marker == .none || marker == .rich),
                    selectable: selectable,
                    activeKey: $active,
                    glide: glide,
                    compact: compact,
                    variant: variant,
                    marker: marker
                )
                .frame(width: 240)
                .padding(16)
            }
            ExampleBlock(title: "Basic", code: ListCode.basic) {
                Flexbox(horizontal: true, gap: 32, wrap: .wrap, padding: 16) {
                    List(items: Self.assistantRows(icons: true), selectable: true, activeKey: $active)
                        .frame(width: 220)
                    List(items: [
                        .row("Settings", key: "settings", icon: .settings01, extra: "⌘ ,"),
                        .row("Docs", key: "docs", icon: .bookOpen01),
                        .divider,
                        .row("Log out", key: "logout", icon: .logout01, danger: true),
                    ])
                    .frame(width: 220)
                    List(
                        items: [
                            .item(ListItem(
                                key: "writer", label: "Writer", description: "Long-form writing and polishing",
                                avatar: AnyView(Avatar("✍️", size: 28)), extra: "Host", actions: AnyView(RemoveAction())
                            )),
                            .item(ListItem(
                                key: "reviewer", label: "Code reviewer", description: "Edge cases and performance",
                                avatar: AnyView(Avatar("🧑‍💻", size: 28)), actions: AnyView(RemoveAction())
                            )),
                        ],
                        variant: .outlined
                    )
                    .frame(width: 280)
                }
            }
            ExampleBlock(
                title: "Gliding hover",
                note: "With glide, the rows share one hover layer that slides from row to row. It is off by default, so existing lists keep their per-row hover.",
                code: ListCode.glide
            ) {
                List(
                    items: Self.assistantRows(icons: true) + [.row("Docs", key: "docs", icon: .bookOpen01)],
                    selectable: true,
                    activeKey: $glideActive,
                    glide: true
                )
                .frame(width: 240)
                .padding(16)
            }
            ExampleBlock(
                title: "Content lists",
                note: "marker draws bullets or numbers (from start); a row's own marker text replaces them. interactive: .auto makes only rows with href or onClick buttons. extraPlacement: .label puts a row's extra or value on the label's line. connector: .solid joins the rows with a line, and direction: .horizontal lays them in a row that scrolls sideways. Items can be plain strings.",
                code: ListCode.content
            ) {
                ListContentDemos()
            }
            ExampleBlock(
                title: "Rows on their own",
                note: "A List lays all its rows out at once. A long one, such as a window's sidebar, puts ListRow in a LazyVStack instead: indent sets a row in under another, loading shows a loader, and actions stay while a menu opened from one is up.",
                code: ListCode.rows
            ) {
                ListRowDemo()
            }
            ExampleBlock(
                title: "Dense rows of your own",
                note: "ListCustomRow is a row whose content is your own, 28 pt tall, for a panel's files; its actions take their place after the content on hover, and the content is told so. ListSectionHeader folds a part of such a list away.",
                code: ListCode.custom
            ) {
                ListCustomDemo()
            }
            ListAPIs()
        }
    }

    static func assistantRows(icons: Bool) -> [ListEntry] {
        [
            .row("Assistant info", key: "info", icon: icons ? .userCircle : nil),
            .row("Role", key: "role", icon: icons ? .pencilEdit02 : nil),
            .row("Model", key: "model", icon: icons ? .settings01 : nil),
            .row("Plugins & skills", key: "plugins", icon: icons ? .dashboardSquare01 : nil),
        ]
    }
}

/// The content lists: bullets, numbers, key and value rows, a history and a sideways row.
private struct ListContentDemos: View {
    var body: some View {
        Flexbox(horizontal: true, gap: 32, wrap: .wrap, padding: 16) {
            Flexbox(gap: 16) {
                List(items: ["Free for personal use", "Unlimited assistants", "Sync across devices"], interactive: .auto, marker: .bullet)
                List(items: ["Install the app", "Sign in", "Start a chat"], interactive: .auto, marker: .number)
            }
            .frame(width: 220)
            List(
                items: [
                    .row("Price", value: "$1,599"),
                    .row("Storage", description: "Expandable later", value: "512 GB"),
                    .row("Colour", value: "Space black"),
                ],
                interactive: .auto,
                extraPlacement: .label
            )
            .frame(width: 240)
            List(
                items: [
                    .row("Draft created", description: "Today, 09:12"),
                    .row("Review requested", description: "Today, 11:40"),
                    .row("Published", description: "Today, 15:03"),
                ],
                interactive: .auto,
                connector: .solid
            )
            .frame(width: 220)
            List(items: ["Overview", "Activity", "Usage", "Billing"], direction: .horizontal)
                .frame(width: 320)
        }
    }
}

/// A project whose conversations fold away under it.
private struct ListRowDemo: View {
    @State private var active: String? = "Icons"
    @State private var isExpanded = true

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 2) {
            ListRow(ListItem(
                label: "Nora", icon: isExpanded ? .folderOpen : .folder01, actions: AnyView(actions), expanded: isExpanded,
                onClick: { _ in isExpanded.toggle() }
            ))
            if isExpanded {
                ForEach(["Icons", "Sidebar", "Release notes"], id: \.self) { title in
                    ListRow(
                        ListItem(label: title, loading: title == "Sidebar", loadingMark: AnyView(Icon(.computerTerminal01, size: 11))) { active = $0.key },
                        active: active == title,
                        indent: 12
                    )
                }
            }
        }
        .frame(width: 240)
        .padding(16)
    }

    @ViewBuilder private var actions: some View {
        DropdownMenu(items: [DropdownMenuItem(key: "archive", label: "Archive", icon: .archive)], placement: .bottomRight) {
            ActionIcon(icon: .moreHorizontal, title: "More", size: .small)
        }
        ActionIcon(icon: .pencilEdit02, title: "New chat", size: .small)
    }
}

private struct RemoveAction: View {
    var body: some View {
        ActionIcon(icon: .cancel01, title: "Remove", size: .small)
    }
}

/// List's parameters, as LobeHub UI's documentation lists them.
private struct ListAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("List", note: "Not SwiftUI's List: inside a module that imports UI, SwiftUI's is SwiftUI.List.") { APITable(rows: Self.list) }
            section("ListItem", note: "A string literal is a row with only a label; .divider is a separator.") { APITable(rows: Self.item) }
            section("ListCustomRow", note: "A dense row with content of your own; a button when it has onClick.") { APITable(rows: Self.custom) }
            section("ListSectionHeader", note: "The heading of a part that folds away.") { APITable(rows: Self.sectionHeader) }
            section("ListRow", note: "One row outside a List; it is a button when its item has onClick or href.") { APITable(rows: Self.row) }
        }
    }

    private func section(_ title: String, note: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary)
            content()
        }
    }

    static let list: [APITable.Row] = [
        .init(property: "items", description: "Rows and dividers", type: "[ListEntry]", defaultValue: "-"),
        .init(property: "selectable", description: "Clicking a row makes it active", type: "Bool", defaultValue: "false"),
        .init(property: "activeKey", description: "The active row's key, bound; nil for none", type: "Binding<String?>?", defaultValue: "-"),
        .init(property: "defaultActiveKey", description: "The first active row when activeKey is not bound", type: "String?", defaultValue: "-"),
        .init(property: "onActiveChange", description: "Told the key of the row made active", type: "((String) -> Void)?", defaultValue: "-"),
        .init(property: "onClick", description: "Called when a row is clicked; with interactive .auto it makes the rows buttons", type: "((ListClickInfo) -> Void)?", defaultValue: "-"),
        .init(property: "interactive", description: "Which rows are buttons: all (true), those with href or onClick, or every row of a selectable list (.auto), or none (false)", type: "ListInteractive", defaultValue: "true"),
        .init(property: "glide", description: "One hover layer shared by the rows, gliding between them", type: "Bool", defaultValue: "false"),
        .init(property: "compact", description: "Narrower padding at the rows' ends", type: "Bool", defaultValue: "false"),
        .init(property: "variant", description: "The list's frame", type: "borderless | filled | outlined", defaultValue: "borderless"),
        .init(property: "marker", description: "bullet and number draw markers; rich and none leave rows their avatar, icon or marker", type: "ListMarker", defaultValue: "none"),
        .init(property: "start", description: "With marker .number: the first number", type: "Int", defaultValue: "1"),
        .init(property: "maxMarkerSize", description: "Width of the rows' leading column", type: "CGFloat?", defaultValue: "-"),
        .init(property: "connector", description: "solid draws a line down the start edge of the rows", type: "none | solid", defaultValue: "none"),
        .init(property: "direction", description: "horizontal lays the rows in a row that scrolls sideways, without markers", type: "vertical | horizontal", defaultValue: "vertical"),
        .init(property: "extraPlacement", description: "Where a row's extra sits: at the end, or on the label's line", type: "end | label", defaultValue: "end"),
        .init(property: "extraRender", description: "What a row shows as its extra; nil shows nothing", type: "((ListExtraRenderInfo) -> String?)?", defaultValue: "extra ?? value"),
    ]

    static let row: [APITable.Row] = [
        .init(property: "item", description: "What the row shows and does", type: "ListItem", defaultValue: "-"),
        .init(property: "active", description: "Whether the row is the one chosen", type: "Bool", defaultValue: "false"),
        .init(property: "compact", description: "Narrower padding at the row's ends", type: "Bool", defaultValue: "false"),
        .init(property: "indent", description: "How far the content is set in", type: "CGFloat", defaultValue: "0"),
    ]

    static let custom: [APITable.Row] = [
        .init(property: "active", description: "Whether the row is the one chosen", type: "Bool", defaultValue: "false"),
        .init(property: "indent", description: "How far the content is set in", type: "CGFloat", defaultValue: "0"),
        .init(property: "height", description: "The row's height", type: "CGFloat", defaultValue: "28"),
        .init(property: "onClick", description: "What choosing the row does", type: "(() -> Void)?", defaultValue: "-"),
        .init(property: "content", description: "What the row shows, told whether its actions show", type: "(Bool) -> View", defaultValue: "-"),
        .init(property: "actions", description: "Buttons after the content, shown on hover", type: "() -> View", defaultValue: "-"),
    ]

    static let sectionHeader: [APITable.Row] = [
        .init(property: "title", description: "The part's name", type: "String", defaultValue: "-"),
        .init(property: "count", description: "How many rows it has", type: "Int?", defaultValue: "-"),
        .init(property: "expanded", description: "Whether its rows show", type: "Bool", defaultValue: "-"),
        .init(property: "onToggle", description: "Called when it is clicked", type: "() -> Void", defaultValue: "-"),
        .init(property: "extra", description: "Facts at its end", type: "() -> View", defaultValue: "-"),
        .init(property: "actions", description: "Buttons shown on hover", type: "() -> View", defaultValue: "-"),
    ]

    static let item: [APITable.Row] = [
        .init(property: "key", description: "Identity; a row without one is keyed by its index", type: "String?", defaultValue: "-"),
        .init(property: "label", description: "The row's text", type: "String", defaultValue: "-"),
        .init(property: "description", description: "One line under the label", type: "String?", defaultValue: "-"),
        .init(property: "icon", description: "A 16 pt icon in the leading column", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "avatar", description: "Shown in the leading column in place of icon", type: "AnyView?", defaultValue: "-"),
        .init(property: "marker", description: "Leading text when there is no avatar or icon; replaces the list's bullet or number", type: "String?", defaultValue: "-"),
        .init(property: "markerSize", description: "Width of this row's leading column", type: "CGFloat?", defaultValue: "-"),
        .init(property: "extra", description: "Text at the row's end", type: "String?", defaultValue: "-"),
        .init(property: "value", description: "A fact on the right of the label, shown when extra is not set", type: "String?", defaultValue: "-"),
        .init(property: "actions", description: "Buttons over the row's end, shown on hover; they never select the row", type: "AnyView?", defaultValue: "-"),
        .init(property: "showAction", description: "Shows actions without hover", type: "Bool", defaultValue: "false"),
        .init(property: "children", description: "More under the label and description", type: "AnyView?", defaultValue: "-"),
        .init(property: "danger", description: "Draws the row in the error colour", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Dims the row and ignores clicks", type: "Bool", defaultValue: "false"),
        .init(property: "loading", description: "A loader in place of the icon, or at the row's end without one", type: "Bool", defaultValue: "false"),
        .init(property: "loadingMark", description: "What the loader at the row's end turns round", type: "AnyView?", defaultValue: "-"),
        .init(property: "loadingLabel", description: "What VoiceOver says of that loader", type: "String", defaultValue: "\"Loading\""),
        .init(property: "expanded", description: "Whether the rows under this one show; what VoiceOver says of a row that folds them", type: "Bool?", defaultValue: "-"),
        .init(property: "href", description: "An address the row opens", type: "URL?", defaultValue: "-"),
        .init(property: "onClick", description: "Called when the row is clicked", type: "((ListClickInfo) -> Void)?", defaultValue: "-"),
    ]
}

private struct ListCustomDemo: View {
    @State private var isExpanded = true
    @State private var active: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            ListSectionHeader("Changes", count: 3, expanded: isExpanded) {
                isExpanded.toggle()
            } extra: {
                SwiftUI.Text(verbatim: "+48").font(.app(size: 12, weight: .medium)).foregroundStyle(.hueGreen)
            } actions: {
                ActionIcon(icon: .plusSign, title: "Stage all", size: .small)
            }
            if isExpanded {
                ForEach(["Package.swift", "README.md", "index.ts"], id: \.self) { name in
                    ListCustomRow(active: active == name, indent: 22, onClick: { active = name }) { showsActions in
                        FileTypeIcon(filename: name, size: 16)
                        SwiftUI.Text(verbatim: name).font(.app(size: 13)).foregroundStyle(.textPrimary)
                        Spacer(minLength: 4)
                        if !showsActions {
                            SwiftUI.Text(verbatim: "2 min ago").font(.app(size: 12)).foregroundStyle(.textTertiary)
                        }
                    } actions: {
                        ActionIcon(icon: .plusSign, title: "Stage", size: .small)
                    }
                }
            }
        }
        .frame(width: 360)
    }
}
