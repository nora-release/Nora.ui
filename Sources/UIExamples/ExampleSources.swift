import CoreGraphics
import Hugeicons
import NoraUI

// The code each demo shows and copies: how the control on it is written.

enum TabsCode {
    static func `default`(orientation: TabsOrientation, size: TabsSize, variant: TabsVariant) -> String {
        """
        import NoraUI

        let items: [TabsItem<String>] = [
            TabsItem(key: "home", label: "Home", icon: .home01) { SwiftUI.Text("Home panel") },
            TabsItem(key: "components", label: "Components", icon: .plug01) { SwiftUI.Text("Components panel") },
            TabsItem(key: "color", label: "Color", icon: .palette) { SwiftUI.Text("Color panel") },
            TabsItem(key: "changelog", label: "Changelog", icon: .sparkles) { SwiftUI.Text("Changelog panel") },
        ]

        Tabs(
            items: items,
            defaultActiveKey: "components",
            orientation: .\(orientation.rawValue),
            size: .\(size.rawValue),
            variant: .\(variant.rawValue)
        )
        """
    }

    static let implicit = """
    import NoraUI

    let items: [TabsItem<String>] = [
        TabsItem(key: "unavailable", label: "Unavailable", disabled: true) { SwiftUI.Text("Unavailable panel") },
        TabsItem(key: "arguments", label: "Arguments") { SwiftUI.Text("Arguments panel") },
        TabsItem(key: "response", label: "Response") { SwiftUI.Text("Response panel") },
    ]

    // No defaultActiveKey: the first tab that is not disabled is selected.
    Tabs(items: items, orientation: .vertical)
    """

    static let variants = """
    import NoraUI

    let items: [TabsItem<String>] = [
        TabsItem(key: "overview", label: "Overview"),
        TabsItem(key: "usage", label: "Usage"),
        TabsItem(key: "api", label: "API"),
    ]

    Tabs(items: items, defaultActiveKey: "overview", variant: .rounded)
    Tabs(items: items, defaultActiveKey: "overview", variant: .square)
    Tabs(items: items, defaultActiveKey: "overview", variant: .point)
    """
}

enum SelectCode {
    struct Props {
        var allowClear: Bool
        var loading: Bool
        var popupMatchSelectWidth: Bool
        var shadow: Bool
        var showSearch: Bool
        var size: SelectSize
        var variant: SelectVariant

        /// The props the controls set, as the arguments each select of the demo passes.
        var arguments: String {
            "size: .\(size.rawValue), variant: .\(variant.rawValue), allowClear: \(allowClear), "
                + "showSearch: \(showSearch), loading: \(loading), shadow: \(shadow), "
                + "popupMatchSelectWidth: \(popupMatchSelectWidth)"
        }
    }

    static func `default`(_ props: Props) -> String {
        """
        import NoraUI

        let fruits: SelectOptions<String> = [
            .group("Citrus", [SelectOption("Orange", value: "orange"), SelectOption("Lemon", value: "lemon")]),
            .group("Berry", [SelectOption("Strawberry", value: "strawberry"), SelectOption("Blueberry", value: "blueberry")]),
            .option("Disabled", value: "disabled", disabled: true),
        ]
        let longList: SelectOptions<String> = (1 ... 120).map { .option("Option \\($0)", value: "option-\\($0)") }

        Select(
            options: fruits, defaultValue: "orange", placeholder: "Behavior: default", prefix: .sparkles,
            \(props.arguments)
        )
        Select(
            options: fruits, defaultValue: "lemon", placeholder: "Behavior: item-aligned", behaviorVariant: .itemAligned,
            \(props.arguments)
        )
        Select(
            options: longList, defaultValue: "option-60", placeholder: "Long list (default / listHeight: 450)",
            \(props.arguments), listHeight: 450
        )
        Select(
            options: longList, defaultValue: "option-60", placeholder: "Long list (item-aligned)", behaviorVariant: .itemAligned,
            \(props.arguments)
        )
        Select(options: fruits, defaultValue: "blueberry", placeholder: "Readonly", readOnly: true)
        Select(options: fruits, defaultValue: "disabled", placeholder: "Disabled", disabled: true)
        Select(options: fruits, defaultValue: "strawberry", placeholder: "Searchable", allowClear: true, showSearch: true)
        Select(
            options: fruits, mode: .tags, tokenSeparators: [",", ";"], placeholder: "Type tags...",
            \(props.arguments)
        )
        """
    }

    static let clearValue = """
    import NoraUI

    @State private var value: String? = "us-west-2"

    Select(
        options: [.option("US East", value: "us-east-1"), .option("US West", value: "us-west-2")],
        value: $value,
        onChange: { print("Latest onChange value:", $0 ?? "nil") },
        placeholder: "Select a region",
        allowClear: true
    )
    """

    static let searchKeepsValue = """
    import NoraUI

    @State private var one: String? = "banana"
    @State private var several = ["apple", "cherry"]

    Select(options: fruits, value: $one, showSearch: true)
    Select(options: fruits, mode: .multiple, value: $several, showSearch: true)
    Select(options: fruits, mode: .tags, value: $several, showSearch: true)
    """

    static let closedTags = """
    import NoraUI

    @State private var tags: [String] = []

    Select(
        mode: .tags,
        value: $tags,
        tokenSeparators: [",", "，", " "],
        placeholder: "Type a tag and press Return",
        open: false
    )
    """

    static let customRender = """
    import NoraUI

    Select(
        options: [.option("Claude", value: "claude"), .option("GPT", value: "gpt"), .option("Gemini", value: "gemini")],
        defaultValue: "claude",
        labelRender: { option in AnyView(Label(option.label, icone: icone(for: option.value))) },
        optionRender: { option, _ in AnyView(Label(option.label, icone: icone(for: option.value))) }
    )
    """

    static let trailingDescription = """
    import NoraUI

    let options: SelectOptions<String> = plans.map { plan in
        .option(SelectOption(value: plan.value, title: plan.label) {
            HStack {
                SwiftUI.Text(plan.label)
                Spacer()
                SwiftUI.Text(plan.desc).foregroundStyle(.textSecondary)
            }
        })
    }

    Select(options: options, defaultValue: "small")
        .frame(width: 420)
    """

    static let indicator = """
    import NoraUI

    Select(options: fruits, defaultValue: "banana", selectedIndicatorVariant: .check)
    Select(options: fruits, defaultValue: "banana", selectedIndicatorVariant: .bold)
    """

    static let longList = """
    import NoraUI

    let options: SelectOptions<String> = (1 ... 1000).map { .option("Option \\($0)", value: "option-\\($0)") }

    Select(options: options, defaultValue: "option-500", showSearch: true)
    """
}

enum ButtonCode {
    static let variants = """
    import NoraUI

    NoraUI.Button("primary", variant: .primary)
    NoraUI.Button("secondary", variant: .secondary)
    NoraUI.Button("outline")
    NoraUI.Button("dashed", variant: .dashed)
    NoraUI.Button("ghost", variant: .ghost)
    NoraUI.Button("text", variant: .text)
    NoraUI.Button("link", variant: .link)
    NoraUI.Button("destructive", variant: .destructive)

    // danger turns any other variant red
    NoraUI.Button("outline", danger: true)
    NoraUI.Button("secondary", variant: .secondary, danger: true)

    NoraUI.Button("primary", variant: .primary, disabled: true)
    """

    static let sizes = """
    import NoraUI

    NoraUI.Button("Small", variant: .primary, size: .small)
    NoraUI.Button("Middle", variant: .primary, size: .middle)
    NoraUI.Button("Large", variant: .primary, size: .large)

    NoraUI.Button("Default", variant: .primary, shape: .default)
    NoraUI.Button("Round", variant: .primary, shape: .round)

    NoraUI.Button("Sign in", variant: .primary, block: true)
    NoraUI.Button("Continue with Google", block: true)
    """

    static let icons = """
    import Hugeicons
    import NoraUI

    NoraUI.Button("Download", variant: .primary, icon: .download04)
    NoraUI.Button("Continue", variant: .primary, icon: .arrowRight02, iconPosition: .end)

    // icon only: as wide as it is tall
    NoraUI.Button(icon: .settings02, size: .small)
    NoraUI.Button(icon: .delete02, variant: .destructive)
    NoraUI.Button(icon: .settings02, variant: .primary, shape: .circle)

    @State private var loading = false
    NoraUI.Button("Submit", variant: .primary, loading: loading) { loading = true }
    NoraUI.Button("Downloading", variant: .primary, icon: .download04, loading: true)
    NoraUI.Button(shape: .circle, loading: true)

    NoraUI.Button("Visit Nora", variant: .link, href: URL(string: "https://github.com/nora-release"))
    """

    static let textGhost = """
    import Hugeicons
    import NoraUI

    HStack {
        SwiftUI.Text("Plan usage")
        Spacer()
        NoraUI.Button("View details", variant: .text, size: .small, icon: .arrowRight01, iconPosition: .end)
    }
    NoraUI.Button("Remove", variant: .text, size: .small, danger: true)

    HStack(spacing: 4) {
        NoraUI.Button("Edit", variant: .ghost, size: .small, icon: .quillWrite01)
        NoraUI.Button("Share", variant: .ghost, size: .small, icon: .fileUpload)
        NoraUI.Button(icon: .delete02, variant: .ghost, size: .small, danger: true)
    }
    """

    static let split = """
    import Hugeicons
    import NoraUI

    let items = [
        DropdownMenuItem(key: "download", label: "Download", icon: .download04) { download() },
        DropdownMenuItem(key: "share", label: "Share link", icon: .fileUpload) { share() },
        DropdownMenuItem(key: "duplicate", label: "Duplicate", icon: .copy01) { duplicate() },
    ]

    SplitButton("Save", menu: items, variant: .primary) { save() }
    SplitButton("Save", menu: items)
    SplitButton("Delete", menu: dangerItems, variant: .destructive)
    SplitButton("Saving", menu: items, variant: .primary, loading: true)
    """
}

enum ActionIconCode {
    static let playground = """
    import Hugeicons
    import NoraUI

    ActionIcon(icon: .settings02, size: .small)
    ActionIcon(icon: .settings02, size: .middle)
    ActionIcon(icon: .settings02, size: .large)
    ActionIcon(icon: .settings02, size: 32)

    ActionIcon(icon: .settings02)
    ActionIcon(icon: .settings02, variant: .filled)
    ActionIcon(icon: .settings02, variant: .outlined)
    ActionIcon(icon: .settings02, variant: .outlined, shadow: true)

    ActionIcon(icon: .settings02, title: "Active", active: true)
    ActionIcon(icon: .delete02, title: "Danger", danger: true)
    ActionIcon(icon: .settings02, title: "Disabled", disabled: true)
    ActionIcon(icon: .settings02, title: "Glass", glass: true)
    ActionIcon(icon: .settings02, title: "Toggle loading", loading: loading) { loading = true }
    ActionIcon(icon: .redo, title: "Spin", spin: true)

    ActionIcon(icon: .settings02, size: .custom(blockSize: 48, borderRadius: 12))
    ActionIcon(icon: .settings02, size: .custom(blockSize: 40))
    """

    static let dropdown = """
    import Hugeicons
    import NoraUI

    let items: [DropdownMenuItem] = [
        DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01),
        DropdownMenuItem(key: "settings", label: "Settings", icon: .settings02),
        .divider(),
        DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
    ]

    DropdownMenu(items: items, placement: .bottomRight) {
        ActionIcon(icon: .moreHorizontal, title: "Open actions")
    }
    DropdownMenu(items: items, placement: .bottomRight) {
        ActionIcon(icon: .moreHorizontal, title: "More options", variant: .outlined)
    }
    """

    static let outdent = """
    import Hugeicons
    import NoraUI

    VStack(alignment: .leading, spacing: 8) {
        SwiftUI.Text("Make the tasks page feel like a workbench")
        SwiftUI.Text("The task list should read as a workbench: grouped, scannable, and ready to act on.")
        ActionIcon(icon: .attachment01, title: "Attach file", size: .small, outdent: .start)
    }
    """
}

enum ActionIconGroupCode {
    static func basic(disabled: Bool, horizontal: Bool, shadow: Bool, size: GroupSize, variant: ActionIconVariant) -> String {
        """
        import Hugeicons
        import NoraUI

        let items: [ActionIconGroupItem] = [
            ActionIconGroupItem(key: "copy", label: "Copy", icon: .copy01, loading: true),
            ActionIconGroupItem(key: "regenerate", label: "Regenerate", icon: .redo, disabled: true),
        ]

        let menu: [DropdownMenuItem] = [
            DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01),
            DropdownMenuItem(key: "regenerate", label: "Regenerate", icon: .redo, disabled: true),
            .divider(),
            DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
        ]

        ActionIconGroup(
            items: items,
            menu: menu,
            onActionClick: { print($0.key) },
            variant: .\(variant.rawValue),
            size: .\(size.rawValue),
            horizontal: \(horizontal),
            disabled: \(disabled),
            shadow: \(shadow)
        )
        """
    }
}

enum BlockCode {
    static func `default`(clickable: Bool, glass: Bool, shadow: Bool, variant: BlockVariant) -> String {
        """
        import NoraUI

        Block(
            variant: .\(variant.rawValue),
            clickable: \(clickable),
            glass: \(glass),
            shadow: \(shadow),
            padding: 16
        ) {
            SwiftUI.Text("Block")
        }
        """
    }
}

enum IconCode {
    static func basic(icon: Hugeicon, size: IconSizeType, spin: Bool) -> String {
        """
        import NoraUI

        Icon(.\(icon.rawValue), size: .\(size.rawValue), spin: \(spin))
        """
    }

    static func custom(side: CGFloat, strokeWidth: CGFloat) -> String {
        """
        import NoraUI

        Icon(.settings02, size: .custom(size: \(Int(side)), strokeWidth: \(strokeWidth)))
        """
    }

    static let provider = """
    import ThemeKit
    import NoraUI

    IconProvider(config: IconConfig(size: .large, color: .hueRed)) {
        Icon(.add01)
        Icon(.settings02)
    }
    """
}

enum TooltipCode {
    static func `default`(arrow: Bool, hotkey: String?, title: String, placement: TooltipPlacement) -> String {
        let hotkey = hotkey.map { ", hotkey: \"\($0)\"" } ?? ""
        return """
        import NoraUI

        Tooltip("\(title)", arrow: \(arrow), placement: .\(placement.rawValue)\(hotkey)) {
            NoraUI.Button("Tooltip", variant: .primary) {}
        }
        """
    }

    static let group = """
    import NoraUI

    TooltipGroup {
        HStack(spacing: 12) {
            Tooltip("The Tooltip component is used to provide…", closeDelay: 10_000_000) {
                NoraUI.Button("First", variant: .primary) {}
            }
            Tooltip("Wrap multiple tooltips in TooltipGroup…") {
                NoraUI.Button("Second") {}
            }
            Tooltip("With arrow", arrow: true, placement: .bottom) {
                NoraUI.Button("Arrow") {}
            }
        }
    }
    """

    static let groupShared = """
    import NoraUI

    TooltipGroup(arrow: true, placement: .bottom, openDelay: 300, closeDelay: 300) {
        HStack(spacing: 12) {
            Tooltip("Shared arrow + placement") {
                NoraUI.Button("Shared", variant: .primary) {}
            }
            Tooltip("Overrides shared props", arrow: false, placement: .right) {
                NoraUI.Button("Override") {}
            }
            Tooltip("Shared delay") {
                NoraUI.Button("Delay") {}
            }
        }
    }
    """

    static let hotkey = """
    import NoraUI

    Tooltip("Search", hotkey: "mod+k") {
        NoraUI.Button("Search") {}
    }
    """
}

enum DropdownMenuCode {
    static let items = """
    let items: [DropdownMenuItem] = [
        DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01, extra: "⌘C"),
        DropdownMenuItem(key: "cut", label: "Cut", icon: .scissor01, extra: "⌘X"),
        DropdownMenuItem(key: "rename", label: "Rename"),
        .divider(),
        DropdownMenuItem(key: "move", label: "Move to...", icon: .folderOpen),
        DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
    ]
    """

    static func `default`(placement: DropdownMenuPlacement, trigger: DropdownMenuTriggerAction) -> String {
        """
        import NoraUI

        \(items)

        DropdownMenu(items: items, placement: .\(placement.rawValue), trigger: .\(trigger.rawValue)) {
            ActionIcon(icon: .moreHorizontal, variant: .outlined, size: .large)
        }
        """
    }

    static let closeOnClick = """
    import NoraUI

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
    """

    static let submenu = """
    import NoraUI

    DropdownMenu(items: [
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
    ]) {
        NoraUI.Button("Open Menu")
    }
    """

    static let actionIconSubmenu = """
    import NoraUI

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
    """

    static let group = """
    import NoraUI

    DropdownMenu(items: [
        .group(key: "view", label: "View", children: [
            DropdownMenuItem(key: "view-grid", label: "Grid", icon: .gridView),
            DropdownMenuItem(key: "view-list", label: "List", icon: .listView),
        ]),
        .group(key: "sort", label: "Sort by", children: [
            DropdownMenuItem(key: "sort-name", label: "Name"),
            DropdownMenuItem(key: "sort-date", label: "Date"),
        ]),
    ]) {
        NoraUI.Button("Group Items")
    }
    """

    static let headerFooter = """
    import NoraUI

    DropdownMenu(items: items, open: $open) {
        NoraUI.Button("Account")
    } header: {
        HStack(spacing: 12) {
            SwiftUI.Text("🧑‍🚀")
            VStack(alignment: .leading) {
                SwiftUI.Text("Astro Naut")
                SwiftUI.Text("ada@example.com")
            }
        }
    } footer: {
        NoraUI.Button("Sign out", variant: .ghost, size: .small, icon: .logout01, block: true) { open = false }
    }
    """

