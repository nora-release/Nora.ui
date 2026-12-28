import SwiftUI
import ThemeKit
import NoraUI

/// ContextMenu, laid out as LobeHub UI documents it: a menu opened at the pointer by a right-click,
/// with the same rows as DropdownMenu, then its functions and parameters.
struct ContextMenuExample: View {
    var body: some View {
        ExamplePage(
            title: "ContextMenu",
            summary: "A menu opened at the pointer by a right-click, with the same rows as DropdownMenu."
        ) {
            ExampleBlock(title: "Imperative", code: ContextMenuCode.imperative) {
                ImperativeDemo().frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(
                title: "Trigger State",
                note: "Inside a ContextMenuTrigger, contextMenuIsOpen says whether its menu is open, as this panel's fill does.",
                code: ContextMenuCode.trigger
            ) {
                ContextMenuTrigger(items: [
                    DropdownMenuItem(key: "open", label: "Open"),
                    DropdownMenuItem(key: "duplicate", label: "Duplicate"),
                    .divider(),
                    DropdownMenuItem(key: "delete", label: "Delete", danger: true),
                ]) {
                    ContextMenuPanel(title: "Right click this panel", detail: "Trigger background is controlled by menu state.")
                }
                .frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(
                title: "Viewport Overflow",
                note: "Long menus are kept to the height of the screen and scroll inside.",
                code: ContextMenuCode.overflow
            ) {
                OverflowDemo().frame(maxWidth: .infinity, minHeight: 180)
            }
            ExampleBlock(title: "Checkbox Items", code: ContextMenuCode.checkbox) {
                CheckedDemo(kind: .checkbox).frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(title: "Switch Items", code: ContextMenuCode.switches) {
                CheckedDemo(kind: .switch).frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(title: "Description", note: "A row shows a second line under its label with desc.", code: ContextMenuCode.desc) {
                ContextMenuTrigger(items: DropdownMenuSamples.desc, iconAlign: .start) {
                    ContextMenuPanel(title: "Right click this panel", detail: "Each item has a description below the label")
                }
                .frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(
                title: "Header & Footer",
                note: "Content pinned above and below the rows, each with a line between. It is not a row: clicking it leaves the menu open, which closeContextMenu() closes.",
                code: ContextMenuCode.headerFooter
            ) {
                ContextMenuTrigger(items: [
                    DropdownMenuItem(key: "edit", label: "Edit", icon: .pencilEdit01),
                    DropdownMenuItem(key: "duplicate", label: "Duplicate", icon: .copy01),
                    DropdownMenuItem(key: "share", label: "Share", icon: .share01),
                    DropdownMenuItem(key: "open", label: "Open in new tab", icon: .linkSquare01),
                    .divider(),
                    DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
                ]) {
                    ContextMenuPanel(title: "Right click this panel", detail: "The menu has a pinned header and footer")
                } header: {
                    HStack(spacing: 8) {
                        SwiftUI.Text("📄")
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(Color.themed { $0.content.controlBackground }))
                        SwiftUI.Text("Project Roadmap.md").font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary)
                    }
                } footer: {
                    SwiftUI.Text("Last edited 2 hours ago").font(.app(size: 12)).foregroundStyle(.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(title: "Empty Submenu", code: ContextMenuCode.emptySubmenu) {
                ContextMenuTrigger(items: [
                    DropdownMenuItem(key: "open", label: "Open"),
                    .submenu(key: "emptySubmenu", label: "Empty Submenu", children: []),
                    .submenu(key: "normalSubmenu", label: "Normal Submenu", children: [
                        DropdownMenuItem(key: "item1", label: "Item 1"),
                        DropdownMenuItem(key: "item2", label: "Item 2"),
                    ]),
                    .divider(),
                    DropdownMenuItem(key: "delete", label: "Delete", danger: true),
                ]) {
                    ContextMenuPanel(title: "Right click to see empty submenu", detail: "The \"Empty Submenu\" shows an (empty) placeholder.")
                }
                .frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(
                title: "Icon Space Mode",
                note: "In global mode, the default, every row keeps an icon's room once any row has an icon. In group mode only the groups with an icon keep it.",
                code: ContextMenuCode.iconSpaceMode
            ) {
                HStack(spacing: 16) {
                    ContextMenuTrigger(items: Array(DropdownMenuSamples.iconSpace.prefix(4)), iconSpaceMode: .global) {
                        ContextMenuPanel(title: "Global Mode (Default)", detail: "Right click here")
                    }
                    ContextMenuTrigger(items: Array(DropdownMenuSamples.iconSpace.prefix(4)), iconSpaceMode: .group) {
                        ContextMenuPanel(title: "Group Mode", detail: "Right click here")
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 140)
            }
            ContextMenuAPIs()
        }
    }
}

/// The dashed panel each demo right-clicks, filled while its menu is open.
private struct ContextMenuPanel: View {
    let title: String
    let detail: String

    @Environment(\.contextMenuIsOpen) private var isOpen

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SwiftUI.Text(title).font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary)
            SwiftUI.Text(detail).font(.app(size: 13)).foregroundStyle(.textSecondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isOpen ? Color.themed { $0.content.controlBackground } : Color.themed { $0.window.toastBackground })
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.themed { $0.content.controlActive }, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        )
    }
}

private struct ImperativeDemo: View {
    @State private var lastAction = "none"

    var body: some View {
        ContextMenuTrigger(onContextMenu: { showContextMenu(items) }) {
            ContextMenuPanel(title: "Right click this panel", detail: "Last action: \(lastAction)")
        }
    }

    private var items: [DropdownMenuItem] {
        let act = { (key: String) in { @MainActor @Sendable in lastAction = key } }
        return [
            DropdownMenuItem(key: "open", label: "Open", icon: .folderOpen, action: act("open")),
            DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01, action: act("copy")),
            .divider(),
            DropdownMenuItem(key: "rename", label: "Rename", icon: .pencilEdit01, extra: "F2", action: act("rename")),
            .submenu(key: "share", label: "Share", children: [
                DropdownMenuItem(key: "share-link", label: "Copy link", icon: .link01, action: act("share-link")),
                DropdownMenuItem(key: "share-email", label: "Email", action: act("share-email")),
            ]),
            .divider(),
            .group(key: "view", label: "View", children: [
                DropdownMenuItem(key: "view-grid", label: "Grid", icon: .gridTable, action: act("view-grid")),
                DropdownMenuItem(key: "view-list", label: "List", icon: .listView, action: act("view-list")),
            ]),
            DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true, action: act("delete")),
        ]
    }
}

private struct OverflowDemo: View {
    @State private var selected = "none"

    var body: some View {
        ContextMenuTrigger(items: (1 ... 24).map { number in
            let key = "item-\(number)"
            return DropdownMenuItem(key: key, label: String(format: "Menu item %02d", number)) { selected = key }
        }) {
            ContextMenuPanel(
                title: "Right click this panel",
                detail: "The 24-item menu remains within the screen and scrolls internally.\nSelected item: \(selected)"
            )
        }
    }
}

private struct CheckedDemo: View {
    enum Kind { case checkbox, `switch` }

    let kind: Kind
    @State private var autoSave = true
    @State private var notifications = false

    var body: some View {
        ContextMenuTrigger(items: {
            [
                row(key: "autoSave", label: "Auto Save", checked: autoSave) { autoSave = $0 },
                row(key: "notifications", label: "Email Notifications", checked: notifications) { notifications = $0 },
                .divider(),
                DropdownMenuItem(key: "settings", label: "Settings..."),
            ]
        }) {
            ContextMenuPanel(
                title: "Right click this panel",
                detail: "\(kind == .checkbox ? "Checkbox" : "Switch"): autoSave=\(autoSave), notifications=\(notifications)"
            )
        }
    }

    private func row(key: String, label: String, checked: Bool, change: @escaping @MainActor @Sendable (Bool) -> Void) -> DropdownMenuItem {
        switch kind {
        case .checkbox: .checkbox(key: key, label: label, checked: checked, onCheckedChange: change)
        case .switch: .switch(key: key, label: label, checked: checked, onCheckedChange: change)
        }
    }
}

/// ContextMenu's functions and parameters, as LobeHub UI's documentation lists them.
private struct ContextMenuAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("showContextMenu", note: "showContextMenu(items, options:) opens the menu at the pointer. Its items are DropdownMenu's.") {
                APITable(rows: Self.functions)
            }
            section("ContextMenuOptions") { APITable(rows: Self.options) }
            section("ContextMenuTrigger", note: "Opens its items when right-clicked, or calls onContextMenu; contextMenuIsOpen tells what is inside whether its menu is open.") {
                APITable(rows: Self.trigger)
            }
        }
    }

