import SwiftUI
import ThemeKit
import NoraUI

/// DropdownMenu, laid out as LobeHub UI documents it: one demo for each thing a menu does, then
/// its parameters and its items'.
struct DropdownMenuExample: View {
    @State private var placement = DropdownMenuPlacement.bottomLeft
    @State private var trigger = DropdownMenuTriggerAction.click

    var body: some View {
        ExamplePage(
            title: "DropdownMenu",
            summary: "A menu of actions that opens from a button: rows with icons and shortcuts, groups, submenus, checkboxes and switches."
        ) {
            ExampleBlock(title: "Default", code: DropdownMenuCode.default(placement: placement, trigger: trigger)) {
                ExampleControl(name: "placement", values: DropdownMenuPlacement.allCases, value: $placement)
                ExampleControl(name: "trigger", values: DropdownMenuTriggerAction.allCases, value: $trigger)
            } content: {
                DropdownMenu(items: DropdownMenuSamples.items, placement: placement, trigger: trigger) {
                    ActionIcon(icon: .moreHorizontal, variant: .outlined, size: .large)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(
                title: "Keep Open on Item Click",
                note: "Rows close the menu once chosen. A row with closeOnClick off leaves it open while its action runs, at any depth, submenus included.",
                code: DropdownMenuCode.closeOnClick
            ) {
                KeepOpenDemo().frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "Submenu", code: DropdownMenuCode.submenu) {
                DropdownMenu(items: DropdownMenuSamples.submenu) {
                    NoraUI.Button("Open Menu")
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "ActionIcon Trigger With Submenu", code: DropdownMenuCode.actionIconSubmenu) {
                ActionIconSubmenuDemo().frame(maxWidth: .infinity, minHeight: 160)
            }
            ExampleBlock(title: "Group", code: DropdownMenuCode.group) {
                DropdownMenu(items: DropdownMenuSamples.group) {
                    NoraUI.Button("Group Items")
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(
                title: "Header & Footer",
                note: "Content pinned above and below the rows, each with a line between. It is not a row: clicking it leaves the menu open, which a controlled open binding closes.",
                code: DropdownMenuCode.headerFooter
            ) {
                HeaderFooterDemo().frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(
                title: "Icon Space Mode",
                note: "In global mode, the default, every row keeps an icon's room once any row has an icon. In group mode only the groups with an icon keep it.",
                code: DropdownMenuCode.iconSpaceMode
            ) {
                HStack(spacing: 16) {
                    DropdownMenu(items: DropdownMenuSamples.iconSpace, iconSpaceMode: .global) {
                        NoraUI.Button("Global Mode (Default)")
                    }
                    DropdownMenu(items: DropdownMenuSamples.iconSpace, iconSpaceMode: .group) {
                        NoraUI.Button("Group Mode")
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "Description", note: "A row shows a second line under its label with desc.", code: DropdownMenuCode.desc) {
                DropdownMenu(items: DropdownMenuSamples.desc, iconAlign: .start) {
                    ActionIcon(icon: .moreHorizontal, variant: .outlined, size: .large)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(
                title: "Tooltip", note: "A row says more in a tooltip beside the menu with tooltip, which keeps a long list short.",
                code: DropdownMenuCode.tooltip
            ) {
                DropdownMenu(items: DropdownMenuSamples.tooltips) {
                    ActionIcon(icon: .add01, variant: .outlined, size: .large)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(
                title: "Icon Align",
                note: "When rows have a second line, iconAlign center (the default) centres the icon on both lines; start lines it up with the first.",
                code: DropdownMenuCode.iconAlign
            ) {
                HStack(spacing: 32) {
                    ForEach(DropdownMenuIconAlign.allCases, id: \.self) { align in
                        VStack(spacing: 8) {
                            SwiftUI.Text(align == .center ? "center (default)" : "start")
                                .font(.app(size: 12))
                                .foregroundStyle(.textSecondary)
                            DropdownMenu(items: Array(DropdownMenuSamples.desc.prefix(3)), iconAlign: align) {
                                ActionIcon(icon: .moreHorizontal, variant: .outlined, size: .large)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "Danger", code: DropdownMenuCode.danger) {
                DropdownMenu(items: DropdownMenuSamples.danger) {
                    NoraUI.Button("Danger Items", danger: true)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "Open on Hover", code: DropdownMenuCode.hover) {
                DropdownMenu(items: DropdownMenuSamples.items, trigger: .hover) {
                    NoraUI.Button("Hover to Open")
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "Checkbox Items", code: DropdownMenuCode.checkbox) {
                CheckboxDemo().frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "Switch Items", code: DropdownMenuCode.switches) {
                SwitchDemo().frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(title: "Lazy Items", note: "Items given as a closure are read only as the menu opens.", code: DropdownMenuCode.lazy) {
                DropdownMenu(items: {
                    [
                        DropdownMenuItem(key: "new", label: "New File"),
                        DropdownMenuItem(key: "open", label: "Open..."),
                        .divider(),
                        DropdownMenuItem(key: "exit", label: "Exit"),
                    ]
                }) {
                    NoraUI.Button("Lazy Items")
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            ExampleBlock(
                title: "Custom Trigger (Non-button)",
                note: "With nativeButton off, the menu takes the clicks of a view that is not a button.",
                code: DropdownMenuCode.customTrigger
            ) {
                HStack(spacing: 12) {
                    DropdownMenu(items: DropdownMenuSamples.items) {
                        NoraUI.Button("Open (Button)")
                    }
                    DropdownMenu(items: DropdownMenuSamples.items, nativeButton: false) {
                        CustomTrigger()
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            }
            DropdownMenuAPIs()
        }
    }
}

/// The rows LobeHub UI's demos share.
enum DropdownMenuSamples {
    static let items: [DropdownMenuItem] = [
        DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01, extra: "⌘C"),
        DropdownMenuItem(key: "cut", label: "Cut", icon: .scissor01, extra: "⌘X"),
        DropdownMenuItem(key: "rename", label: "Rename"),
        .divider(),
        DropdownMenuItem(key: "move", label: "Move to...", icon: .folderOpen),
        DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
    ]

    static let submenu: [DropdownMenuItem] = [
        DropdownMenuItem(key: "preferences", label: "Preferences", icon: .settings02),
        .divider(),
        .submenu(key: "recent", label: "Recent Files", children: [
            DropdownMenuItem(key: "recent-1", label: "Report_Q4.pdf"),
            DropdownMenuItem(key: "recent-2", label: "Notes.md"),
        ]),
        .group(key: "export", label: "Export", children: [
            DropdownMenuItem(key: "export-pdf", label: "Export as PDF", icon: .file01),
            DropdownMenuItem(key: "export-md", label: "Export as Markdown"),
        ]),
    ]

    static let group: [DropdownMenuItem] = [
        .group(key: "view", label: "View", children: [
            DropdownMenuItem(key: "view-grid", label: "Grid", icon: .gridView),
            DropdownMenuItem(key: "view-list", label: "List", icon: .listView),
        ]),
        .group(key: "sort", label: "Sort by", children: [
            DropdownMenuItem(key: "sort-name", label: "Name"),
            DropdownMenuItem(key: "sort-date", label: "Date"),
        ]),
    ]

    static let danger: [DropdownMenuItem] = [
        DropdownMenuItem(key: "archive", label: "Archive", icon: .archive02),
        DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
        DropdownMenuItem(key: "purge", label: "Permanently delete", icon: .shieldAlert, danger: true),
    ]

    static let desc: [DropdownMenuItem] = [
        DropdownMenuItem(key: "import-url", label: "Import from URL", icon: .globe02, desc: "Import from a direct SKILL.md link"),
        DropdownMenuItem(key: "upload-zip", label: "Upload Zip", icon: .upload04, desc: "Upload a local .zip or .skill file"),
        DropdownMenuItem(key: "add-custom", label: "Add Custom MCP Skill", icon: .pencilEdit01, desc: "Manually configure a custom MCP server"),
        DropdownMenuItem(key: "import-github", label: "Import from GitHub", icon: .github, desc: "Import from a public GitHub repository"),
    ]

    static let tooltips: [DropdownMenuItem] = [
        DropdownMenuItem(key: "goal", label: "Goal", icon: .flag02, tooltip: "Set a goal to keep pursuing"),
        DropdownMenuItem(key: "loop", label: "Loop", icon: .refresh, tooltip: "Repeat a prompt on a schedule"),
        DropdownMenuItem(key: "plan", label: "Plan", icon: .idea01, tooltip: "Plan before making changes"),
    ]

    static let iconSpace: [DropdownMenuItem] = [
        .group(key: "create", label: "Create (mixed icons)", children: [
            DropdownMenuItem(key: "new-file", label: "New File", icon: .file01),
            DropdownMenuItem(key: "new-template", label: "From Template"),
            DropdownMenuItem(key: "new-folder", label: "New Folder", icon: .folder01),
        ]),
        .group(key: "import", label: "Import (no icons)", children: [
            DropdownMenuItem(key: "import-local", label: "From Local"),
            DropdownMenuItem(key: "import-cloud", label: "From Cloud"),
        ]),
        .group(key: "media", label: "Media (all icons)", children: [
            DropdownMenuItem(key: "media-image", label: "Images", icon: .image01),
            DropdownMenuItem(key: "media-video", label: "Videos", icon: .video01),
        ]),
        .group(key: "settings-group", label: "Settings (checkbox + icons)", children: [
            .checkbox(key: "auto-save", label: "Auto Save", checked: true),
            DropdownMenuItem(key: "preferences", label: "Preferences", icon: .settings02),
            DropdownMenuItem(key: "reset", label: "Reset"),
        ]),
        .divider(),
        .switch(key: "full-width", label: "Full Width"),
        .divider(),
        DropdownMenuItem(key: "settings", label: "Settings..."),
    ]
}

private struct KeepOpenDemo: View {
    @State private var root = 0
    @State private var submenu = 0

    var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 2) {
                SwiftUI.Text("Root keep-open clicks: \(root)")
                SwiftUI.Text("Submenu keep-open clicks: \(submenu)")
            }
            .font(.app(size: 13))
            .foregroundStyle(.textSecondary)
            DropdownMenu(items: [
                DropdownMenuItem(key: "keep-open", label: "Increment and keep open", closeOnClick: false) { root += 1 },
                .submenu(key: "submenu", label: "Submenu behavior", children: [
                    DropdownMenuItem(key: "submenu-keep-open", label: "Increment and keep submenu open", closeOnClick: false) {
                        submenu += 1
                    },
                    .divider(),
                    DropdownMenuItem(key: "submenu-close", label: "Close from submenu"),
                ]),
                .divider(),
                DropdownMenuItem(key: "close", label: "Close menu"),
            ]) {
                NoraUI.Button("Open menu")
            }
        }
    }
}

private struct ActionIconSubmenuDemo: View {
    @State private var open = false

    var body: some View {
        HStack(spacing: 16) {
            TooltipGroup(openDelay: 0) {
                DropdownMenu(
                    items: [
                        DropdownMenuItem(key: "upload", label: "Upload file", icon: .file01),
                        .divider(),
                        .submenu(key: "tools", label: "Skills", icon: .wrench01, children: [
                            DropdownMenuItem(key: "skill-excalidraw", label: "Excalidraw Diagram", closeOnClick: false),
                            DropdownMenuItem(key: "skill-flowchart", label: "Flowchart", closeOnClick: false),
                            DropdownMenuItem(key: "skill-ppt", label: "PPT Creator", closeOnClick: false),
                        ]),
                        DropdownMenuItem(key: "store", label: "Skill Store", icon: .store01),
                    ],
                    placement: .topLeft,
                    open: $open
                ) {
                    ActionIcon(icon: .add01, title: "Add files, skills, and more context", tooltipPlacement: .top)
                }
            }
            HStack(spacing: 10) {
                SwiftUI.Text("root").foregroundStyle(.textSecondary)
                SwiftUI.Text(open ? "open" : "closed")
                    .foregroundStyle(open ? Color.themed { $0.status.success } : Color.themed { $0.status.error })
            }
            .font(.app(size: 12))
        }
    }
}

private struct HeaderFooterDemo: View {
    @State private var open = false

    var body: some View {
        DropdownMenu(
            items: [
                DropdownMenuItem(key: "profile", label: "Profile", icon: .user),
                DropdownMenuItem(key: "settings", label: "Settings", icon: .settings02),
                DropdownMenuItem(key: "billing", label: "Billing", icon: .creditCard),
                .divider(),
                DropdownMenuItem(key: "upgrade", label: "Upgrade plan", icon: .sparkles),
                DropdownMenuItem(key: "help", label: "Help & Support", icon: .lifebuoy),
            ],
            open: $open
        ) {
            NoraUI.Button("Account")
        } header: {
            HStack(spacing: 12) {
                SwiftUI.Text("🧑‍🚀")
                    .font(.system(size: 18))
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.themed { $0.content.controlBackground }))
                VStack(alignment: .leading, spacing: 0) {
                    SwiftUI.Text("Astro Naut").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                    SwiftUI.Text(verbatim: "ada@example.com").font(.app(size: 12)).foregroundStyle(.textTertiary)
                }
            }
        } footer: {
            NoraUI.Button("Sign out", variant: .ghost, size: .small, icon: .logout01, block: true) { open = false }
        }
    }
}

private struct CheckboxDemo: View {
    @State private var autoSave = true
    @State private var notifications = false

    var body: some View {
        DropdownMenu(items: [
            .checkbox(key: "autoSave", label: "Auto Save", checked: autoSave) { autoSave = $0 },
            .checkbox(key: "notifications", label: "Email Notifications", checked: notifications) { notifications = $0 },
            .divider(),
            DropdownMenuItem(key: "settings", label: "Settings..."),
        ]) {
            NoraUI.Button("Checkbox Items")
        }
    }
}

private struct SwitchDemo: View {
    @State private var autoSave = true
    @State private var notifications = false
    @State private var fullWidth = false

    var body: some View {
        HStack(spacing: 16) {
            DropdownMenu(items: [
                .switch(key: "autoSave", label: "Auto Save", icon: .floppyDisk, checked: autoSave) { autoSave = $0 },
                .switch(key: "notifications", label: "Email Notifications", checked: notifications) { notifications = $0 },
                .divider(),
                DropdownMenuItem(key: "settings", label: "Settings..."),
            ]) {
                NoraUI.Button("Switch Items")
            }
            DropdownMenu(items: [
                DropdownMenuItem(key: "favorite", label: "Favorite", icon: .star),
                DropdownMenuItem(key: "smart-rename", label: "Smart rename", icon: .sparkles),
                DropdownMenuItem(key: "rename", label: "Rename", icon: .pencilEdit01),
                .divider(),
                DropdownMenuItem(key: "copy-id", label: "Copy chat ID", icon: .hashtag),
                DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01),
                .divider(),
                .switch(key: "full-width", label: "Full width", icon: .maximize01, checked: fullWidth) { fullWidth = $0 },
                .divider(),
                DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
            ]) {
                ActionIcon(icon: .moreHorizontal)
            }
        }
    }
}

/// A trigger that is not a button: a bordered label.
private struct CustomTrigger: View {
    @Environment(\.dropdownMenuIsOpen) private var isOpen
    @State private var hovered = false

    var body: some View {
        HStack(spacing: 8) {
            Icon(.moreHorizontal, size: 16)
            SwiftUI.Text("Open (Anchor)").font(.app(size: 13))
        }
        .foregroundStyle(hovered || isOpen ? Color.textPrimary : Color.textSecondary)
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(hovered || isOpen ? Color.themed { $0.content.controlBackground } : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.themed { $0.content.controlActive }, lineWidth: 1)
        )
        .onHover { hovered = $0 }
    }
}

/// DropdownMenu's parameters and its items', as LobeHub UI's documentation lists them.
private struct DropdownMenuAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("DropdownMenu") { APITable(rows: Self.menu) }
            section("DropdownMenuItem", note: "A row, and what each kind of entry takes.") { APITable(rows: Self.item) }
            section("Checkbox and Switch Items", note: ".checkbox(…) and .switch(…): a row that turns on and off.") {
                APITable(rows: Self.checked)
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

    static let menu: [APITable.Row] = [
        .init(property: "items", description: "The menu's entries, or a closure read as it opens", type: "[DropdownMenuItem] | () -> [DropdownMenuItem]", defaultValue: "-"),
        .init(property: "content", description: "The trigger the menu opens from", type: "@ViewBuilder () -> Content", defaultValue: "-"),
        .init(property: "placement", description: "Where it opens; it flips when it does not fit", type: "DropdownMenuPlacement", defaultValue: ".bottomLeft"),
        .init(property: "trigger", description: "What opens it", type: "DropdownMenuTriggerAction", defaultValue: ".click"),
        .init(property: "iconAlign", description: "How icons line up with a label that has a second line", type: "DropdownMenuIconAlign", defaultValue: ".center"),
        .init(property: "iconSpaceMode", description: "Whether rows keep an icon's room across the menu or per group", type: "DropdownMenuIconSpaceMode", defaultValue: ".global"),
        .init(property: "nativeButton", description: "Whether the trigger is a NoraUI.Button or ActionIcon; off, the menu takes its clicks", type: "Bool", defaultValue: "true"),
        .init(property: "menuSize(maxWidth:maxHeight:)", description: "Modifier: the most room each card takes; longer labels end in an ellipsis and more rows scroll", type: "CGFloat?, CGFloat?", defaultValue: "-"),
        .init(property: "open", description: "Controlled open state", type: "Binding<Bool>?", defaultValue: "-"),
        .init(property: "defaultOpen", description: "Open as soon as it appears", type: "Bool", defaultValue: "false"),
        .init(property: "onOpenChange", description: "Called when it opens or closes", type: "(Bool) -> Void", defaultValue: "-"),
        .init(property: "header", description: "Content pinned above the rows, with a line under it", type: "@ViewBuilder () -> some View", defaultValue: "-"),
        .init(property: "footer", description: "Content pinned below the rows, with a line over it", type: "@ViewBuilder () -> some View", defaultValue: "-"),
    ]

    static let item: [APITable.Row] = [
        .init(property: "key", description: "Unique key of the row", type: "String", defaultValue: "-"),
        .init(property: "label", description: "The row's text", type: "String", defaultValue: "-"),
        .init(property: "icon", description: "Icon before the label", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "desc", description: "Secondary description text displayed below the label", type: "String?", defaultValue: "-"),
        .init(property: "extra", description: "Text at the row's end, such as a shortcut", type: "String?", defaultValue: "-"),
        .init(property: "danger", description: "Red, for an action that destroys", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Shown, but not chosen", type: "Bool", defaultValue: "false"),
        .init(property: "closeOnClick", description: "Close the menu once chosen; off for a row whose action keeps it open", type: "Bool", defaultValue: "true"),
        .init(property: "action", description: "Run when the row is chosen", type: "() -> Void", defaultValue: "-"),
        .init(property: ".divider", description: "A line between rows", type: "(dashed: Bool)", defaultValue: "-"),
        .init(property: ".group", description: "Rows under a small heading", type: "(key:label:children:)", defaultValue: "-"),
        .init(property: ".submenu", description: "A row that opens a menu beside it, on hover unless told not to", type: "(key:label:icon:openOnHover:children:)", defaultValue: "-"),
    ]

    static let checked: [APITable.Row] = [
        .init(property: "checked", description: "Whether it is on as the menu opens", type: "Bool", defaultValue: "false"),
        .init(property: "onCheckedChange", description: "Checked change handler", type: "(Bool) -> Void", defaultValue: "-"),
        .init(property: "closeOnClick", description: "Close menu on toggle", type: "Bool", defaultValue: "false"),
    ]
}