    static let iconSpaceMode = """
    import NoraUI

    HStack(spacing: 16) {
        DropdownMenu(items: items, iconSpaceMode: .global) {
            NoraUI.Button("Global Mode (Default)")
        }
        DropdownMenu(items: items, iconSpaceMode: .group) {
            NoraUI.Button("Group Mode")
        }
    }
    """

    static let desc = """
    import NoraUI

    DropdownMenu(
        items: [
            DropdownMenuItem(key: "import-url", label: "Import from URL", icon: .globe02, desc: "Import from a direct SKILL.md link"),
            DropdownMenuItem(key: "upload-zip", label: "Upload Zip", icon: .upload04, desc: "Upload a local .zip or .skill file"),
            DropdownMenuItem(key: "add-custom", label: "Add Custom MCP Skill", icon: .pencilEdit01, desc: "Manually configure a custom MCP server"),
        ],
        iconAlign: .start
    ) {
        ActionIcon(icon: .moreHorizontal, variant: .outlined, size: .large)
    }
    """

    static let tooltip = """
    import NoraUI

    DropdownMenu(
        items: [
            DropdownMenuItem(key: "goal", label: "Goal", icon: .flag02, tooltip: "Set a goal to keep pursuing"),
            DropdownMenuItem(key: "loop", label: "Loop", icon: .refresh, tooltip: "Repeat a prompt on a schedule"),
            DropdownMenuItem(key: "plan", label: "Plan", icon: .idea01, tooltip: "Plan before making changes"),
        ]
    ) {
        ActionIcon(icon: .add01, variant: .outlined, size: .large)
    }
    """

    static let iconAlign = """
    import NoraUI

    DropdownMenu(items: items) {
        ActionIcon(icon: .moreHorizontal, variant: .outlined, size: .large)
    }
    DropdownMenu(items: items, iconAlign: .start) {
        ActionIcon(icon: .moreHorizontal, variant: .outlined, size: .large)
    }
    """

    static let danger = """
    import NoraUI

    DropdownMenu(items: [
        DropdownMenuItem(key: "archive", label: "Archive", icon: .archive02),
        DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
        DropdownMenuItem(key: "purge", label: "Permanently delete", icon: .shieldAlert, danger: true),
    ]) {
        NoraUI.Button("Danger Items", danger: true)
    }
    """

    static let hover = """
    import NoraUI

    DropdownMenu(items: items, trigger: .hover) {
        NoraUI.Button("Hover to Open")
    }
    """

    static let checkbox = """
    import NoraUI

    DropdownMenu(items: [
        .checkbox(key: "autoSave", label: "Auto Save", checked: autoSave) { autoSave = $0 },
        .checkbox(key: "notifications", label: "Email Notifications", checked: notifications) { notifications = $0 },
        .divider(),
        DropdownMenuItem(key: "settings", label: "Settings..."),
    ]) {
        NoraUI.Button("Checkbox Items")
    }
    """

    static let switches = """
    import NoraUI

    DropdownMenu(items: [
        .switch(key: "autoSave", label: "Auto Save", icon: .floppyDisk, checked: autoSave) { autoSave = $0 },
        .switch(key: "notifications", label: "Email Notifications", checked: notifications) { notifications = $0 },
        .divider(),
        DropdownMenuItem(key: "settings", label: "Settings..."),
    ]) {
        NoraUI.Button("Switch Items")
    }
    """

    static let lazy = """
    import NoraUI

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
    """

    static let customTrigger = """
    import NoraUI

    DropdownMenu(items: items) {
        NoraUI.Button("Open (Button)")
    }
    DropdownMenu(items: items, nativeButton: false) {
        Label("Open (Anchor)", systemImage: "ellipsis")
    }
    """
}

enum ContextMenuCode {
    static let imperative = """
    import NoraUI

    ContextMenuTrigger {
        showContextMenu([
            DropdownMenuItem(key: "open", label: "Open", icon: .folderOpen) { lastAction = "open" },
            DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01) { lastAction = "copy" },
            .divider(),
            DropdownMenuItem(key: "rename", label: "Rename", icon: .pencilEdit01, extra: "F2"),
            .submenu(key: "share", label: "Share", children: [
                DropdownMenuItem(key: "share-link", label: "Copy link", icon: .link01),
                DropdownMenuItem(key: "share-email", label: "Email"),
            ]),
            .divider(),
            .group(key: "view", label: "View", children: [
                DropdownMenuItem(key: "view-grid", label: "Grid", icon: .gridTable),
                DropdownMenuItem(key: "view-list", label: "List", icon: .listView),
            ]),
            DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
        ])
    } content: {
        Panel(title: "Right click this panel", detail: "Last action: \\(lastAction)")
    }
    """

    static let trigger = """
    import NoraUI

    struct Panel: View {
        @Environment(\\.contextMenuIsOpen) private var isOpen

        var body: some View {
            SwiftUI.Text("Right click this panel")
                .padding(16)
                .background(isOpen ? Color.themed { $0.content.controlBackground } : .clear)
        }
    }

    ContextMenuTrigger(items: [
        DropdownMenuItem(key: "open", label: "Open"),
        DropdownMenuItem(key: "duplicate", label: "Duplicate"),
        .divider(),
        DropdownMenuItem(key: "delete", label: "Delete", danger: true),
    ]) {
        Panel()
    }
    """

    static let overflow = """
    import NoraUI

    ContextMenuTrigger(items: (1 ... 24).map { number in
        DropdownMenuItem(key: "item-\\(number)", label: String(format: "Menu item %02d", number)) {
            selected = "item-\\(number)"
        }
    }) {
        Panel(title: "Right click this panel", detail: "Selected item: \\(selected)")
    }
    """

    static let checkbox = """
    import NoraUI

    ContextMenuTrigger(items: {
        [
            .checkbox(key: "autoSave", label: "Auto Save", checked: autoSave) { autoSave = $0 },
            .checkbox(key: "notifications", label: "Email Notifications", checked: notifications) {
                notifications = $0
            },
            .divider(),
            DropdownMenuItem(key: "settings", label: "Settings..."),
        ]
    }) {
        Panel(title: "Right click this panel")
    }
    """

    static let switches = """
    import NoraUI

    ContextMenuTrigger(items: {
        [
            .switch(key: "autoSave", label: "Auto Save", checked: autoSave) { autoSave = $0 },
            .switch(key: "notifications", label: "Email Notifications", checked: notifications) {
                notifications = $0
            },
            .divider(),
            DropdownMenuItem(key: "settings", label: "Settings..."),
        ]
    }) {
        Panel(title: "Right click this panel")
    }
    """

    static let desc = """
    import NoraUI

    ContextMenuTrigger(items: [
        DropdownMenuItem(key: "import-url", label: "Import from URL", icon: .globe02,
                         desc: "Import from a direct SKILL.md link"),
        DropdownMenuItem(key: "upload-zip", label: "Upload Zip", icon: .upload04,
                         desc: "Upload a local .zip or .skill file"),
    ], iconAlign: .start) {
        Panel(title: "Right click this panel")
    }
    """

    static let headerFooter = """
    import NoraUI

    ContextMenuTrigger(items: items) {
        Panel(title: "Right click this panel")
    } header: {
        HStack(spacing: 8) {
            SwiftUI.Text("📄")
            SwiftUI.Text("Project Roadmap.md").font(.app(size: 13, weight: .semibold))
        }
    } footer: {
        SwiftUI.Text("Last edited 2 hours ago").foregroundStyle(.textSecondary)
    }

    // Or from code:
    showContextMenu(items, options: ContextMenuOptions(header: AnyView(header), footer: AnyView(footer)))
    """

    static let emptySubmenu = """
    import NoraUI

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
        Panel(title: "Right click to see empty submenu")
    }
    """

    static let iconSpaceMode = """
    import NoraUI

    ContextMenuTrigger(items: items, iconSpaceMode: .global) {
        Panel(title: "Global Mode (Default)", detail: "Right click here")
    }
    ContextMenuTrigger(items: items, iconSpaceMode: .group) {
        Panel(title: "Group Mode", detail: "Right click here")
    }
    """
}

enum FlexCode {
    static func basic(direction: FlexDirection, align: FlexAlign, justify: FlexJustify, gap: CGFloat, wrap: FlexWrap) -> String {
        var arguments: [String] = []
        if direction != .vertical { arguments.append("direction: .\(swiftName(direction.rawValue))") }
        if align != .stretch { arguments.append("align: .\(align.rawValue)") }
        if justify != .start { arguments.append("justify: .\(swiftName(justify.rawValue))") }
        if gap != 0 { arguments.append("gap: \(Int(gap))") }
        if wrap != .noWrap { arguments.append("wrap: .\(wrap == .wrap ? "wrap" : "wrapReverse")") }
        let call = arguments.isEmpty ? "Flexbox" : "Flexbox(\(arguments.joined(separator: ", ")))"
        return """
        import NoraUI

        \(call) {
            Item("Item 1")
            Item("Item 2")
            Item("Item 3")
        }
        """
    }

    /// `space-between` as Swift spells it, `spaceBetween`.
    private static func swiftName(_ raw: String) -> String {
        let parts = raw.split(separator: "-")
        return parts.enumerated().map { $0.offset == 0 ? String($0.element) : $0.element.capitalized }.joined()
    }

    static let direction = """
    import NoraUI

    Flexbox(horizontal: true, gap: 8) {
        Item("Item 1")
        Item("Item 2")
        Item("Item 3")
    }
    Flexbox(gap: 8) {
        Item("Item 1")
        Item("Item 2")
        Item("Item 3")
    }
    Flexbox(direction: .horizontalReverse, gap: 8) {
        Item("Item 1")
        Item("Item 2")
        Item("Item 3")
    }
    """

    static let alignment = """
    import NoraUI

    Flexbox(horizontal: true, justify: .start, gap: 8) {
        Item("Item 1").frame(width: 100)
        Item("Item 2").frame(width: 100)
    }
    Flexbox(horizontal: true, justify: .center, gap: 8) { … }
    Flexbox(horizontal: true, justify: .spaceBetween, gap: 8) { … }
    Flexbox(horizontal: true, align: .center, gap: 8, height: 104) {
        Item("Short")
        Item("Tall").padding(.vertical, 20)
        Item("Short")
    }
    """

    static let gap = """
    import NoraUI

    Flexbox(gap: 8) { … }
    Flexbox(gap: 16) { … }
    Flexbox(gap: 24) {
        Item("Item 1")
        Item("Item 2")
        Item("Item 3")
    }
    """

    static let wrap = """
    import NoraUI

    Flexbox(horizontal: true, gap: 8, width: 400, padding: 8) {
        ForEach(1 ... 4, id: \\.self) { Item("Item \\($0)").frame(minWidth: 120) }
    }
    Flexbox(horizontal: true, gap: 8, wrap: .wrap, width: 400, padding: 8) {
        ForEach(1 ... 4, id: \\.self) { Item("Item \\($0)").frame(minWidth: 120) }
    }
    """

    static let center = """
    import NoraUI

    Center(height: 200) {
        Item("Centered Content")
    }
    Center(gap: 16, height: 200) {
        Item("Item 1")
        Item("Item 2")
    }
    """
}

enum TextCode {
    static func `default`(
        type: TextType?, element: TextElement, strong: Bool, italic: Bool, underline: Bool,
        delete: Bool, mark: Bool, code: Bool, shiny: Bool
    ) -> String {
        var arguments = ["\"The quick brown fox jumps over the lazy dog\""]
        if element != .div { arguments.append("as: .\(element.rawValue)") }
        if let type { arguments.append("type: .\(type.rawValue)") }
        for (name, on) in [("strong", strong), ("italic", italic), ("underline", underline), ("delete", delete), ("mark", mark), ("code", code), ("shiny", shiny)] where on {
            arguments.append("\(name): true")
        }
        return """
        import NoraUI

        NoraUI.Text(\(arguments.joined(separator: ", ")))
        """
    }

    static let basic = """
    import NoraUI

    NoraUI.Text("Default text")
    NoraUI.Text("Secondary text", type: .secondary)
    NoraUI.Text("Danger text", type: .danger)
    NoraUI.Text("Disabled text", disabled: true)

    NoraUI.Text("Heading 1", as: .h1)
    NoraUI.Text("Paragraph", as: .p)

    NoraUI.Text("Bold text", strong: true)
    NoraUI.Text("Marked text", mark: true)
    NoraUI.Text("Code text", code: true)
    NoraUI.Text("Thinking in progress", shiny: true)
    NoraUI.Text("Thinking slowly", shiny: true, shinyDuration: 3)
    NoraUI.Text("Combined formatting", underline: true, delete: true, mark: true)

    NoraUI.Text(longText, ellipsis: true)
        .frame(width: 240, alignment: .leading)
    NoraUI.Text(longText, ellipsis: TextEllipsis(rows: 2, tooltip: "The whole text"))
        .frame(width: 280, alignment: .leading)
    """

    static let shiny = """
    import NoraUI

    NoraUI.Text("Plain shiny text", shiny: true)
    NoraUI.Text("Resting at the secondary text color", shiny: true, shinyRestColor: .textSecondary)
    NoraUI.Text(shiny: true) {
        HStack(spacing: 6) {
            SwiftUI.Text("Bash:")
            Chip()
            Icon(.tick02, size: 14, color: .green)
        }
    }
    """
}

enum DividerCode {
    static func `default`(orientation: DividerOrientation, dashed: Bool, label: Bool) -> String {
        let dash = dashed ? "dashed: true" : ""
        let line: String = if orientation == .vertical {
            """
            HStack(spacing: 12) {
                NoraUI.Text("Copy")
                NoraUI.Divider(orientation: .vertical\(dashed ? ", dashed: true" : ""))
                NoraUI.Text("Edit")
            }
            """
        } else if label {
            "NoraUI.Divider(\(dash)) { SwiftUI.Text(\"OR\") }"
        } else {
            "NoraUI.Divider(\(dash))"
        }
        return """
        import NoraUI

        \(line)
        """
    }

    static let basic = """
    import NoraUI

    Flexbox {
        NoraUI.Text("Model provider").padding(.vertical, 10)
        NoraUI.Divider()
        NoraUI.Text("Default model").padding(.vertical, 10)
        NoraUI.Divider(dashed: true)
        NoraUI.Text("Context window").padding(.vertical, 10)
    }
    Flexbox(horizontal: true, align: .center, gap: 12) {
        NoraUI.Text("Copy")
        NoraUI.Divider(orientation: .vertical)
        NoraUI.Text("Edit")
        NoraUI.Divider(orientation: .vertical)
        NoraUI.Text("Delete")
    }
    NoraUI.Divider { SwiftUI.Text("OR") }
    """
}

enum CitationCode {
    static func `default`(index: Int, label: Bool, snippet: Bool, url: String?) -> String {
        var arguments: [String] = []
        if index != 1 { arguments.append("index: \(index)") }
        if label { arguments.append("label: \"ember-energy.org\"") }
        arguments.append("title: \"Global Electricity Review 2026\"")
        if snippet { arguments.append("snippet: \"Solar generation grew by a record amount…\"") }
        if let url { arguments.append("url: \"\(url)\"") }
        return """
        import NoraUI

        HStack(alignment: .firstTextBaseline, spacing: 0) {
            SwiftUI.Text("Solar now supplies about 7% of global electricity.")
            Citation(
                \(arguments.joined(separator: ",\n        "))
            )
        }
        """
    }

    static let usage = """
    import NoraUI

    HStack(alignment: .firstTextBaseline, spacing: 0) {
        SwiftUI.Text("Solar now supplies about 7% of global electricity.")
        Citation(
            index: 1,
            title: "Global Electricity Review 2026",
            snippet: "Solar generation grew by a record amount, reaching 7% of the world's electricity.",
            url: "https://ember-energy.org/latest-insights/global-electricity-review-2026/"
        )
        Citation(label: "iea.org", title: "Renewables 2026", url: "https://www.iea.org/reports/renewables-2026")
    }
    """
}

enum FollowUpCode {
    static func usage(title: Bool, count: Int) -> String {
        let all = [
            "\"Compare with last quarter\"",
            "\"Break down by region\"",
            "\"Export as CSV\"",
            "FollowUpItem(label: \"Explain\", message: \"Explain how these numbers were worked out, step by step.\")",
        ]
        let items = all.prefix(count).map { "        \($0)," }.joined(separator: "\n")
        let titleArgument = title ? ",\n    title: \"Try next\"" : ""
        return """
        import NoraUI

        FollowUp(
            items: [
        \(items)
            ]\(titleArgument)
        ) { message, item, index in
            send(message)
        }
        """
    }
}

enum GlideHighlightCode {
    static func basic(disabled: Bool) -> String {
        """
        import NoraUI

        GlideHighlight\(disabled ? "(disabled: true)" : "") {
            VStack(spacing: 2) {
                ForEach(rows, id: \\.label) { row in
                    SwiftUI.Button {} label: {
                        HStack(spacing: 10) {
                            Icon(row.icon, size: 16)
                            SwiftUI.Text(row.label)
                        }
                        .padding(.vertical, 7)
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .glideRow()
                }
            }
        }
        .frame(width: 208)
        """
    }

    static let horizontal = """
    import NoraUI

    GlideHighlight(radius: 999) {
        HStack(spacing: 2) {
            ForEach(["Overview", "Activity", "Usage", "Billing", "Members"], id: \\.self) { label in
                SwiftUI.Button {} label: {
                    SwiftUI.Text(label)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 12)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .glideRow()
            }
        }
    }
    """
}

enum BreadcrumbCode {
    static func `default`(separator: String?, fontSize: CGFloat) -> String {
        var extra = ""
        if let separator { extra += ",\n    separator: \"\(separator)\"" }
        if fontSize != 14 { extra += ",\n    fontSize: \(Int(fontSize))" }
        return """
        import NoraUI

        Breadcrumb(
            items: [
                BreadcrumbItem(title: "Home") { open(.home) },
                BreadcrumbItem(title: "Evals") { open(.evals) },
                BreadcrumbItem(title: "Agent Bench v3") { open(.bench) },
                BreadcrumbItem(title: "Case #1042"),
            ]\(extra)
        )
        """
    }