    private func section(_ title: String, note: String? = nil, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            if let note {
                SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            content()
        }
    }

    static let functions: [APITable.Row] = [
        .init(property: "showContextMenu", description: "Show context menu", type: "([DropdownMenuItem], options: ContextMenuOptions) -> Void", defaultValue: "-"),
        .init(property: "closeContextMenu", description: "Close it, as a row that keeps it open does once its work is done", type: "() -> Void", defaultValue: "-"),
    ]

    static let options: [APITable.Row] = [
        .init(property: "header", description: "Pinned header slot rendered above the scrollable items area", type: "AnyView?", defaultValue: "-"),
        .init(property: "footer", description: "Pinned footer slot rendered below the scrollable items area", type: "AnyView?", defaultValue: "-"),
        .init(property: "iconAlign", description: "Icon vertical alignment when items have desc", type: "DropdownMenuIconAlign", defaultValue: ".center"),
        .init(property: "iconSpaceMode", description: "Icon space reservation: global for all items, group per group with icons", type: "DropdownMenuIconSpaceMode", defaultValue: ".global"),
    ]

    static let trigger: [APITable.Row] = [
        .init(property: "items", description: "Menu items to display, or a closure read as it opens", type: "[DropdownMenuItem] | () -> [DropdownMenuItem]", defaultValue: "-"),
        .init(property: "onContextMenu", description: "Custom context menu handler; optional when items is given", type: "() -> Void", defaultValue: "-"),
        .init(property: "iconAlign", description: "As ContextMenuOptions'", type: "DropdownMenuIconAlign", defaultValue: ".center"),
        .init(property: "iconSpaceMode", description: "As ContextMenuOptions'", type: "DropdownMenuIconSpaceMode", defaultValue: ".global"),
        .init(property: "header", description: "Content pinned above the rows", type: "@ViewBuilder () -> some View", defaultValue: "-"),
        .init(property: "footer", description: "Content pinned below the rows", type: "@ViewBuilder () -> some View", defaultValue: "-"),
        .init(property: "content", description: "The view that is right-clicked", type: "@ViewBuilder () -> Content", defaultValue: "-"),
    ]
}