    static let basic = """
    import NoraUI

    Flexbox(gap: 16) {
        Breadcrumb(items: [
            BreadcrumbItem(title: "Writing assistant", href: URL(string: "https://github.com/nora-release")),
            BreadcrumbItem(title: "Usage & cost"),
        ])
        Breadcrumb(
            items: [
                BreadcrumbItem(title: "Home") {},
                BreadcrumbItem(title: "Evals") {},
                BreadcrumbItem(title: "Agent Bench v3") {},
                BreadcrumbItem(title: "Case #1042"),
            ],
            fontSize: 12
        )
        Breadcrumb(items: [BreadcrumbItem(title: "Docs"), BreadcrumbItem(title: "Guides")], separator: "/")
    }
    """
}

enum StepsCode {
    static func `default`(orientation: StepsOrientation, variant: StepsVariant, hasCurrent: Bool, error: Bool) -> String {
        var arguments = [
            """
            items: [
                    StepItem(title: "Select type"),
                    StepItem(title: "Fill form"\(error ? ", status: .error" : "")),
                    StepItem(title: "Done"),
                ]
            """,
        ]
        if hasCurrent { arguments.append("current: current") }
        if orientation != .horizontal { arguments.append("orientation: .\(orientation.rawValue)") }
        if variant != .default { arguments.append("variant: .\(variant.rawValue)") }
        return """
        import NoraUI

        Steps(
            \(arguments.joined(separator: ",\n    "))
        )
        """
    }

    static let basic = """
    import NoraUI

    Flexbox(gap: 32) {
        Flexbox(gap: 12) {
            Steps(
                items: [StepItem(title: "Select type"), StepItem(title: "Fill form"), StepItem(title: "Done")],
                current: current
            )
            HStack(spacing: 8) {
                NoraUI.Button("Back", disabled: current == 0) { current -= 1 }
                NoraUI.Button("Next", variant: .primary, disabled: current == 2) { current += 1 }
            }
        }
        Steps(
            items: [
                StepItem(title: "Create an assistant", description: "Describe the assistant you want in one sentence.", icon: .pencilRuler),
                StepItem(title: "Improve the product", description: "Anonymous usage data shows which features matter most.", icon: .chartLineData01),
                StepItem(title: "Stay in control", description: "Turn data collection off at any time in settings.", icon: .shield01),
            ],
            orientation: .vertical
        )
        Steps(
            items: [
                StepItem(title: "Install Node.js 18 or later"),
                StepItem(title: "Run npx @modelcontextprotocol/server"),
                StepItem(title: "Enter the port in plugin settings"),
            ],
            orientation: .vertical,
            variant: .dot
        )
    }
    """

    static let time = """
    import NoraUI

    Steps(
        items: [
            StepItem(title: "Order placed", description: "We have your order.", time: "09:12"),
            StepItem(title: "Shipped", description: "On its way from the warehouse.", time: "13:40"),
            StepItem(title: "Delivered", time: "Tomorrow"),
        ],
        current: 1,
        orientation: .vertical
    )
    """
}

enum PaginationCode {
    static func `default`(
        total: Int, size: PaginationSize, showLessItems: Bool, showSizeChanger: Bool,
        jumper: PaginationJumperChoice, simple: Bool, disabled: Bool
    ) -> String {
        var arguments = ["total: \(total)", "current: $current"]
        if showSizeChanger { arguments.append("showSizeChanger: true") }
        if jumper != .off { arguments.append("showQuickJumper: \(jumper.label)") }
        if simple { arguments.append("simple: true") }
        if showLessItems { arguments.append("showLessItems: true") }
        if size != .middle { arguments.append("size: .\(size.rawValue)") }
        if disabled { arguments.append("disabled: true") }
        return """
        import NoraUI

        Pagination(
            \(arguments.joined(separator: ",\n    "))
        )
        """
    }

    static let basic = """
    import NoraUI

    Flexbox(align: .start, gap: 16) {
        Pagination(
            total: 230,
            current: $current,
            pageSize: $pageSize,
            showSizeChanger: true,
            showTotal: { total, range in "\\(range.0)-\\(range.1) of \\(total)" }
        )
        Pagination(total: 80, defaultCurrent: 1, defaultPageSize: 10, size: .small)
        Pagination(total: 100, defaultPageSize: 10, disabled: true)
    }
    """

    static let simple = """
    import NoraUI

    Pagination(total: 50, defaultCurrent: 2, simple: true)
    Pagination(total: 50, defaultCurrent: 2, simple: .readOnly)
    """

    static let jumper = """
    import NoraUI

    Pagination(total: 500, showQuickJumper: true)
    Pagination(total: 500, showQuickJumper: .goButton(), showLessItems: true)
    """

    static let align = """
    import NoraUI

    Pagination(total: 50, align: .start)
    Pagination(total: 50, align: .center)
    Pagination(total: 50, align: .end)
    """
}

enum ListCode {
    static func `default`(variant: ListVariant, compact: Bool, glide: Bool, selectable: Bool, marker: ListMarker) -> String {
        var arguments = [
            """
            items: [
                    .row("Assistant info", key: "info", icon: .userCircle),
                    .row("Role", key: "role", icon: .pencilEdit02),
                    .row("Model", key: "model", icon: .settings01),
                    .row("Plugins & skills", key: "plugins", icon: .dashboardSquare01),
                ]
            """,
        ]
        if selectable { arguments += ["selectable: true", "activeKey: $active"] }
        if glide { arguments.append("glide: true") }
        if compact { arguments.append("compact: true") }
        if variant != .borderless { arguments.append("variant: .\(variant.rawValue)") }
        if marker != .none { arguments.append("marker: .\(marker.rawValue)") }
        return """
        import NoraUI

        List(
            \(arguments.joined(separator: ",\n    "))
        )
        """
    }

    static let custom = """
    import NoraUI

    ListSectionHeader("Changes", count: files.count, expanded: isExpanded) {
        isExpanded.toggle()
    } actions: {
        ActionIcon(icon: .plusSign, title: "Stage all", size: .small)
    }
    ForEach(files) { file in
        ListCustomRow(indent: 22, onClick: { open(file) }) { showsActions in
            FileTypeIcon(filename: file.name, size: 16)
            Text(file.name)
            Spacer()
            if !showsActions { Text(file.date) }
        } actions: {
            ActionIcon(icon: .plusSign, title: "Stage", size: .small)
        }
    }
    """

    static let rows = """
    import NoraUI

    LazyVStack(alignment: .leading, spacing: 2) {
        ListRow(ListItem(
            label: "Nora", icon: .folderOpen, actions: AnyView(actions), expanded: isExpanded,
            onClick: { _ in isExpanded.toggle() }
        ))
        ForEach(titles, id: \\.self) { title in
            ListRow(
                ListItem(label: title, loading: title == "Sidebar") { active = $0.key },
                active: active == title,
                indent: 12
            )
        }
    }
    """

    static let basic = """
    import NoraUI

    List(
        items: [
            .row("Assistant info", key: "info", icon: .userCircle),
            .row("Role", key: "role", icon: .pencilEdit02),
            .row("Model", key: "model", icon: .settings01),
            .row("Plugins & skills", key: "plugins", icon: .dashboardSquare01),
        ],
        selectable: true,
        activeKey: $active
    )

    List(items: [
        .row("Settings", key: "settings", icon: .settings01, extra: "⌘ ,"),
        .row("Docs", key: "docs", icon: .bookOpen01),
        .divider,
        .row("Log out", key: "logout", icon: .logout01, danger: true),
    ])

    List(
        items: [
            .item(ListItem(
                key: "writer", label: "Writer", description: "Long-form writing and polishing",
                avatar: AnyView(avatar("✍️")), extra: "Host",
                actions: AnyView(ActionIcon(icon: .cancel01, title: "Remove", size: .small))
            )),
            .item(ListItem(
                key: "reviewer", label: "Code reviewer", description: "Edge cases and performance",
                avatar: AnyView(avatar("🧑‍💻")),
                actions: AnyView(ActionIcon(icon: .cancel01, title: "Remove", size: .small))
            )),
        ],
        variant: .outlined
    )
    """

    static let glide = """
    import NoraUI

    List(
        items: [
            .row("Assistant info", key: "info", icon: .userCircle),
            .row("Role", key: "role", icon: .pencilEdit02),
            .row("Model", key: "model", icon: .settings01),
            .row("Plugins & skills", key: "plugins", icon: .dashboardSquare01),
            .row("Docs", key: "docs", icon: .bookOpen01),
        ],
        selectable: true,
        activeKey: $active,
        glide: true
    )
    """

    static let content = """
    import NoraUI

    List(items: ["Free for personal use", "Unlimited assistants", "Sync across devices"], interactive: .auto, marker: .bullet)
    List(items: ["Install the app", "Sign in", "Start a chat"], interactive: .auto, marker: .number)

    List(
        items: [
            .row("Price", value: "$1,599"),
            .row("Storage", description: "Expandable later", value: "512 GB"),
            .row("Colour", value: "Space black"),
        ],
        interactive: .auto,
        extraPlacement: .label
    )

    List(
        items: [
            .row("Draft created", description: "Today, 09:12"),
            .row("Review requested", description: "Today, 11:40"),
            .row("Published", description: "Today, 15:03"),
        ],
        interactive: .auto,
        connector: .solid
    )

    List(items: ["Overview", "Activity", "Usage", "Billing"], direction: .horizontal)
    """
}

enum InputCode {
    static func `default`(variant: InputVariant, size: InputSize, shadow: Bool, allowClear: Bool, disabled: Bool) -> String {
        var arguments = ["defaultValue: \"Nora\"", "placeholder: \"Type something…\"", "variant: .\(variant.rawValue)"]
        if size != .middle { arguments.append("size: .\(size.rawValue)") }
        if shadow { arguments.append("shadow: true") }
        if allowClear { arguments.append("allowClear: true") }
        if disabled { arguments.append("disabled: true") }
        return """
        import NoraUI

        Input(
            \(arguments.joined(separator: ",\n    "))
        )
        """
    }

    static let basic = """
    import NoraUI

    Input(placeholder: "Outlined (default in light mode)", variant: .outlined)
    Input(placeholder: "Filled", variant: .filled)
    Input(placeholder: "Borderless", variant: .borderless)
    Input(placeholder: "With shadow", shadow: true)
    Input(placeholder: "Search something…", prefix: .icon(.search01), suffix: "⌘K")
    Input(placeholder: "Disabled", disabled: true)
    Flexbox(horizontal: true, gap: 16) {
        Input(placeholder: "Small", size: .small)
            .flex(1)
        Input(placeholder: "Middle", size: .middle)
            .flex(1)
        Input(placeholder: "Large", size: .large)
            .flex(1)
    }
    """

    static let family = """
    import NoraUI

    InputPassword(defaultValue: "secret-password", placeholder: "Password")
    InputPassword(placeholder: "No toggle", visibilityToggle: false)
    Flexbox(horizontal: true, gap: 16) {
        InputNumber(defaultValue: 42, min: 0, max: 100, placeholder: "Number")
            .flex(1)
        InputNumber(defaultValue: 0.5, step: 0.1, controls: false)
            .flex(1)
    }
    InputNumber(defaultValue: 10, step: 5, changeOnWheel: true, size: .small)
    InputOTP(value: $otp, length: 6)
    InputOTP(length: 4, mask: true, size: .small)
    """

    static let behaviour = """
    import NoraUI

    Input(placeholder: "Press Return to send", label: "Message", allowClear: true) { _ in } onPressEnter: {
        send()
    }
    InputNumber(defaultValue: 1299.5, precision: 2, prefix: "$", suffix: "USD")
    TextArea(placeholder: "TextArea with autoSize", autoSize: .rows(min: 2, max: 6))
    TextArea(
        defaultValue: "Hello 👋",
        placeholder: "Resizable TextArea",
        resize: true,
        allowClear: true,
        showCount: true,
        maxLength: 120
    )
    """
}

enum TocCode {
    static let basic = """
    import NoraUI

    @State private var scroll = TocScroll()

    HStack(alignment: .top, spacing: 24) {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(sections, id: \\.id) { section in
                    article(section).tocTarget(section.id, in: scroll)
                }
            }
        }
        .tocContainer(scroll)
        .frame(maxWidth: 600)
        Toc(
            items: sections.map { TocItem(href: "#\\($0.id)", level: $0.level, title: $0.title) },
            scroll: scroll,
            offset: 8
        )
        .frame(width: 200)
    }
    .frame(height: 420)
    """

    static let anchors = """
    import NoraUI

    Toc(
        items: [
            AnchorItem(key: "intro", href: "#introduction", title: "Introduction"),
            AnchorItem(key: "start", href: "#getting-started", title: "Getting Started", children: [
                AnchorItem(key: "install", href: "#installation", title: "Installation"),
                AnchorItem(key: "config", href: "#configuration", title: "Configuration"),
            ]),
        ],
        scroll: scroll,
        offset: 8
    )
    """
}

enum GridCode {
    static func `default`(gap: CGFloat, maxItemWidth: CGFloat, rows: Int) -> String {
        """
        import NoraUI

        Grid(gap: \(Int(gap)), maxItemWidth: \(Int(maxItemWidth)), rows: \(rows)) {
            ForEach(0 ..< 6, id: \\.self) { _ in
                Rectangle()
                    .fill(Color.themed { $0.content.controlHover })
                    .frame(height: 100)
            }
        }
        """
    }
}

enum TagCode {
    static let presets = """
    import NoraUI

    Flexbox(gap: 16, padding: 16) {
        Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
            ForEach([TagColor.success, .warning, .error, .info], id: \\.self) { color in
                Tag(color.name, color: color)
            }
        }
        Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
            ForEach(TagColor.presets, id: \\.self) { color in
                Tag(color.name, color: color)
            }
        }
    }
    """

    static let custom = """
    import NoraUI

    Flexbox(horizontal: true, gap: 8, wrap: .wrap, padding: 16) {
        Tag("outlined", variant: .outlined, icon: .checkmarkBadge01)
        Tag("custom outlined", color: .custom(.hueBlue), variant: .outlined, icon: .checkmarkBadge01)
        Tag("custom filled", color: .custom(.hueBlue), variant: .filled, icon: .checkmarkBadge01)
        Tag("custom solid", color: .custom(.hueBlue), variant: .solid, icon: .checkmarkBadge01)
        Tag("custom borderless", color: .custom(.hueBlue), variant: .borderless, icon: .checkmarkBadge01)
    }
    """

    static let variants = """
    import NoraUI

    Flexbox(gap: 8, padding: 16) {
        ForEach(TagVariant.allCases, id: \\.self) { variant in
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                ForEach([TagColor.gold, .purple, .success, .error], id: \\.self) { color in
                    Tag("\\(color.name) \\(variant.rawValue)", color: color, variant: variant)
                }
            }
        }
    }
    """

    static let sizes = """
    import NoraUI

    Flexbox(gap: 8, padding: 16) {
        ForEach(TagSize.allCases, id: \\.self) { size in
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                Tag("\\(size.rawValue) normal", color: .blue, size: size)
                Tag("\\(size.rawValue) round", color: .volcano, size: size, shape: .round)
                Tag("\\(size.rawValue) round solid", color: .custom(.hueBlue), variant: .solid, size: size, shape: .round)
            }
        }
    }
    """

    static let closable = """
    import NoraUI

    Flexbox(horizontal: true, gap: 8, wrap: .wrap, padding: 16) {
        Tag("closable", color: .blue, closable: true)
        Tag("custom close icon", color: .green, closable: true, closeIcon: .multiplicationSign)
        Tag("custom closable", color: .custom(.hueMagenta), closable: true)
    }
    """
}

enum ProgressiveBlurCode {
    static func `default`(gradientOpacity: Double, height: CGFloat, layers: Int, maxBlur: CGFloat, mode: ProgressiveBlurMode) -> String {
        """
        import NoraUI

        ScrollView {
            Report()
                .progressiveBlur(height: \(Int(height)), layers: \(layers), maxBlur: \(Int(maxBlur)), mode: .\(mode.rawValue), gradientOpacity: \(gradientOpacity))
        }
        .frame(height: 320)
        """
    }

    static let wrapper = """
    import NoraUI

    ProgressiveBlur(height: 80) {
        Report()
    }
    .frame(height: 320)
    """

    static let position = """
    import NoraUI

    Flexbox(gap: 16, padding: 16) {
        ScrollView {
            Report()
                .progressiveBlur(position: .top)
                .progressiveBlur(position: .bottom)
        }
        .frame(height: 240)
        ScrollView(.horizontal) {
            Strip()
                .progressiveBlur(position: .left, height: 48)
                .progressiveBlur(position: .right, height: 48)
        }
    }
    """

    static let mode = """
    import NoraUI

    Flexbox(horizontal: true, gap: 16, padding: 16) {
        ForEach(ProgressiveBlurMode.allCases, id: \\.self) { mode in
            Flexbox(gap: 8) {
                Text("mode=\\"\\(mode.rawValue)\\"")
                ScrollView {
                    Report().progressiveBlur(height: 96, mode: mode)
                }
                .frame(height: 240)
            }
            .flex(1)
        }
    }
    """
}

enum ScrollAreaCode {
    static let `default` = """
    import NoraUI

    ScrollArea(scrollFade: true) {
        Flexbox(gap: 16, padding: 16) {
            ForEach(paragraphs, id: \\.self) { Text($0) }
        }
    }
    .frame(height: 192)
    """

    static let background = """
    import NoraUI

    ScrollArea(scrollFade: true) {
        Flexbox(gap: 16, padding: 16) {
            ForEach(blocks, id: \\.title) { block in
                Flexbox(gap: 6, padding: 16) {
                    Text(block.title)
                    Text(block.text)
                }
                .background(RoundedRectangle(cornerRadius: 12).fill(block.tint.opacity(0.16)))
            }
        }
    }
    .frame(height: 280)
    .background(gradient)
    """

    static let horizontal = """
    import NoraUI

    ScrollArea(.horizontal, scrollFade: .horizontal) {
        Flexbox(horizontal: true, align: .center, gap: 8, paddingInline: 12, paddingBlock: 8) {
            ForEach(tags, id: \\.self) { Tag($0, size: .large, shape: .round) }
        }
    }
    .frame(height: 48)
    """

    static let both = """
    import NoraUI

    ScrollArea([.horizontal, .vertical], corner: true) {
        Cells(columns: 10, side: 100)
    }
    .frame(height: 320)
    """

    static let fadeBoth = """
    import NoraUI

    ScrollArea([.horizontal, .vertical], scrollFade: .both) {
        Cells(columns: 8, side: 96)
    }
    .frame(height: 240)
    """
}

enum ScrollShadowCode {
    static func `default`(
        hideScrollBar: Bool, isEnabled: Bool, offset: CGFloat,
        orientation: ScrollShadowOrientation, size: CGFloat, visibility: ScrollShadowVisibility
    ) -> String {
        """
        import NoraUI

        ScrollShadow(
            orientation: .\(orientation.rawValue),
            hideScrollBar: \(hideScrollBar),
            size: \(Int(size)),
            offset: \(Int(offset)),
            visibility: .\(visibility.rawValue),
            isEnabled: \(isEnabled),
            padding: 16,
            onVisibilityChange: { print($0) }
        ) {
            ForEach(1 ... 20, id: \\.self) { index in
                Text("Scroll content example \\(index)")
                    .padding(.vertical, 8)
            }
        }
        .frame(height: 300)
        """
    }
}

enum FileTypeIconCode {
    static func basic(filename: String, type: FileTypeIconType, open: Bool, size: CGFloat) -> String {
        """
        import NoraUI

        FileTypeIcon(filename: "\(filename)", type: .\(type.rawValue), open: \(open), size: \(Int(size)))
        """
    }
}

enum CopyButtonCode {
    static let basic = """
    import NoraUI

    CopyButton(content: "content")
    """
}

enum HighlighterCode {
    static func basic(copyable: Bool, language: String, shadow: Bool, showLanguage: Bool, variant: HighlighterVariant, wrap: Bool) -> String {
        """
        import NoraUI

        Highlighter(
            code,
            language: "\(language)",
            copyable: \(copyable),
            showLanguage: \(showLanguage),
            variant: .\(variant.rawValue),
            shadow: \(shadow),
            wrap: \(wrap)
        )
        """
    }

    static func fullFeatured(
        allowChangeLanguage: Bool, copyable: Bool, fileName: String, language: String,
        shadow: Bool, showLanguage: Bool, variant: HighlighterVariant, wrap: Bool
    ) -> String {
        """
        import NoraUI

        Highlighter(
            code,
            language: "\(language)",
            copyable: \(copyable),
            showLanguage: \(showLanguage),
            variant: .\(variant.rawValue),
            shadow: \(shadow),
            wrap: \(wrap),
            fullFeatured: true,
            allowChangeLanguage: \(allowChangeLanguage),
            fileName: \(fileName.isEmpty ? "nil" : "\"\(fileName)\"")
        )
        """
    }

    static let actionsRender = """
    import NoraUI

    Highlighter(code, language: "tsx", fullFeatured: true) { context in
        context.originalNode
        ActionIcon(icon: .alertCircle, size: context.actionIconSize) {
            print(context.language + context.content)
        }
    }
    """
}

enum AlertCode {
    static func playground(
        banner: Bool, closable: Bool, colorfulText: Bool, description: String, detailsExpanded: Bool, glass: Bool,
        showIcon: Bool, title: String, type: AlertType, variant: AlertVariant, withAction: Bool, withDetails: Bool
    ) -> String {
        """
        import NoraUI

        Alert(
            title: "\(title)",
            description: \(description.isEmpty ? "nil" : "\"\(description)\""),
            type: .\(type.rawValue),
            variant: .\(variant.rawValue),
            banner: \(banner),
            closable: \(closable),
            colorfulText: \(colorfulText),
            extraDefaultExpand: \(detailsExpanded),
            detailText: "Show technical details",
            glass: \(glass),
            showIcon: \(showIcon)
        ) {\(withAction ? "\n        Button(size: .small) { Text(\"Review\") }" : "")
        } extra: {\(withDetails ? "\n        DiagnosticDetails()" : "")
        }
        """
    }

    static let visualSystem = """
    import NoraUI

    ForEach(AlertType.allCases, id: \\.self) { type in
        Alert(
            title: "\\(type.rawValue.capitalized) notice",
            description: "The supporting description keeps the next action clear.",
            type: type
        )
    }

    Alert(title: "Soft surface", type: .success, variant: .soft)
    Alert(title: "Outlined surface", type: .warning, variant: .outlined)
    Alert(title: "Plain surface", type: .secondary, variant: .plain)

    Alert(title: "A new deployment is ready for review.", type: .info, closable: true) {
        Button(size: .small) { Text("Review") }
    }

    Alert(title: "Bot connected successfully", type: .success, closable: true)
    Alert(
        title: "Connection test failed",
        description: "credentials: Failed to authenticate with Feishu API",
        type: .error,
        closable: true
    )
    """

    static let extra = """
    import NoraUI

    Alert(
        title: "The model registry could not be reached.",
        description: "Check the service status before retrying.",
        type: .error,
        extraDefaultExpand: true,
        detailText: "Show technical details"
    ) {
        Highlighter(details, language: "json", variant: .borderless, actionIconSize: .small)
    }

    Alert(title: "Maintenance is in progress.", type: .warning, variant: .outlined, extraIsolate: true) {
        Text("Check the service status before retrying the request.")
    }
    """

    static let callout = """
    import NoraUI

    Alert(
        title: "Tip",
        description: "Fixed-schema surfaces paint as soon as the data lands. Use them for the requests you see every day.",
        variant: .callout
    ) {
        AlertAction("Learn more")
    }
    Alert(title: "Pin a chat to keep it at the top of the list.", variant: .callout)
    """
}

enum BadgeCode {
    static let basic = """
    import NoraUI

    Badge(status: .success, text: "Success")
    Badge(status: .processing, text: "Processing")
    Badge(status: .default, text: "Default")
    Badge(status: .error, text: "Error")
    Badge(status: .warning, text: "Warning")
    Badge(text: "Custom color", color: .huePurple)

    Badge(count: 5) { Square() }
    Badge(count: 128, overflowCount: 99) { Square() }
    Badge(dot: true) { Square() }
    Badge(count: 0, showZero: true) { Square() }
    Badge(count: 4, size: .small) { Square() }

    Badge(count: "A", size: .mini, color: .hueGray, textColor: surface) { Icon(.wrench01, size: 16) }
    Badge(count: 24, size: .mini, color: .themeAccent, textColor: .onAccent) { Icon(.wrench01, size: 16) }

    Badge(count: 12)
    Badge(count: 128, overflowCount: 99)
    """
}

enum ProgressCode {
    static let basic = """
    import NoraUI

    Progress(percent: 62, label: "Uploading skill.zip")
    Progress(percent: 100, status: .success, label: "Indexing")
    Progress(percent: 33, status: .exception, label: "Export")
    Progress(percent: 48, status: .active, label: "Syncing")

    Progress(percent: 62, variant: .segments)
    Progress(percent: 100, variant: .segments, status: .success)
    Progress(percent: 33, variant: .segments, status: .exception)

    Progress(percent: 62, variant: .inset)
    Progress(percent: 48, variant: .inset, status: .active)
    Progress(percent: 100, variant: .inset, status: .success)

    Progress(percent: 62, type: .circle, size: .small)
    Progress(percent: 62, type: .circle, size: .middle)
    Progress(percent: 62, type: .circle, size: .large)
    Progress(percent: 100, type: .circle, status: .success)
    """
}

enum ToastCode {
    static let basic = """
    import NoraUI

    // Once, over the window's content
    ContentView().toastHost(position: .bottomRight)

    // Anywhere inside it
    @Environment(\\.toast) private var toast

    toast.success(ToastOptions(
        title: "Operation successful!",
        description: "Your changes have been saved.",
        duration: .seconds(5),
        placement: .bottomRight
    ))
    toast.error(ToastOptions(title: "Something went wrong!", description: "Please try again later."))
    toast.info(ToastOptions(title: "Information", description: "Here is some helpful information for you."))
    toast.warning(ToastOptions(title: "Warning", description: "Please review your settings before continuing."))
    toast.loading(ToastOptions(title: "Processing", description: "Please wait while we process your request..."))
    toast(ToastOptions(title: "Custom Toast", description: "This is a custom toast with title and description."))
    toast.info("Web app has been updated so it needs to be reloaded.")
    toast.dismiss()
    """

    static let actions = """
    import NoraUI

    toast(ToastOptions(
        title: "Multiple Actions",
        description: "Do you want to proceed with this action?",
        actions: [
            ToastAction("Noop", variant: .text) {},
            ToastAction("Danger", variant: .danger) { toast.error("Deleted!") },
            ToastAction("Cancel", variant: .ghost) { toast.dismiss() },
            ToastAction("Confirm") { toast.success("Confirmed!") },
        ]
    ))

    toast(ToastOptions(title: "Custom Icon", description: "Using a custom icon for this toast.", type: .info, icon: .aiMagic))

    toast(ToastOptions(
        title: "Delete Confirmation",
        description: "This action cannot be undone.",
        type: .error,
        hideCloseButton: true,
        icon: .delete02,
        actions: [
            ToastAction("Keep", variant: .secondary) { toast.dismiss() },
            ToastAction("Delete", variant: .danger) { toast.error("Deleted!") },
        ]
    ))
    """

    static let promise = """
    import NoraUI

    try await toast.promise(
        { try await mockAPICall(succeeds: true, delay: 2000) },
        loading: ToastOptions(title: "Loading", description: "Fetching data from server..."),
        success: { "Success: \\($0)" },
        error: { "Failed to load: \\($0.localizedDescription)" }
    )

    try await toast.promise(
        { try await mockAPICall(succeeds: true, delay: 4000) },
        loading: ToastOptions(title: "Processing Large File", description: "This might take a while..."),
        success: ToastOptions(title: "Process Complete", description: "All data has been successfully processed"),
        error: ToastOptions(title: "Timeout Error", description: "The operation took too long and failed")
    )
    """

    static let position = """
    import NoraUI

    toast.success(ToastOptions(
        title: "Toast at top-left",
        description: "This toast appears at top-left position",
        duration: .seconds(3),
        placement: .topLeft
    ))
    """

    static let dedupe = """
    import NoraUI

    toast.error(ToastOptions(
        title: "Connection refused (attempt \\(attempt))",
        description: "Check your firewall, proxy or VPN settings and try again.",
        id: "network-error"
    ))
    """

    static let usage = """
    // Lay the host over your window's content (only once)
    ContentView().toastHost()

    // Use toast anywhere inside it
    @Environment(\\.toast) private var toast

    toast.success("Operation successful!")
    toast.error("Something went wrong!")
    toast.info("Here is some information.")
    toast.warning("This is a warning!")
    toast.loading("Loading...")

    // Custom toast
    toast(ToastOptions(
        title: "Custom Toast",
        description: "This is a custom toast message.",
        type: .info,
        duration: .seconds(3)
    ))
    """

    static let promiseUsage = """
    // Show a loading toast while the operation runs
    try await toast.promise(
        { try await fetchData() },
        loading: "Loading data...",
        success: { "Data: \\($0)" },
        error: { "Error: \\($0.localizedDescription)" }
    )
    """

    static let dedupeUsage = """
    // Every retry refreshes one toast rather than stacking six of them
    toast.error(ToastOptions(
        title: "Connection refused",
        description: "Check your firewall, proxy or VPN settings and try again.",
        id: "network-error"
    ))
    """

    static let dismissUsage = """
    // Dismiss a specific toast
    let instance = toast.success("Message")
    toast.dismiss(instance.id)

    // Dismiss all toasts
    toast.dismiss()
    """
}

enum DrawerCode {
    static let placement = """
    import NoraUI

    ForEach(DrawerPlacement.allCases, id: \\.self) { item in
        Button("Open from \\(item.rawValue)") {
            placement = item
            open = true
        }
    }

    Drawer(open: open, onClose: { open = false }, placement: placement, title: "Release history") {
        VStack(alignment: .leading, spacing: 16) {
            Text("Deployments to production over the last three weeks.", as: .p)
            ForEach(releases, id: \\.self) { release in
                Text(release.title, weight: .value(.semibold))
                Text("\\(release.date) · \\(release.status)", fontSize: 12)
            }
        }
    } footer: {
        Button("Close") { open = false }
        Button("Export changelog", variant: .primary)
    }
    """

    static let sidebar = """
    import NoraUI

    Button("Workspace settings") { open = true }

    Drawer(open: open, onClose: { open = false }, width: .capped(920, fraction: 0.9), title: "Settings") {
        Text(active, as: .h3)
        Text(sections[active], as: .p)
    } sidebar: {
        ForEach(sections.keys, id: \\.self) { key in
            Text(key, weight: active == key ? .value(.semibold) : nil)
                .onTapGesture { active = key }
        }
    }
    """

    static let nested = """
    import NoraUI

    Button("Review incident") { outer = true }

    Drawer(open: outer, onClose: { outer = false }, title: "INC-2481 · Elevated p99 latency") {
        Text("Latency on the inference gateway crossed the 1.2s threshold for 14 minutes.", as: .p)
        Button("Open timeline") { inner = true }

        Drawer(open: inner, onClose: { inner = false }, width: 320, title: "Timeline") {
            ForEach(timeline, id: \\.self) { entry in
                Text(entry, fontSize: 13)
            }
        }
    }
    """
}

enum FloatingPanelCode {
    static let basic = """
    import NoraUI

    Button("Open Panel", variant: .primary, icon: .bubbleChatAdd) { open = true }

    FloatingPanel(
        open: open,
        onClose: { open = false },
        title: "Complete daily inbox review",
        width: 560,
        minWidth: 420,
        minHeight: 260,
        maxWidth: 720,
        maxHeight: 420
    ) {
        VStack(alignment: .leading, spacing: 12) {
            Text("Urgent pending", strong: true)
            Text("One invitation needs a reply before the scheduled event.")
        }
        .padding(16)
    } actions: {
        Button(icon: .share08, variant: .ghost, size: .small)
    } footer: {
        Button("Send follow up message", block: true)
    }
    """

    static let dodging = """
    import NoraUI

    @Environment(\\.toast) private var toast

    Button("Show toast", icon: .notification01) {
        toast.success(ToastOptions(
            title: "Run finished",
            description: "Switch cases or resize the window to watch the toast pick a lane.",
            duration: .seconds(60)
        ))
    }

    FloatingPanel(
        open: open,
        onClose: { open = false },
        title: "Left lane panel",
        width: 640,
        height: 640,
        minWidth: 320,
        minHeight: 260,
        maskClosable: false
    ) {
        Text("Toasts fired while this panel is open never land inside it.", type: .secondary)
            .padding(16)
    } footer: {
        Button("Send follow up message", block: true)
    }
    """
}

enum AvatarCode {
    static let basic = """
    import NoraUI

    Avatar("Nora", size: 48)
    Avatar("Chat", size: 48, shape: .circle)
    Avatar(title: "Ada Lovelace", size: 40)
    Avatar("Tiny", size: 20)
    Avatar("Full Text", size: 64, shape: .circle, variant: .outlined, shadow: true)
    Avatar("AI", size: 40, background: .hueBlue, fallbackVariant: .text)
    Avatar("Nora", size: 48, shape: .circle, fallbackVariant: .text)
    """

    static let emoji = """
    import NoraUI

    Avatar("😀", size: 48)
    Avatar("🎉", size: 48)
    Avatar("🚀", size: 64, background: Color.hueRed.opacity(0.15))
    Avatar("🔥", size: 32, shape: .circle)
    """

    static func playground(fallbackVariant: AvatarFallbackVariant, shape: AvatarShape, size: CGFloat, title: String) -> String {
        """
        import NoraUI

        Avatar(title: "\(title)", size: \(Int(size)), shape: .\(shape.rawValue), fallbackVariant: .\(fallbackVariant.rawValue))
        """
    }

    static let fallback = """
    import NoraUI

    let names = ["Nora", "Ada Lovelace", "Grace Hopper", "Design System"]

    ForEach(AvatarFallbackVariant.allCases, id: \\.self) { variant in
        HStack(spacing: 16) {
            ForEach(names, id: \\.self) { name in
                Avatar(title: name, size: 40, shape: .circle, fallbackVariant: variant)
            }
            ForEach(names.prefix(2), id: \\.self) { name in
                Avatar(title: name, size: 40, fallbackVariant: variant)
            }
        }
    }
    """

    static let image = """
    import NoraUI

    Avatar("https://picsum.photos/id/1025/96/96", size: 48, shape: .circle)
    Avatar("/this-image-does-not-exist.png", title: "LB", size: 48)
    """

    static let bordered = """
    import NoraUI

    Avatar("B1", size: 48, bordered: true)
    Avatar("B2", size: 48, shape: .circle, bordered: true, borderedColor: .hueBlue)
    Avatar("B3", size: 48, bordered: true, loading: true)
    """

    static let group = """
    import NoraUI

    let items = ["Lo", "Ch", "Ai", "Ag", "Ui"].map { AvatarGroupItem(key: $0.lowercased(), avatar: $0) }

    AvatarGroup(items: items, max: 3, size: 44, shape: .circle)
    """

    static let ring = """
    import NoraUI

    let items = [
        AvatarGroupItem(key: "lin", avatar: "Lin Wei", title: "Lin Wei", ringColor: .hueBlue),
        AvatarGroupItem(key: "sora", avatar: "Sora Tanaka", title: "Sora Tanaka", ringColor: .hueOrange),
        AvatarGroupItem(key: "maya", avatar: "Maya Chen", title: "Maya Chen", ringColor: .hueGreen),
        AvatarGroupItem(key: "alex", avatar: "Alex Rivera", title: "Alex Rivera", ringColor: .hueMagenta),
        AvatarGroupItem(key: "jun", avatar: "Jun Kim", title: "Jun Kim"),
    ]

    AvatarGroup(items: items, max: 3, size: 32, shape: .circle)
    """

    static let interactive = """
    import NoraUI

    @State var following: String?

    let items = people.map { person in
        AvatarGroupItem(
            key: person.key,
            avatar: person.name,
            title: person.name,
            ringColor: person.color,
            label: person.version.map { "\\(person.name) is on v\\($0)" }
                ?? (following == person.key ? "Stop following \\(person.name)" : "Follow \\(person.name)"),
            pressed: following == person.key,
            disabled: person.version != nil,
            badge: person.version.map { AnyView(VersionBadge(version: $0)) }
        )
    }

    AvatarGroup(items: items, max: 4, size: 32, shape: .circle) { _, key in
        following = following == key ? nil : key
    }
    """
}

enum SwitchCode {
    static let basic = """
    import NoraUI

    @State var checked = false

    Switch(isOn: $checked)
    Switch(isOn: $checked, size: .small)
    Switch(isOn: $checked) {
        Icon(.tick02, size: 12)
    } uncheckedChildren: {
        Icon(.cancel01, size: 12)
    }
    Switch(isOn: $checked) {
        Text("ON")
    } uncheckedChildren: {
        Text("OFF")
    }
    Switch(disabled: true)
    Switch(defaultChecked: true, disabled: true)
    Switch(loading: true)
    Switch(size: .small, loading: true)
    """

    static let async = """
    import NoraUI

    @State var checked = false
    @State var loading = false

    Switch(isOn: Binding(get: { checked }, set: { value in
        loading = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            checked = value
            loading = false
        }
    }), loading: loading)
    """

    static let field = """
    import NoraUI

    @State var notifications = true

    Switch(
        isOn: $notifications,
        label: "Desktop notifications",
        description: "Show a banner when a reply finishes while Nora is in the background"
    )
    """
}

enum CheckboxCode {
    static let basic = """
    import NoraUI

    @State var fruits = ["apple"]

    Checkbox("Default checked", defaultChecked: true)
    Checkbox("Indeterminate", indeterminate: true)
    Checkbox("Circle shape", shape: .circle)
    Checkbox("Custom color", defaultChecked: true, backgroundColor: .hueOrange)
    Checkbox("Disabled", defaultChecked: true, disabled: true)
    Checkbox("Bigger box", size: 20)
    Checkbox("A long label wraps onto several lines while the box stays centred on the first line")
        .frame(maxWidth: 320, alignment: .leading)
    CheckboxGroup(options: ["apple", "banana", "cherry"], value: $fruits)
    """
}

enum PopoverCode {
    static func playground(arrow: Bool, content: String, disabled: Bool, placement: Placement, trigger: PopoverTrigger) -> String {
        """
        import NoraUI

        Popover(
            "\(content)",
            trigger: .\(trigger.rawValue),
            placement: .\(placement.rawValue),
            arrow: \(arrow),
            disabled: \(disabled)
        ) {
            Button("\(trigger == .hover ? "Hover me" : "Click me")", variant: .primary, size: .large) {}
        }
        """
    }

    static let group = """
    import NoraUI

    PopoverGroup {
        HStack(spacing: 4) {
            Popover(placement: .bottom) {
                DashboardCard()
            } label: {
                Button("Dashboard", variant: .ghost, icon: .dashboardSquare01) {}
            }
            Popover(placement: .bottom) {
                AnalyticsCard()
            } label: {
                Button("Analytics", variant: .ghost, icon: .analytics01) {}
            }
        }
    }
    """

    static let header = """
    import NoraUI

    PopoverGroup {
        HStack(spacing: 4) {
            Popover(placement: .bottomLeft) {
                ProductsMenu()
            } label: {
                Button("Products", variant: .ghost, icon: .robot01) {}
            }
        }
    }
    PopoverGroup {
        Popover(trigger: .click, placement: .bottomRight) {
            Notifications()
        } label: {
            ActionIcon(icon: .notification01, size: .large)
        }
        Popover(trigger: .click, placement: .bottomRight) {
            ProfileMenu()
        } label: {
            Avatar(title: "John Doe", size: 36, shape: .circle, fallbackVariant: .initials)
        }
    }
    """

    static let placement = """
    import NoraUI

    PopoverGroup {
        ForEach(Placement.allCases, id: \\.self) { placement in
            Popover(placement: placement) {
                Text(placement.rawValue)
            } label: {
                Button(placement.rawValue, size: .small) {}
            }
        }
    }
    """

    static let dropdown = """
    import NoraUI

    Popover(trigger: .click, placement: .bottomLeft) {
        HStack {
            Text("Project Actions")
            Spacer()
            DropdownMenu(items: items, placement: .bottomRight) {
                ActionIcon(icon: .moreHorizontal, size: .small)
            }
        }
    } label: {
        Button("Open Project Panel", variant: .primary, size: .large, icon: .folder01) {}
    }
    """

    static let hoverOnly = """
    import NoraUI

    Popover(placement: .right, mouseEnterDelay: 0.15, mouseLeaveDelay: 0.1, onOpenChange: { open = $0 }) {
        Text("Hover-only content.")
    } label: {
        Button("Hover then click me", variant: .primary, size: .large) { clicks += 1 }
    }
    """

    static let controlled = """
    import NoraUI

    @State var open = false

    Popover(trigger: .click, placement: .bottom, open: $open) {
        VStack {
            Text("Confirm Deletion")
            Button("Delete", variant: .primary, size: .small) { open = false }
        }
    } label: {
        ActionIcon(icon: .delete02, size: .large)
    }
    Button("Edit Externally", variant: .ghost) { open = true }
    """

    static let context = """
    import NoraUI

    struct Content: View {
        @Environment(\\.popoverContext) private var popover

        var body: some View {
            Button("Got it", variant: .primary, size: .small) { popover.close() }
        }
    }

    Popover(trigger: .click, placement: .bottom) {
        Content()
    } label: {
        Button("Show Context Demo", variant: .primary, size: .large) {}
    }
    """

    static let tooltipInside = """
    import NoraUI

    Popover(trigger: .click, placement: .bottom, arrow: true) {
        Tooltip("Get detailed information about this feature") {
            Button("Info", size: .small, icon: .informationCircle) {}
        }
    } label: {
        Button("Click to Open", variant: .primary, size: .large) {}
    }
    """

    static let tooltipStay = """
    import NoraUI

    TooltipGroup {
        Popover(placement: .bottom, arrow: true, onOpenChange: { popoverOpen = $0 }) {
            Tooltip("Tooltip content area. Keep hovering here.") {
                Button("Hover me", size: .small) {}
            }
        } label: {
            Button("Hover to Open", variant: .primary, size: .large) {}
        }
    }
    """

    static let wrapping = """
    import NoraUI

    Popover(trigger: .click, placement: .bottom, arrow: true) {
        Text("Popover wrapping Tooltip")
    } label: {
        Tooltip("Hover: tooltip · Click: popover") {
            Button("Hover for tooltip / Click for popover", variant: .primary, size: .large) {}
        }
    }
    """

    static let wrappingGroup = """
    import NoraUI

    TooltipGroup {
        HStack(spacing: 12) {
            Popover(trigger: .click, placement: .bottom, arrow: true) {
                Text("Popover A")
            } label: {
                Tooltip("Tooltip A (singleton)") { Button("Button A", variant: .primary) {} }
            }
            Popover(trigger: .click, placement: .bottom, arrow: true) {
                Text("Popover B")
            } label: {
                Tooltip("Tooltip B (singleton)") { Button("Button B") {} }
            }
        }
    }
    """
}

enum ModalCode {
    static let basic = """
    import NoraUI

    @State var open = false

    Modal(open: open, title: "Q1 Product Roadmap", onOk: { open = false }, onCancel: { open = false }) {
        Text("Key initiatives and milestones planned for Q1.")
    }

    // A footer of your own, with the modal's OK button.
    Modal(open: open, title: "Terms of Service", okText: "I Agree", onOk: { open = false }, onCancel: { open = false }) {
        Text("1. You must be at least 13 years old to use this service.")
    } footer: { buttons in
        Button("Decline") { open = false }
        buttons.ok
    }

    Modal(open: open, title: "Release Notes · v2.4.0", noFooter: true, onCancel: { open = false }) { … }
    Modal(open: open, title: "Sync to Cloud", okText: "Start Sync", confirmLoading: loading, onOk: sync, onCancel: { open = false }) { … }
    """

    static let business = """
    import NoraUI

    Modal(
        open: open, title: "Share Preview", width: .capped(1024, fraction: 0.9), height: .fraction(0.7),
        noFooter: true, allowFullscreen: true, contentPadding: EdgeInsets(), onCancel: { open = false }
    ) { Preview() }

    Modal(
        open: open, width: 640, okText: "Get Started", cancelHidden: true, confirmLoading: loading,
        closable: false, maskClosable: false, keyboard: false, onOk: start
    ) { ProfileForm() }

    @Environment(\\.modal) var modal
    modal.confirm(
        title: "Delete Account",
        content: "This action cannot be undone.",
        okText: "Delete Account", okDanger: true,
        onOk: { await deleteAccount() }
    )

    Modal(
        open: open, title: "Edit System Prompt", okText: hasChanges ? "Save" : "Done",
        cancelText: "Discard", cancelHidden: !hasChanges, closable: !hasChanges,
        maskClosable: !hasChanges, keyboard: !hasChanges, onOk: close, onCancel: close
    ) { Editor() }
    """

    static let imperative = """
    import NoraUI

    @State var center = ModalCenter()

    let instance = center.create(title: "AI Task · Running…") { TaskContent() }
    try await Task.sleep(for: .milliseconds(1200))
    instance.update(title: "AI Task · Completed ✓")

    struct TaskContent: View {
        @Environment(\\.modalContext) private var modal

        var body: some View {
            Button("View Report", variant: .primary) { modal.close() }
        }
    }

    Row().modalHost(center)
    """

    static let nested = """
    import NoraUI

    center.create(title: "Edit document", width: 480) { NestedBody() }

    struct NestedBody: View {
        @Environment(\\.modalContext) private var modal
        @Environment(\\.modal) private var modals

        var body: some View {
            Button("Discard…", variant: .primary, danger: true) {
                let parent = modal
                modals.confirm(
                    title: "Discard changes?", okText: "Discard", cancelText: "Keep editing",
                    okDanger: true, onOk: { parent.close() }
                )
            }
        }
    }
    """

    static let overDropdown = """
    import NoraUI

    DropdownMenu(items: [
        DropdownMenuItem(key: "open", label: "Open Modal (keep menu open)", closeOnClick: false) { modalOpen = true },
        DropdownMenuItem(key: "stay", label: "Stay here", closeOnClick: false),
    ], open: $menuOpen) {
        Button("Open Dropdown") {}
    }
    ModalRoot(open: modalOpen, onOpenChange: { if !$0 { modalOpen = false } }, width: 420) {
        ModalHeader { ModalTitle("Modal from Dropdown"); ModalClose() }
        ModalContent { Text("If you can read this, the modal is on top.") }
    }
    """

    static let dropdownInside = """
    import NoraUI

    ModalRoot(open: modalOpen, onOpenChange: { if !$0 { modalOpen = false } }, width: 420) {
        ModalHeader { ModalTitle("Modal with inner Dropdown"); ModalClose() }
        ModalContent {
            DropdownMenu(items: items) { Button("Open Dropdown") {} }
        }
    }
    """

    static let atoms = """
    import NoraUI

    ModalRoot(open: open, onOpenChange: { if !$0 { open = false } }, width: 480) {
        ModalHeader {
            ModalTitle("Notification Preferences")
            ModalClose()
        }
        ModalContent {
            ForEach(items) { item in
                Switch(isOn: binding(item.key), size: .small)
            }
        }
        ModalFooter {
            ModalClose { Button("Cancel") {} }
            Button("Save Preferences", variant: .primary) { open = false }
        }
    }
    """
}

enum SpinCode {
    static let basic = """
    import NoraUI

    Spin(size: .small)
    Spin(size: .middle)
    Spin(size: .large)

    Spin(size: .middle, percent: 30)
    Spin(size: .large, percent: 72)

    Spin(size: .small, variant: .network)
    Spin(size: .middle, variant: .network)
    Spin(size: .large, variant: .network)

    Spin(label: "Running a command") { Icon(.computerTerminal01, size: 11) }
    Spin(size: .large, label: "Reading a file") { Icon(.file01, size: 17) }

    Spin(tip: "Loading…") {
        Text("content").frame(height: 96)
    }
    """
}

enum AutoCompleteCode {
    static let basic = """
    import NoraUI

    let models: [AutoCompleteOption] = [
        "claude-fable-5", "claude-opus-4-8", "claude-sonnet-5",
        "claude-haiku-4-5", "gpt-5.2", "gemini-3-pro",
    ]

    @State private var value = ""

    VStack(spacing: 16) {
        AutoComplete(
            value: $value,
            options: models,
            placeholder: "Search a model...",
            allowClear: true,
            emptyText: "No matching model"
        )
        AutoComplete(
            options: [
                AutoCompleteOption("prod", label: "Production"),
                AutoCompleteOption("staging", label: "Staging"),
                AutoCompleteOption("legacy", label: "Legacy (read-only)", disabled: true),
            ],
            placeholder: "Object options",
            variant: .filled
        )
    }
    .frame(maxWidth: 480)
    """
}

enum RadioCode {
    static let basic = """
    import NoraUI

    @State private var fruit: String? = "apple"

    VStack(alignment: .leading, spacing: 16) {
        RadioGroup(options: ["apple", "banana", "cherry"], value: $fruit)
        RadioGroup(
            options: [
                RadioGroupOption(value: "small", label: "Small"),
                RadioGroupOption(value: "medium", label: "Medium"),
                RadioGroupOption(value: "large", label: "Large (disabled)", disabled: true),
            ],
            defaultValue: "medium",
            horizontal: false
        )
        RadioGroup(options: ["20px"], defaultValue: "20px", size: 20)
        RadioGroup(options: ["all", "disabled"], defaultValue: "all", disabled: true)
    }
    .padding(16)
    """
}

enum ButtonGroupCode {
    static let basic = """
    import NoraUI

    @State private var value: String? = "yearly"

    ButtonGroup(
        options: [
            ButtonGroupOption(value: "monthly", label: "Monthly"),
            ButtonGroupOption(value: "quarterly", label: "Quarterly"),
            ButtonGroupOption(value: "yearly", label: "Yearly"),
        ],
        value: $value,
        label: "Billing period"
    )
    """
}

enum ChipSelectCode {
    static let basic = """
    import NoraUI

    @State private var value = ["deploys", "incidents"]

    ChipSelect(
        options: [
            ChipSelectOption(value: "deploys", label: "Deploys"),
            ChipSelectOption(value: "incidents", label: "Incidents"),
            ChipSelectOption(value: "billing", label: "Billing"),
            ChipSelectOption(value: "security", label: "Security"),
            ChipSelectOption(value: "usage", label: "Usage spikes"),
        ],
        value: $value,
        label: "Notify me about"
    )
    """
}

enum ImageSelectCode {
    static let basic = """
    import NoraUI

    @State private var active = "a"

    ImageSelect(
        options: [
            ImageSelectItem(value: "a", label: "A", img: "https://…/pug.jpg"),
            ImageSelectItem(value: "b", label: "B", img: "https://…/lioness.jpg"),
        ],
        value: $active,
        width: 86,
        height: 86
    )
    """

    static let icons = """
    import NoraUI

    @State private var appearance = Appearance.system

    ImageSelect(
        options: [
            ImageSelectItem(value: .light, label: "Light", img: .image(light), icon: .sun03),
            ImageSelectItem(value: .dark, label: "Dark", img: .image(dark), icon: .moon02),
            ImageSelectItem(value: .system, label: "Auto", img: .image(both), icon: .computer),
        ],
        value: $appearance
    )
    """

    static let photos = """
    import NoraUI

    ImageSelect(
        options: photos.map { photo in
            ImageSelectItem(value: photo.id, img: .address(photo.url), alt: photo.name)
        },
        defaultValue: 1015,
        width: 120,
        height: 80,
        gap: 12
    )
    .frame(maxWidth: 420)
    """
}

enum SliderCode {
    static let basic = """
    import NoraUI

    @State private var value = 0.7

    VStack(spacing: 24) {
        Slider(defaultValue: 30)
        Slider(defaultValue: 60, disabled: true)
        SliderWithInput(value: $value, min: 0, max: 1, step: 0.1)
        SliderWithInput(defaultValue: 20, min: 0, max: 100, size: .small)
    }
    .frame(maxWidth: 480)
    """
}

enum SegmentedCode {
    static func basic(block: Bool, glass: Bool, shadow: Bool, size: SegmentedSize, variant: SegmentedVariant, vertical: Bool) -> String {
        """
        import NoraUI

        Segmented(
            options: [
                SegmentedOption(value: "cat", label: "Cat", icon: .cat),
                SegmentedOption(value: "dog", label: "Dog", icon: .pawPrint),
                SegmentedOption(value: "rabbit", label: "Rabbit", icon: .rabbit),
            ],
            defaultValue: "cat",
            size: .\(size.rawValue),
            variant: .\(variant.rawValue),
            block: \(block),
            glass: \(glass),
            shadow: \(shadow),
            vertical: \(vertical)
        )
        """
    }

    static let semantic = """
    import NoraUI

    let options: [SegmentedOption<String>] = ["Daily", "Weekly", "Monthly"]

    VStack(spacing: 16) {
        // Compact: the indicator follows the options' measures.
        Segmented(
            options: options,
            block: true,
            styles: SegmentedStyles(rootPadding: 3, itemHeight: 28, itemPaddingInline: 8, itemFontSize: 12)
        )
        Segmented(
            options: options,
            size: .large,
            block: true,
            styles: SegmentedStyles(rootRadius: 999, itemRadius: 999)
        )
    }
    .frame(maxWidth: 360)
    """

    static let atoms = """
    import NoraUI

    @State private var value = "daytime"

    SegmentedRoot(value: $value, variant: .filled) {
        SegmentedItem(value: "daytime") { Text("Daytime") }
        SegmentedItem(value: "light") { Text("Light") }
        SegmentedItem(value: "dark") { Text("Dark") }
    }
    """
}

enum ToggleGroupCode {
    static let basic = """
    import NoraUI

    enum Mode { case preview, source }

    let options = [
        ToggleGroupOption(value: Mode.preview, label: "Preview", icon: .view),
        ToggleGroupOption(value: Mode.source, label: "Source", icon: .sourceCode),
    ]

    @State private var mode = Mode.preview

    VStack(alignment: .leading, spacing: 16) {
        ToggleGroup(options: options, value: $mode)
        ToggleGroup(options: options, defaultValue: .preview, size: .small)
        ToggleGroup(options: options, defaultValue: .preview, variant: .borderless)
        ToggleGroup(
            options: [
                ToggleGroupOption(value: "a", label: "Alpha"),
                ToggleGroupOption(value: "b", label: "Beta", disabled: true),
                ToggleGroupOption(value: "gamma", label: "Gamma"),
            ],
            defaultValue: "b"
        )
    }
    """

    static let multiple = """
    import NoraUI

    let options: [ToggleGroupOption<String>] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    @State private var days = ["Mon", "Tue", "Wed", "Thu", "Fri"]

    VStack(alignment: .leading, spacing: 16) {
        ToggleGroup(options: options, values: $days)
        ToggleGroup(options: options, defaultValues: ["Wed", "Fri"], size: .small)
    }
    """

    static let responsive = """
    import NoraUI

    // Labels go when the group has no room for them, leaving the icons.
    ToggleGroup(
        options: options,
        defaultValue: .preview,
        variant: .borderless,
        collapsesLabels: true
    )
    .frame(width: width, alignment: .trailing)
    """
}

enum ImageCode {
    static func basic(preview: Bool, variant: ImageVariant) -> String {
        """
        import NoraUI

        Image("https://…/picture.webp", alt: "Image", variant: .\(variant.rawValue), preview: \(preview))
        """
    }

    static let gallery = """
    import NoraUI

    ImagePreviewGroup {
        HStack(spacing: 8) {
            ForEach(photos) { photo in
                Image(.address(photo.url), alt: photo.name, width: 120, height: 80)
            }
        }
    }
    """

    static let fallback = """
    import NoraUI

    Image("https://error", width: 256, height: 256)
    """

    static let loading = """
    import NoraUI

    Image(nil, width: 320, height: 200, isLoading: true)
    """

    static let actions = """
    import NoraUI

    Image("https://…/picture.webp") {
        ActionIcon(icon: .delete02, title: "Delete", variant: .filled, danger: true, glass: true)
    }
    """

    static let dualSource = """
    import NoraUI

    Image(
        "https://picsum.photos/id/1015/480/320", alt: "Mountain lake", width: 320,
        preview: .on(ImagePreviewOptions(src: "https://picsum.photos/id/1015/1920/1280"))
    )
    """

    static let deepZoom = """
    import NoraUI

    Image(greatWave, alt: "The Great Wave off Kanagawa", width: 320, preview: .on(ImagePreviewOptions(maxScale: 16)))
    """

    static let defaultZoom = """
    import NoraUI

    Image(photo, width: 160, height: 107)
    Image(photo, width: 160, height: 107, preview: .on(ImagePreviewOptions(defaultZoom: .fit)))
    Image(large, width: 160, height: 107, preview: .on(ImagePreviewOptions(defaultZoom: .actual)))
    """

    static let toolbarAddon = """
    import NoraUI

    Image(photo, alt: "Pug wrapped in a blanket", width: 320, preview: .on(ImagePreviewOptions(toolbarAddon: AnyView(
        ActionIcon(icon: .linkSquare02, title: "Open original") { openURL(original) }
    ))))
    """
}

enum EmojiPickerCode {
    static let basic = """
    import NoraUI

    EmojiPicker()
    """

    static let upload = """
    import NoraUI

    @State private var loading = false

    EmojiPicker(allowUpload: true, allowDelete: true, loading: loading, onUpload: { png in
        loading = true
        Task {
            await save(png)
            loading = false
        }
    })
    """

    static let customEmoji = """
    import NoraUI

    @State private var avatar = logo

    EmojiPicker(value: $avatar, customEmojis: [
        EmojiCategory(id: "team", name: "Team", emojis: [
            Emoji(id: "logo", name: "Team Logo", keywords: ["team", "logo"], src: logo),
        ]),
    ])
    """

    static let customTabs = """
    import NoraUI

    EmojiPicker(customTabs: [
        EmojiPickerTab(id: "custom", label: "Custom", icon: .sun03) { change, _ in
            Button("Custom Tab") { change(logo) }
        },
    ])
    """

    static let controlled = """
    import NoraUI

    @State private var isOpen = false

    EmojiPicker(open: $isOpen)
    Button("Open Emoji Picker") { isOpen = true }
    """

    static let panel = """
    import NoraUI

    EmojiPickerPanel { emoji in
        print(emoji.value, emoji.name)
    }
    """
}

enum UploadCode {
    static let basic = """
    import NoraUI

    @State private var names: [String] = []

    VStack(alignment: .leading, spacing: 16) {
        Upload(multiple: true, onFiles: { names = $0.map(\\.lastPathComponent) }) { open in
            Button("Upload file", action: open)
        }
        UploadDragger(
            title: "Click or drag file to this area to upload",
            description: "Support for a single upload",
            accept: [.image],
            onFiles: { names = $0.map(\\.lastPathComponent) }
        )
    }
    """
}

enum RateCode {
    static let basic = """
    import NoraUI

    @State private var value = 3.5

    VStack(alignment: .leading, spacing: 20) {
        HStack(spacing: 12) {
            Rate(value: $value, allowHalf: true)
            Text(value.formatted())
        }
        Rate(value: .constant(4.3), readOnly: true, size: 16)
        Rate(defaultValue: 2, icon: .favourite, color: .hueRed)
        Rate(defaultValue: 3, disabled: true)
    }
    """
}

enum HotkeyCode {
    static func basic(keys: String, compact: Bool, inverseTheme: Bool, variant: HotkeyVariant) -> String {
        """
        import NoraUI

        Hotkey("\(keys)", variant: .\(variant.rawValue), compact: \(compact), inverseTheme: \(inverseTheme))
        """
    }

    static func mac(isApple: Bool) -> String {
        """
        import NoraUI

        HStack(spacing: 2) {
            Hotkey("mod", isApple: \(isApple))
            Hotkey("meta", isApple: \(isApple))
            Hotkey("ctrl", isApple: \(isApple))
            Hotkey("alt", isApple: \(isApple))
            Hotkey("enter", isApple: \(isApple))
            Hotkey("shift", isApple: \(isApple))
            Hotkey("tab", isApple: \(isApple))
            Hotkey("backspace", isApple: \(isApple))
            Hotkey("space", isApple: \(isApple))
        }
        """
    }

    static let mouse = """
    import NoraUI

    HStack(spacing: 2) {
        Hotkey(KeyMapEnum.leftClick)
        Hotkey(KeyMapEnum.rightClick)
        Hotkey(KeyMapEnum.middleClick)
        Hotkey(KeyMapEnum.rightDoubleClick)
        Hotkey(KeyMapEnum.leftDoubleClick)
    }
    """

    static let inverse = """
    import NoraUI

    Hotkey("mod+comma", inverseTheme: true)
        .frame(maxWidth: .infinity, minHeight: 240)
        .background(.textPrimary)
    """

    static let format = """
    import NoraUI

    Hotkey("shift+a")
    Hotkey("ctrl+alt+delete")
    Hotkey("mod+k")
    """

    static let keyMap = """
    import NoraUI

    Hotkey(KeyMapEnum.leftClick)
    Hotkey("\\(KeyMapEnum.shift)+\\(KeyMapEnum.alt)+r")
    """
}

enum HotkeyInputCode {
    static func basic(
        allowClear: Bool, allowReset: Bool, disabled: Bool, placeholder: String, resetValue: String, shadow: Bool, variant: InputVariant
    ) -> String {
        """
        import NoraUI

        @State private var shortcut = "alt+k"

        HotkeyInput(
            value: $shortcut,
            resetValue: "\(resetValue)",
            placeholder: "\(placeholder)",
            hotkeyConflicts: ["mod+m"],
            allowClear: \(allowClear),
            allowReset: \(allowReset),
            disabled: \(disabled),
            shadow: \(shadow),
            variant: .\(variant.rawValue)
        )
        """
    }
}

enum FormCode {
    static func panel(variant: FormVariant) -> String {
        """
        FormPanel(variant: .\(variant.rawValue)) {
            FormGroup("Replies") {
                FormField(label: "Stream responses") { Switch(isOn: $streams) }
                if streams {
                    FormField(label: "Keep recent turns", tooltip: "Kept in full, 2 to 20.") {
                        InputNumber(value: $keeps, min: 2, max: 20, controls: false)
                    }
                }
                FormField(label: "Diff layout") { Select(options: layouts, value: $layout) }
            }
            FormGroup {
                FormRow { NoraUI.Button("Reset to default") }
            }
        }
        """
    }

    static func schema(variant: FormVariant, layout: FormLayout) -> String {
        """
        import NoraUI

        struct Profile: Equatable {
            var name = "Ada"
            var bio = ""
            var beta = false
        }

        @State private var form = FormModel(initialValues: Profile(), schema: [
            .rule(\\.name) { $0.isEmpty ? "Name is required" : nil },
            .rule(\\.bio) { $0.count > 120 ? "Keep it under 120 characters" : nil },
        ])

        NoraUI.Form(form, variant: .\(variant.rawValue), layout: .\(layout.rawValue), onSubmit: save) {
            FormGroup("Profile", icon: .settings01) {
                FormField(\\Profile.name, label: "Name", desc: "Shown to other members", required: true) {
                    Input(value: $0, placeholder: "Display name")
                }
                FormField(\\Profile.bio, label: "Bio", divider: true) {
                    TextArea(value: $0, placeholder: "Introduce yourself").frame(width: 320)
                }
            }
            FormGroup("Labs", icon: .sparkles) {
                FormField(\\Profile.beta, label: "Beta features", desc: "Enable experimental features", tag: "beta") {
                    Switch(isOn: $0)
                }
            }
            FormSubmitFooter()
        }
        """
    }

    static let account = """
    import NoraUI

    @State private var form = FormModel(initialValues: Account())

    NoraUI.Form(form, variant: .outlined, layout: .vertical, onSubmit: welcome) {
        FormGroup("Create account") {
            FormField(\\Account.email, label: "Email", required: true) {
                Input(value: $0, placeholder: "you@example.com")
            }
            FormField(\\Account.slug, label: "Slug", validateDebounce: .milliseconds(300), validate: checkSlug) {
                Input(value: $0, placeholder: "try \\"admin\\"")
            }
            FormField(\\Account.password, label: "Password", required: true) { InputPassword(value: $0) }
            FormField(\\Account.confirm, label: "Confirm password", deps: [\\.password], validate: { confirm, account in
                confirm == account.password ? nil : "Passwords do not match"
            }) { InputPassword(value: $0) }
            FormField(\\Account.agree, bare: true) { Checkbox("I accept the terms", isOn: $0) }
        }
        FormSubmitFooter(submitDisabled: !form[\\.agree])
    }

    func checkSlug(_ slug: String, _: Account) async -> String? {
        try? await Task.sleep(for: .milliseconds(300))
        return ["admin", "nora"].contains(slug) ? "This slug is taken" : nil
    }
    """

    static let list = """
    import NoraUI

    @State private var form = FormModel(initialValues: Deployment())

    NoraUI.Form(form, variant: .outlined, layout: .vertical) {
        FormGroup("Environment variables") {
            FormList(
                \\Deployment.env,
                columns: [
                    .init(\\.key, title: "Key", required: true) { Input(value: $0, placeholder: "KEY") },
                    .init(\\.value, title: "Value", flex: 1.4) { Input(value: $0, placeholder: "value") },
                ],
                newItem: Variable(),
                addText: "Add variable",
                emptyText: "No variables yet"
            )
        }
    }
    """

    static let autosave = """
    import NoraUI

    @State private var saved = Settings()
    @State private var form = FormModel(initialValues: Settings(), valuesChangeDebounce: .milliseconds(400))

    NoraUI.Form(form, onValuesChange: { _, settings in saved = settings }) {
        FormGroup("Model") {
            FormField(\\Settings.model, label: "Model") { Select(options: models, value: $0) }
            FormField(\\Settings.maxTokens, label: "Max output tokens") { InputNumber(value: $0, min: 1) }
            FormField(\\Settings.stream, label: "Streaming", desc: "Render the reply as it arrives") { Switch(isOn: $0) }
        }
    }
    .onChange(of: saved) { form.sync(saved) }
    """

    static let float = """
    import NoraUI

    ScrollView {
        NoraUI.Form(form, variant: .filled, onSubmit: save) {
            FormFlatGroup {
                FormField(\\Page.title, label: "Title", desc: "Edit to reveal the floating footer") { Input(value: $0) }
                FormField(\\Page.slug, label: "Slug", divider: true) { Input(value: $0) }
            }
        }
    }
    .overlay(alignment: .bottom) { FormSubmitFooter(form: form, float: true) }
    """
}

enum SearchBarCode {
    static func basic(
        enableShortKey: Bool, loading: Bool, placeholder: String, shadow: Bool, shortKey: String, spotlight: Bool, variant: InputVariant
    ) -> String {
        """
        import NoraUI

        SearchBar(
            value: $keywords,
            placeholder: "\(placeholder)",
            shortKey: "\(shortKey)",
            enableShortKey: \(enableShortKey),
            spotlight: \(spotlight),
            loading: \(loading),
            variant: .\(variant.rawValue),
            shadow: \(shadow),
            onSearch: { search(for: $0) }
        )
        """
    }
}

enum SpotlightCode {
    static func basic(size: Double) -> String {
        """
        import NoraUI

        RoundedRectangle(cornerRadius: 8)
            .fill(Color.themed { $0.content.layoutBackground })
            .strokeBorder(Color.themed { $0.content.border })
            .frame(height: 36)
            .spotlight(size: \(Int(size)))
        """
    }
}

enum ComboboxCode {
    static func basic(label: String, placeholder: String, disabled: Bool) -> String {
        """
        import NoraUI

        Combobox(
            value: $timezone,
            options: [
                ComboboxOption("America/Los_Angeles", label: "Pacific Time, Los Angeles"),
                ComboboxOption("Europe/London", label: "London"),
                ComboboxOption("Asia/Kolkata", label: "India Standard Time, Kolkata"),
                // …
            ],
            placeholder: "\(placeholder)",
            label: "\(label)",
            disabled: \(disabled)
        )
        """
    }
}

enum ColorPickerCode {
    static let triggers = """
    import NoraUI

    HStack(spacing: 24) {
        ColorPicker(value: $color, presets: presets)
        ColorPicker(value: $color, presets: presets, trigger: .field)
        ColorPicker(value: $color, presets: presets, trigger: .chip)
    }
    """

    static let sizes = """
    import NoraUI

    VStack(alignment: .leading, spacing: 16) {
        ForEach(ColorPickerTrigger.allCases, id: \\.self) { trigger in
            HStack(spacing: 16) {
                ForEach(InputSize.allCases, id: \\.self) { size in
                    ColorPicker(defaultValue: "#379d4a", size: size, trigger: trigger)
                }
            }
        }
    }
    """

    static let alpha = """
    import NoraUI

    HStack(spacing: 24) {
        ColorPicker(defaultValue: "#0072f5cc", alpha: true, defaultFormat: .rgb, trigger: .field)
        ColorPicker(defaultValue: "#f4416c80", alpha: true, defaultFormat: .hsl, trigger: .chip)
        ColorPicker(defaultValue: "", trigger: .field)
        ColorPicker(defaultValue: "")
        ColorPicker(defaultValue: "#ee9e0b", trigger: .field, disabled: true)
    }
    """
}

enum ColorSwatchesCode {
    static func basic(picker: Bool, swatches: Bool, gap: Double, shape: ColorSwatchesShape, size: Double) -> String {
        """
        import NoraUI

        ColorSwatches(
            colors: [
                ColorSwatchesItem("#00000000", title: "Default"),
                ColorSwatchesItem("red", fill: .hueRed, title: "Red"),
                ColorSwatchesItem("orange", fill: .hueOrange, title: "Orange"),
                // …
            ],
            enableColorPicker: \(picker),
            enableColorSwatches: \(swatches),
            shape: .\(shape.rawValue),
            size: \(Int(size)),
            gap: \(Int(gap)),
            onChange: { print($0 ?? "none") }
        )
        """
    }

    static let custom = """
    import NoraUI

    // Built-in
    ColorSwatches(colors: colors, value: $color, enableColorPicker: true)

    // Wrap the built-in picker
    ColorSwatches(colors: colors, value: $color, enableColorPicker: true) { context, picker in
        picker
        NoraUI.Text(context.value ?? "preset", type: .secondary, fontSize: 12, code: true)
    }

    // Replace it with an alpha picker
    ColorSwatches(colors: colors, value: $color, enableColorPicker: true) { context, _ in
        ColorPicker(value: .constant(context.value ?? ""), alpha: true, trigger: .field, onChangeComplete: context.onChange)
    }
    """
}

enum DatePickerCode {
    static func playground(picker: DatePickerMode, range: Bool, showTime: Bool, size: InputSize, variant: DatePickerVariant) -> String {
        """
        import NoraUI

        \(range ? "DateRangePicker" : "DatePicker")(
            picker: .\(picker.rawValue),
            size: .\(size.rawValue),
            variant: .\(variant.rawValue),
            showTime: \(showTime)
        )
        """
    }

    static let basic = """
    import NoraUI

    DatePicker(onChange: { date, text in print(text ?? "none") })
    DatePicker(picker: .week)
    DatePicker(picker: .month)
    DatePicker(picker: .quarter)
    DatePicker(picker: .year)
    """

    static let size = """
    import NoraUI

    DatePicker(size: .small)
    DatePicker()
    DatePicker(size: .large)

    // As wide as what it is in
    DateRangePicker(block: true)
    """

    static let placement = """
    import NoraUI

    DatePicker(placement: .topRight)
    """

    static let range = """
    import NoraUI

    @State private var range = DateRange()

    DateRangePicker(
        value: $range,
        onChange: { range, texts in print(texts.start, texts.end) },
        onCalendarChange: { range, texts, end in print("picked the \\(end)") }
    )
    DateRangePicker(showTime: true)
    DateRangePicker(picker: .month)
    """

    static let multiple = """
    import NoraUI

    @State private var dates: [Date] = []

    DatePicker(values: $dates, maxTagCount: .responsive)

    // Or kept by the picker
    DatePicker(values: nil, defaultValues: [.now], onChange: { dates, texts in print(texts) })
    """

    static let format = """
    import NoraUI

    DatePicker(format: "yyyy/MM/dd")

    // Writes the first, reads any of them
    DatePicker(format: ["dd/MM/yyyy", "dd/MM/yy", "dd-MM-yyyy"])

    // Writes as you like, and reads the pattern
    DatePicker(format: DatePickerFormat(parsing: ["yyyy-MM-dd"]) { date in
        date.formatted(date: .complete, time: .omitted)
    })
    """

    static let time = """
    import NoraUI

    DatePicker(showTime: true)
    DatePicker(format: "yyyy-MM-dd HH:mm", showTime: DatePickerTime(format: "HH:mm"))
    DatePicker(picker: .time)
    DatePicker(picker: .time, format: "h:mm a", showTime: DatePickerTime(use12Hours: true))
    DatePicker(picker: .time, showTime: DatePickerTime(hourStep: 2, minuteStep: 15, secondStep: 10))
    DatePicker(picker: .time, showTime: DatePickerTime(changeOnScroll: true))
    """

    static let clock = """
    import NoraUI

    DatePicker(picker: .time, format: "HH:mm", showTime: DatePickerTime(panel: .clock))
    DateRangePicker(format: "yyyy-MM-dd HH:mm", showTime: DatePickerTime(format: "HH:mm", panel: .clock))
    """

    static let limits = """
    import NoraUI

    DatePicker(minDate: first, maxDate: last)
    """

    static let disabled = """
    import NoraUI

    DatePicker(
        disabledDate: { date, info in date < .now },
        showTime: true,
        disabledTime: { date in DisabledTimes(hours: Array(0 ..< 9)) }
    )

    // The end is never before the start on the same day
    DateRangePicker(
        showTime: DatePickerTime(format: "HH:mm"),
        disabledTime: { date, end, from in
            guard end == .end, let from, Calendar.current.isDate(date, inSameDayAs: from) else { return DisabledTimes() }
            return DisabledTimes(hours: Array(0 ..< Calendar.current.component(.hour, from: from)))
        }
    )
    """

    static let allowEmpty = """
    import NoraUI

    DateRangePicker(placeholder: DateEnds("Start date", "Till Now"), allowEmpty: DateEnds(false, true))
    """

    static let presets = """
    import NoraUI

    DatePicker(presets: [DatePreset("Yesterday", .now.addingTimeInterval(-86400))])
    DateRangePicker(presets: [
        DateRangePreset("Last 7 Days", DateRange(.now.addingTimeInterval(-7 * 86400), .now)),
    ])
    """

    static let footer = """
    import NoraUI

    DatePicker(showNow: true)

    DatePicker(value: $expires, placeholder: "Expiry date", minDate: .now)
        .extraFooter { mode in
            NoraUI.Button("Never expires", size: .small) { expires = nil }
        }
    """

    static let panelRender = """
    import NoraUI

    DatePicker().panelRender { panel in
        VStack(alignment: .leading, spacing: 4) {
            NoraUI.Text("Pick a due date", strong: true).padding(12)
            panel
        }
    }
    """

    static let cellRender = """
    import NoraUI

    DatePicker().cellRender { cell in
        guard cell.panel == .date, let date = cell.date, Calendar.current.component(.day, from: date) == 1 else { return nil }
        return cell.origin.overlay(Circle().strokeBorder(.tint))
    }
    """

    static let panel = """
    import NoraUI

    DatePicker().panel(.date) { context in
        NoraUI.Button("Tomorrow") { context.onSelect(.now.addingTimeInterval(86400)) }
    }

    DatePicker(needConfirm: true).okButton { disabled, confirm in
        NoraUI.Button("OK ✓", variant: .dashed, size: .small, disabled: disabled, action: confirm)
    }
    """

    static let locale = """
    import NoraUI

    let chinese = DatePickerLocale(
        identifier: "zh_CN", firstWeekday: 2, minimumDaysInFirstWeek: 4,
        yearFormat: "yyyy年", monthBeforeYear: false,
        today: "今天", now: "此刻", ok: "确定",
        placeholders: [.date: "请选择日期"]
    )

    DatePicker(locale: chinese)
    """

    static let fullWidth = """
    import NoraUI

    DateRangePicker(block: true)
    """

    static let nested = """
    import NoraUI

    Popover(trigger: .click, placement: .bottom) {
        DatePicker()
    } label: {
        NoraUI.Button("Open Popover")
    }
    """

    static let mode = """
    import NoraUI

    @State private var mode = DatePanelMode.month

    DatePicker(mode: $mode)
    """

    static let controlled = """
    import NoraUI

    @State private var open = false
    @State private var page = Date.now

    DatePicker(inputReadOnly: true, pickerValue: $page, open: $open)
    """
}

enum CollapsibleCode {
    static let basic = """
    import NoraUI

    @State private var open = true

    NoraUI.Button(open ? "Collapse" : "Expand") { open.toggle() }
    Collapsible(open: open) {
        SwiftUI.Text("Height animates open and closed; content fades and slides with it.")
    }
    """
}

enum AccordionCode {
    static let basic = """
    import NoraUI

    Accordion(
        items: [
            AccordionItemType(key: "advanced", title: "Advanced options", content: "…"),
            AccordionItemType(key: "publish", title: "Publish settings") {
                SwiftUI.Text("…")
            } action: {
                ActionIcon(icon: .pencilEdit02, title: "Edit", size: .small)
                DropdownMenu(items: [DropdownMenuItem(key: "archive", label: "Archive")]) {
                    ActionIcon(icon: .moreHorizontal, title: "More", size: .small)
                }
            },
            AccordionItemType(key: "danger", title: "Danger zone", content: "…", disabled: true),
        ],
        defaultValue: ["advanced"]
    )
    """

    static let filled = """
    import NoraUI

    Accordion(items: items, defaultValue: ["active"], variant: .filled, gap: 8)
    """

    static let outlined = """
    import NoraUI

    Accordion(items: items, defaultValue: ["what"], variant: .outlined, multiple: false)
    Accordion(items: items, defaultValue: ["what"], variant: .outlined, indicatorPlacement: .end)
    """

    static let inline = """
    import NoraUI

    Accordion(items: items, defaultValue: ["today", "yesterday"], indicatorPlacement: .inline, gap: 4)
    """

    static let defaultOpen = """
    import NoraUI

    @State private var mount = 0

    NoraUI.Button("Remount", size: .small) { mount += 1 }
    Accordion(items: items, defaultValue: ["rating", "context"], indicatorPlacement: .inline, gap: 8)
        .id(mount)
    """

    static let atoms = """
    import NoraUI

    AccordionRoot(defaultValue: ["a"]) {
        AccordionItem(value: "a") {
            AccordionHeader {
                AccordionTrigger { SwiftUI.Text("Composed with atoms") }
            }
            AccordionPanel { SwiftUI.Text("…") }
        }
        AccordionItem(value: "b") {
            AccordionHeader {
                AccordionTrigger(hideIndicator: true) { SwiftUI.Text("No indicator on this one") }
            }
            AccordionPanel(hideIndicator: true) { SwiftUI.Text("…") }
        }
    }
    """
}

enum AgendaCode {
    static let basic = """
    import NoraUI

    Agenda("This week", days: [
        AgendaDay("2026-10-15", label: "Today", events: [
            AgendaEvent("Design review: billing page", time: "9:30 AM", location: "Room 4B"),
            AgendaEvent("Lunch with Priya", time: "1:00 PM", location: "Tartine, Mission St", tone: .positive),
            AgendaEvent("Incident retro", time: "4:30 PM", location: "Zoom", tone: .warning),
        ]),
        AgendaDay("2026-10-16", events: [
            AgendaEvent("Q4 planning", time: "10:00 AM", location: "Main conference room", tone: .info),
            AgendaEvent("1:1 with Leo", time: "3:00 PM"),
        ]),
        AgendaDay("2026-10-17"),
    ])
    """
}

enum AnimatedNumberCode {
    static let basic = """
    import NoraUI

    @State private var tokens = 12480

    AnimatedNumber(tokens)
        .font(.system(size: 28, weight: .bold).monospacedDigit())

    AnimatedNumber(tokens * 3, duration: .milliseconds(800)) {
        String(format: "$%.4f", $0 / 1_000_000)
    }

    NoraUI.Button("Add 1,536", size: .small) { tokens += 1536 }
    NoraUI.Button("Reset", size: .small) { tokens = 0 }
    """
}

enum CarouselCode {
    static let basic = """
    import NoraUI

    @State private var handle = CarouselHandle()
    @State private var index = 0

    Carousel(
        samples, autoplay: .seconds(4), arrows: true, adaptiveHeight: true, handle: handle,
        onIndexChange: { index = $0 }
    ) { sample in
        SampleCard(sample)
    }

    NoraUI.Button("Prev") { handle.prev() }
    NoraUI.Button("Next") { handle.next() }
    NoraUI.Text("Slide \\(index + 1)")
    """

    static let scroll = """
    import NoraUI

    @State private var index = 0

    Carousel(releases, layout: .scroll, index: $index, snap: .proximity) { release in
        ReleaseCard(release).frame(width: 180)
    }
    """

    static let arrows = """
    import NoraUI

    Carousel(samples, loop: false, arrows: true) { SampleCard($0) }
        .arrowRender { arrow in
            NoraUI.Button(
                arrow.direction == .prev ? "Back" : "Next", size: .small,
                disabled: arrow.disabled, action: arrow.action
            )
            .accessibilityLabel(arrow.label)
        }
    """
}

enum DescriptionsCode {
    static let basic = """
    import NoraUI

    Descriptions(
        items: [
            DescriptionsItem("Words", value: "3,482"),
            DescriptionsItem("Crawler", value: "jina"),
            DescriptionsItem("Chars", value: "18,904"),
            DescriptionsItem("Lines", value: "1–212"),
        ],
        column: 2
    )

    Descriptions(
        "Basic info",
        items: [
            DescriptionsItem("File name", value: "quarterly-report.pdf"),
            DescriptionsItem("Size", value: "2.4 MB"),
            DescriptionsItem("Uploaded", value: "2026-09-24 14:03"),
        ],
        colon: false, labelWidth: 120
    ) {
        ActionIcon(icon: .download01, title: "Download")
    }

    Descriptions(
        items: [
            DescriptionsItem("Name", value: "GitHub Token"),
            DescriptionsItem("Key", value: "ghp_••••••••3kQ"),
            DescriptionsItem("Type", value: "OAuth"),
        ],
        bordered: true
    )
    """

    static let span = """
    import NoraUI

    Descriptions(
        "Order",
        items: [
            DescriptionsItem("Number", value: "#10482"),
            DescriptionsItem("Status") { Tag("Paid", color: .green, size: .small) },
            DescriptionsItem("Address", value: "1 Market Street, Suite 300…", span: 2),
            DescriptionsItem("Total", value: "$236.40", hint: "Incl. tax"),
            DescriptionsItem("Placed", value: "2026-09-24 14:03", hint: "UTC+8"),
        ],
        column: 2, bordered: true, colon: false
    )
    """
}

enum QRCodeCode {
    static let basic = """
    import NoraUI

    @State private var isExpired = true

    QRCode("https://github.com/nora-release")

    QRCode("https://github.com/nora-release") {
        Avatar("Nora", size: 36, shape: .circle)
    }

    QRCode("https://github.com/nora-release", status: .loading)

    QRCode(
        "https://github.com/nora-release", status: isExpired ? .expired : .active,
        onRefresh: { isExpired = false }
    )
    """
}

enum SkeletonCode {
    static func playground(motion: String, height: CGFloat, radius: CGFloat, width: CGFloat) -> String {
        """
        import NoraUI

        Skeleton(
            width: .fraction(\(width.formatted())), height: \(Int(height)),
            radius: \(Int(radius)), animated: \(motion)
        )
        """
    }

    static let text = """
    import NoraUI

    NoraUI.Text("Title", fontSize: 20, weight: .bold)
    SkeletonText(fontSize: 20, width: .fraction(0.4))

    NoraUI.Text("Paragraph")
    SkeletonText(rows: 3)
    SkeletonText(rows: 3, width: .fraction(1), .fraction(0.8), .fraction(0.6))
    """

    static let avatar = """
    import NoraUI

    HStack(alignment: .bottom, spacing: 16) {
        Avatar(title: "Nora", size: 40, shape: .circle)
        SkeletonAvatar(size: 40, shape: .circle)
        Avatar(title: "Nora", size: 64)
        SkeletonAvatar(size: 64)
    }
    """

    static let composed = """
    import NoraUI

    HStack(alignment: .top, spacing: 16) {
        SkeletonAvatar(size: 48, shape: .circle)
        VStack(alignment: .leading, spacing: 12) {
            SkeletonText(fontSize: 16, width: .fraction(0.3))
            SkeletonText(rows: 3)
            Skeleton(height: 120, radius: 8)
        }
    }
    """

    static let types = """
    import NoraUI

    Skeleton(type: .text)
    Skeleton(type: .card)
    Skeleton(type: .chart)
    """
}

enum SnippetCode {
    static func playground(
        code: String, prefix: String, language: String, variant: HighlighterVariant,
        copyable: Bool, shadow: Bool, spotlight: Bool
    ) -> String {
        """
        import NoraUI

        Snippet(
            \(code.debugDescription), prefix: \(prefix.debugDescription), language: \(language.debugDescription),
            copyable: \(copyable), variant: .\(variant.rawValue), shadow: \(shadow), spotlight: \(spotlight)
        )
        """
    }
}

enum SortableListCode {
    static func playground(gap: CGFloat, variant: BlockVariant, customOverlay: Bool) -> String {
        """
        import NoraUI

        @State private var items: [Entry]

        SortableList($items, gap: \(Int(gap))) { item in
            SortableItem(variant: .\(variant.rawValue)) {
                SortableDragHandle()
                NoraUI.Text(item.name)
            }
        }
        """ + (customOverlay ? "\n.renderOverlay { item in\n    Ticket(name: item.name)\n}" : "")
    }

    static let scroll = """
    import NoraUI

    ScrollArea {
        SortableList($items, gap: 4) { item in
            SortableItem(variant: .filled) {
                SortableDragHandle()
                NoraUI.Text(item.name)
            }
        }
    }
    .frame(height: 240)
    """
}

enum EmptyCode {
    static func playground(
        title: String, description: String, cover: String?, type: EmptyType, variant: EmptyVariant, showAction: Bool
    ) -> String {
        """
        import NoraUI

        Empty(
            \(title.debugDescription),
            description: \(description.debugDescription),\(cover.map { "\n    \($0)," } ?? "")
            type: .\(type.rawValue), variant: .\(variant.rawValue)
        )
        """ + (showAction ? " {\n    NoraUI.Button(\"Create Item\", variant: .primary) { create() }\n}" : "")
    }

    static let icon = """
    import NoraUI

    Empty("No Data", description: "There is no data to display", icon: .inbox)
    """

    static let emoji = """
    import NoraUI

    Empty(description: "You have no messages yet", emoji: "📭")
    """

    static let action = """
    import NoraUI

    Empty("No Items", description: "Create your first item to get started") {
        NoraUI.Button("Create Item", variant: .primary) { create() }
    }
    """

    static let dashed = """
    import NoraUI

    Empty(
        "No skills yet",
        description: "Drop a .skill file or create one from a template.",
        variant: .dashed, onClick: { create() }
    )
    """

    static let page = """
    import NoraUI

    Empty(
        "No files in this project",
        description: "Upload documents, images or code and they'll be indexed for the agent automatically.",
        icon: .folderOpen, type: .page
    ) {
        NoraUI.Button("Upload files", variant: .primary) { upload() }
        NoraUI.Button("Connect a folder") { connect() }
    }
    """
}

enum TreeCode {
    static let data = """
    let files: [TreeDataNode] = [
        .init("src", children: [
            .init("Tree", key: "src/Tree", children: [.init("Tree.tsx"), .init("utils.ts")]),
            .init("index.ts"),
        ]),
        .init("docs", disabled: true, children: [.init("home", key: "docs/home")]),
        .init("package.json"),
    ]
    """

    static func playground(blockNode: Bool, showIcon: Bool, disabled: Bool, size: TreeSize) -> String {
        """
        import NoraUI

        \(data)

        Tree(
            files, defaultExpanded: ["src"], defaultSelected: ["src/Tree"],
            options: .init(blockNode: \(blockNode), showIcon: \(showIcon), size: .\(size.rawValue), disabled: \(disabled))
        )
        """
    }

    static let lines = """
    import NoraUI

    Tree(tasks, defaultExpandAll: true, options: .init(blockNode: true, showLine: true, size: .large)) { task in
        HStack(spacing: 8) {
            NoraUI.Text(task.key, type: .secondary, fontSize: 12)
            NoraUI.Text(task.title, fontSize: 13, ellipsis: true)
        }
    }
    """

    static func checkable(strictly: Bool) -> String {
        """
        import NoraUI

        @State private var checked = ["src/Tree"]

        Tree(files, checked: $checked, defaultExpandAll: true, options: .init(checkable: true, checkStrictly: \(strictly)))
        """
    }

    static let multiple = """
    import NoraUI

    @State private var picked: [String] = []

    Tree(files, selected: $picked, defaultExpandAll: true, options: .init(blockNode: true, multiple: true))
    """
}

enum TableCode {
    static func playground(variant: TableVariant, size: TableSize) -> String {
        """
        import NoraUI

        NoraUI.Table(
            usage,
            columns: [
                .init("Model", value: \\.model, width: 200).sorter(by: \\.model),
                .init("Provider", width: 140) { Tag($0.provider) }
                    .filters([.init("OpenAI"), .init("Google")]) { value, row in row.provider == value },
                .init("Calls", value: { $0.calls.formatted() }, width: 120, align: .trailing).sorter(by: \\.calls),
                .init("Spend", value: \\.spend, width: 120, align: .trailing)
                    .sorter(by: \\.spend, initial: .descend, directions: [.descend, .ascend]),
                .init("Description", value: \\.description),
            ],
            variant: .\(variant.rawValue), size: .\(size.rawValue),
            pagination: .init { total, range in "\\(range.0)-\\(range.1) of \\(total) items" }
        )
        """
    }

    static let basic = """
    import NoraUI

    NoraUI.Table(people, columns: [
        .init("Name", value: \\.name),
        .init("Age", value: \\.age),
        .init("Address", value: \\.address),
        .init("Tags") { person in
            HStack(spacing: 8) {
                ForEach(person.tags, id: \\.self) { Tag($0.uppercased()) }
            }
        },
        .init("Action", align: .trailing) { _ in
            ActionIcon(icon: .delete02, title: "Delete", variant: .filled, size: .small, danger: true)
        },
    ])
    """

    static func selection(type: TableSelectionType) -> String {
        """
        import NoraUI

        @State private var selected: [String] = []

        NoraUI.Table(
            people, columns: columns,
            selection: .init(
                $selected, type: .\(type.rawValue),
                items: [.all, .invert, .none, .custom("Select none of these") { ids in selected.removeAll(where: ids.contains) }],
                isDisabled: { $0.name == "Disabled User" }
            )
        )
        """
    }

    static func filter(mode: TableFilterMode) -> String {
        """
        import NoraUI

        NoraUI.Table(
            scores,
            columns: [
                .init("Name", value: \\.name)
                    .sorter(by: \\.name.count, multiple: 3, directions: [.descend])
                    .filters(
                        [.init("Joe"), .init("Jim / Joe colors", value: "colors", children: [.init("Green"), .init("Black")])],
                        mode: .\(mode.rawValue), search: true
                    ) { value, row in row.name.contains(value) },
                .init("Math", value: \\.math).sorter(by: \\.math, multiple: 2, initial: .descend),
                .init("English", value: \\.english).sorter(by: \\.english, multiple: 1),
            ],
            pagination: nil
        ) { query, action in
            print(action, query.sorts, query.filters)
        }
        """
    }

    static let reset = """
    import NoraUI

    @State private var query = TableQuery()

    NoraUI.Button("Sort age") { query.sorts = [.init("Age", .descend)] }
    NoraUI.Button("Clear filters") { query.filters = [:] }
    NoraUI.Button("Clear filters and sorters") { query = .init() }

    NoraUI.Table(people, columns: columns, query: $query, pagination: nil)
    """

    static let panel = """
    import NoraUI

    TableColumnType<Person>("Name", value: \\.name)
        .filterPanel(icon: .search01, matches: { value, row in row.name.localizedCaseInsensitiveContains(value) }) { draft in
            VStack(alignment: .leading, spacing: 8) {
                Input(
                    value: Binding { draft.keys.first ?? "" } set: { draft.keys = $0.isEmpty ? [] : [$0] },
                    placeholder: "Search name", onPressEnter: { draft.confirm() }
                )
                HStack(spacing: 8) {
                    NoraUI.Button("Search", variant: .primary, size: .small) { draft.confirm() }
                    NoraUI.Button("Reset", size: .small) { draft.clear(confirms: true) }
                }
            }
            .padding(8)
        }
    """

    static let server = """
    import NoraUI

    @State private var query = TableQuery()
    @State private var rows: [User] = []
    @State private var total = 0
    @State private var loading = true

    NoraUI.Table(
        rows,
        columns: [
            .init("Name", key: "name", value: \\.name).sorter(),
            .init("Gender", key: "gender", value: \\.gender)
                .filters([.init("Male", value: "male"), .init("Female", value: "female")]),
            .init("Email", key: "email", value: \\.email).sorter(),
        ],
        query: $query, pagination: .init(total: total), scroll: .init(y: 360), loading: loading
    )
    .task(id: query) {
        loading = true
        guard let page = try? await fetch(query) else { return }
        (rows, total, loading) = (page.rows, page.total, false)
    }
    """

    static let expand = """
    import NoraUI

    NoraUI.Table(
        people,
        columns: [.init("Name", value: \\.name), .expand, .init("Age", value: \\.age)],
        pagination: nil,
        expandable: .init(isExpandable: { $0.name != "Not Expandable" }) { person in
            SwiftUI.Text("My name is \\(person.name), I am \\(person.age) years old.")
        }
    )
    """

    static func tree(strictly: Bool) -> String {
        """
        import NoraUI

        NoraUI.Table(
            people, columns: columns,
            selection: .init(checkStrictly: \(strictly)),
            expandable: .init(children: \\.children, initial: ["1"])
        )
        """
    }

    static func pinned(variant: TableVariant) -> String {
        """
        import NoraUI

        NoraUI.Table(
            people,
            columns: [
                .init("Full Name", value: \\.name, width: 130, fixed: .start),
                .init("Address", value: \\.address, width: 300),
                .init("Action", width: 80, align: .trailing, fixed: .end) { _ in
                    ActionIcon(icon: .moreHorizontal, variant: .filled, size: .small)
                },
            ],
            variant: .\(variant.rawValue), pagination: nil, scroll: .init(x: 1500)
        )
        """
    }

    static let loading = """
    import NoraUI

    NoraUI.Table(rows, columns: columns, pagination: nil, scroll: .init(x: 1600), loading: rows.isEmpty, loadingTip: "Loading")
    """

    static let surfaces = """
    import NoraUI

    NoraUI.Table(
        usage, columns: columns, variant: .filled, pagination: nil,
        selection: .init(initial: [1, 2]), scroll: .init(x: 1400, y: 240)
    )
    .summary(fixed: .bottom) { rows in
        [.init([.init("Total", columns: 2), .init(columns: 6), .init("$\\(rows.map(\\.spend).reduce(0, +))", align: .trailing)])]
    }
    """

    static let merging = """
    import NoraUI

    NoraUI.Table(
        rows,
        columns: [
            .init("Provider", value: \\.provider).span { _, index in .init(rows: index % 3 == 0 ? 3 : 0) },
            .init("Usage", value: \\.tokens, headerSpan: 2),
            .init("Bar", headerSpan: 0) { row in Capsule().frame(width: row.bar, height: 6) },
        ],
        variant: .outlined, pagination: nil
    )
    """

    static let grouping = """
    import NoraUI

    NoraUI.Table(
        people,
        columns: [
            .init("Name", value: \\.name, width: 130, fixed: .start),
            .init("Other", children: [
                .init("Age", value: \\.age, width: 110).sorter(by: \\.age),
                .init("Address", children: [
                    .init("Street", value: \\.street, width: 150),
                    .init("Building", value: \\.building, width: 100),
                ]),
            ]),
        ],
        variant: .outlined, size: .small, scroll: .init(x: 1100, y: 240)
    )
    """

    static let edit = """
    import NoraUI

    @State private var draft: Person?

    NoraUI.Table(
        people,
        columns: [
            .init("Name", width: .percent(25)) { person in
                if draft?.id == person.id {
                    Input(value: Binding { draft?.name ?? "" } set: { draft?.name = $0 })
                } else {
                    SwiftUI.Text(person.name)
                }
            },
            .init("Action", align: .trailing) { person in
                ActionIcon(icon: .pencilEdit02, title: "Edit", variant: .filled, size: .small, disabled: draft != nil) { draft = person }
            },
        ],
        variant: .outlined
    ) { _, action in if action == .paginate { draft = nil } }
    """

    static let columnDrag = """
    import NoraUI

    @State private var order = ["Name", "Age", "Address"]

    NoraUI.Table(people, columns: order.map(column), pagination: nil)
        .onReorderColumns { order = $0 }
    """

    static let rowDrag = """
    import NoraUI

    NoraUI.Table(people, columns: [
        .init("", key: "sort", width: 64, align: .center) { _ in TableDragHandle() },
        .init("Name", value: \\.name),
    ])
    .onReorder { people = $0 }
    """

    static let ellipsis = """
    import NoraUI

    NoraUI.Table(
        people,
        columns: [
            .init("Name", value: \\.name),
            .init("Long Column", value: \\.address, ellipsis: true),
            .init("Another", ellipsis: .init(showTitle: false)) { person in
                Tooltip(person.address, placement: .topLeft) { SwiftUI.Text(person.address) }
            },
        ],
        pagination: nil
    )
    """

    static let summary = """
    import NoraUI

    NoraUI.Table(loans, columns: columns, variant: .outlined, pagination: nil)
        .summary { rows in
            let borrow = rows.map(\\.borrow).reduce(0, +)
            let repayment = rows.map(\\.repayment).reduce(0, +)
            return [
                .init([.init("Total"), .init("\\(borrow)"), .init("\\(repayment)")]),
                .init([.init("Balance"), .init("\\(borrow - repayment)", columns: 2, align: .center)]),
            ]
        }
    """

    static let virtual = """
    import NoraUI

    @State private var proxy = TableProxy()

    NoraUI.Button("Go to 5000") { proxy.scrollTo(id: 5000, align: .start) }

    NoraUI.Table(
        records, columns: columns, variant: .outlined, pagination: nil,
        scroll: .init(x: 2000, y: 400), virtual: true, proxy: proxy
    )
    """

    static let sticky = """
    import NoraUI

    ScrollView {
        NoraUI.Table(people, columns: columns, pagination: nil, sticky: true)
            .summary(fixed: .bottom) { rows in [.init([.init("\\(rows.count) people", columns: 5)])] }
    }
    .frame(height: 400)
    """

    static let bar = """
    import NoraUI

    NoraUI.Table(
        usage, columns: columns, variant: .outlined, size: .small,
        pagination: .init(pageSize: 5, variant: .compact), title: "Models", titleBar: true, searchable: true
    )
    .rowMenu { row in
        [.init(key: "delete", label: "Delete", icon: .delete02, danger: true) { delete(row) }]
    }
    """
}

enum MathFormulaCode {
    static let mean = #"\bar{x} = \frac{1}{n} \sum_{i=1}^{n} x_i"#

    static let usage = """
    import NoraUI

    MathFormula(#"\(mean)"#, block: true)

    SwiftUI.Text("Energy and mass: \\(MathFormula("E = mc^2").inlineText), inline with the text.")
    """

    static func playground(value: String, block: Bool, displayMargin: Bool) -> String {
        var arguments = ["#\"\(value)\"#"]
        if block { arguments.append("block: true") }
        if !displayMargin { arguments.append("displayMargin: false") }
        return """
        import NoraUI

        MathFormula(\(arguments.joined(separator: ", ")))
        """
    }
}

enum CodeDiffCode {
    static func playground(
        isPatch: Bool, fileName: String, language: String, viewMode: DiffViewMode, variant: HighlighterVariant,
        showHeader: Bool, fullFeatured: Bool, defaultExpand: Bool
    ) -> String {
        var arguments = isPatch ? ["patch"] : ["oldContent: old", "newContent: new"]
        if !fileName.isEmpty { arguments.append("fileName: \"\(fileName)\"") }
        if !language.isEmpty { arguments.append("language: \"\(language)\"") }
        if viewMode != .split { arguments.append("viewMode: .\(viewMode)") }
        if variant != .filled { arguments.append("variant: .\(variant)") }
        if !showHeader { arguments.append("showHeader: false") }
        if !fullFeatured { arguments.append("fullFeatured: false") }
        if !defaultExpand { arguments.append("defaultExpand: false") }
        return """
        import NoraUI

        \(isPatch ? "PatchDiff" : "CodeDiff")(
            \(arguments.joined(separator: ",\n    "))
        )
        """
    }

    static let unified = """
    import NoraUI

    CodeDiff(oldContent: old, newContent: new, fileName: "App.tsx", language: "tsx", viewMode: .unified)
    """

    static let actions = """
    import NoraUI

    CodeDiff(oldContent: old, newContent: new, fileName: "api.ts", language: "typescript") { context in
        ActionIcon(icon: .undo02, title: "Restore", size: .small) {
            restore(context.oldContent)
        }
    }
    """

    static let patch = """
    import NoraUI

    PatchDiff(patch, language: "typescript")
    """

    static let variants = """
    import NoraUI

    CodeDiff(oldContent: old, newContent: new, fileName: "filled.ts", variant: .filled)
    CodeDiff(oldContent: old, newContent: new, fileName: "outlined.ts", variant: .outlined)
    CodeDiff(oldContent: old, newContent: new, fileName: "borderless.ts", variant: .borderless)
    """

    static let unmodified = """
    import NoraUI

    CodeDiff(oldContent: old, newContent: new, fileName: "list.swift")
    """
}

enum MarkdownCode {
    static func usage(source: String, arguments: [String]) -> String {
        """
        import NoraUI

        let source = #\"\"\"
        \(source)
        \"\"\"#

        Markdown(\(arguments.joined(separator: ", ")))
        """
    }

    static let streaming = """
    import NoraUI

    // Add to text as the reply arrives, and turn animated off once it is whole.
    Markdown(text, variant: .chat, animated: isStreaming)
    """
}

enum MermaidCode {
    static func usage(copyable: Bool, shadow: Bool, showLanguage: Bool, variant: HighlighterVariant, fullFeatured: Bool) -> String {
        """
        import NoraUI

        Mermaid(
            source,
            copyable: \(copyable),
            showLanguage: \(showLanguage),
            variant: .\(variant.rawValue),
            shadow: \(shadow)\(fullFeatured ? ",\n    fullFeatured: true" : "")
        )
        """
    }

    static func diagram(_ source: String) -> String {
        """
        import NoraUI

        Mermaid(#\"\"\"
        \(source)
        \"\"\"#)
        """
    }

    static let actionsRender = """
    import NoraUI

    Mermaid(source, fullFeatured: true) { context in
        context.originalNode
        ActionIcon(icon: .alertCircle, size: context.actionIconSize) {
            print(context.content)
        }
    }
    """

    static let streaming = """
    import NoraUI

    // Add to source as the reply arrives, and turn animated off once it is whole.
    Mermaid(source, animated: isStreaming)
    """
}

enum DraggablePanelCode {
    static func `default`(
        placement: DraggablePanelPlacement, mode: DraggablePanelMode, min: Double?, defaultExpand: Bool, expandable: Bool,
        showBorder: Bool, showHandleWhenCollapsed: Bool
    ) -> String {
        var parameters = ["placement: .\(placement.rawValue)"]
        if mode != .fixed { parameters.append("mode: .\(mode.rawValue)") }
        if let min { parameters.append("min: \(Int(min))") }
        if !defaultExpand { parameters.append("defaultExpand: false") }
        if !expandable { parameters.append("expandable: false") }
        if !showBorder { parameters.append("showBorder: false") }
        if showHandleWhenCollapsed { parameters.append("showHandleWhenCollapsed: true") }
        let panel = """
            DraggablePanel(\(parameters.joined(separator: ", "))) {
                Text("Draggable Panel").padding(24)
            }
        """
        let content = """
            Text("Content")
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        """
        let stack = placement == .top || placement == .bottom ? "VStack" : "HStack"
        let views = placement == .left || placement == .top ? [panel, content] : [content, panel]
        return "import UI\n\n\(stack)(spacing: 0) {\n\(views.joined(separator: "\n"))\n}"
    }

    static let collapse = """
    import NoraUI

    @State private var expand = true

    HStack(spacing: 0) {
        DraggablePanel(
            defaultSize: 300,
            placement: .left,
            min: 180,
            expand: $expand,
            collapseThreshold: 240,
            showHandleWhenCollapsed: true
        ) {
            Text("Drag to Collapse").padding(24)
        }
        Text("Panel is \\(expand ? "expanded" : "collapsed")")
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    """

    static let keyboard = """
    import NoraUI

    @State private var width: CGFloat = 320

    HStack(spacing: 0) {
        DraggablePanel(size: $width, defaultSize: 320, placement: .left, min: 200, max: 520) {
            Text("Keyboard Resize").padding(24)
        }
        Text("Width: \\(Int(width))")
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    """

    static let composition = """
    import NoraUI

    HStack(spacing: 0) {
        DraggablePanel(defaultSize: 320, placement: .left, min: 220, max: 520) {
            VStack(spacing: 0) {
                DraggablePanelHeader("Panel")
                DraggablePanelBody { Text("Composed from its parts.") }
                DraggablePanelFooter { Text("Footer") }
            }
        }
        Text("Content")
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    """
}
