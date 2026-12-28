import SwiftUI
import ThemeKit
import NoraUI

/// Tooltip, laid out as LobeHub UI documents it: the default demo, a group sharing one card,
/// a group's shared props, and a hotkey, then the parameters.
struct TooltipExample: View {
    @State private var arrow = false
    @State private var hotkey = TooltipHotkeyChoice.modK
    @State private var title = TooltipTitleChoice.example
    @State private var placement = TooltipPlacement.top

    var body: some View {
        ExamplePage(
            title: "Tooltip",
            summary: "Extra information about an element, shown while the pointer rests on it."
        ) {
            ExampleBlock(title: "Default", code: TooltipCode.default(arrow: arrow, hotkey: hotkey.value, title: title.text, placement: placement)) {
                ExampleControl(name: "arrow", value: $arrow)
                ExampleControl(name: "hotkey", values: TooltipHotkeyChoice.allCases, label: \.label, value: $hotkey)
                ExampleControl(name: "title", values: TooltipTitleChoice.allCases, label: \.text, value: $title)
                ExampleControl(name: "placement", values: TooltipPlacement.allCases, value: $placement)
            } content: {
                Tooltip(title.text, arrow: arrow, placement: placement, hotkey: hotkey.value) {
                    NoraUI.Button("Tooltip", variant: .primary) {}
                }
                .frame(maxWidth: .infinity, minHeight: 80)
            }
            ExampleBlock(
                title: "Tooltip Group (Singleton)",
                note: "Tooltips in a TooltipGroup share one card: once one is up, the next opens at once and the card glides to it.",
                code: TooltipCode.group
            ) {
                TooltipGroup {
                    HStack(spacing: 12) {
                        Tooltip("The Tooltip component is used to provide additional information to the user when they hover over a specific element.", closeDelay: 10_000_000) {
                            NoraUI.Button("First", variant: .primary) {}
                        }
                        Tooltip(Self.longText) {
                            NoraUI.Button("Second") {}
                        }
                        Tooltip("With arrow", arrow: true, placement: .bottom) {
                            NoraUI.Button("Arrow") {}
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 80)
            }
            ExampleBlock(title: "Tooltip Group Shared Props", code: TooltipCode.groupShared) {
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
                .frame(maxWidth: .infinity, minHeight: 80)
            }
            ExampleBlock(
                title: "Hotkey Support",
                note: "Given a hotkey, the tooltip shows its keys after the title.",
                code: TooltipCode.hotkey
            ) {
                Tooltip("Search", hotkey: "mod+k") {
                    NoraUI.Button("Search") {}
                }
                .frame(maxWidth: .infinity, minHeight: 80)
            }
            TooltipAPIs()
        }
    }

    static let longText = "Wrap multiple tooltips in TooltipGroup to share a single floating instance. When you hover different triggers, the tooltip only updates the anchor and content, so it glides from one to the next."
}

enum TooltipHotkeyChoice: String, CaseIterable {
    case modK
    case modShiftP
    case none

    var value: String? {
        switch self {
        case .modK: "mod+k"
        case .modShiftP: "mod+shift+p"
        case .none: nil
        }
    }

    var label: String { value ?? "none" }
}

enum TooltipTitleChoice: String, CaseIterable {
    case example
    case long

    var text: String {
        switch self {
        case .example: "Example tooltip"
        case .long: "A longer tooltip wraps once it is wider than 320 points, as LobeHub UI's does."
        }
    }
}

/// Tooltip's and TooltipGroup's parameters, as LobeHub UI's documentation lists them.
private struct TooltipAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Tooltip") { APITable(rows: Self.tooltip) }
            section("TooltipGroup", note: "Tooltips inside share one card and take these unless they set their own.") {
                APITable(rows: Self.group)
            }
            section("View.tooltip", note: "The shorter way to give a view a tooltip that only says something.") {
                APITable(rows: Self.modifier)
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

    static let tooltip: [APITable.Row] = [
        .init(property: "title", description: "Tooltip content: a string, or a view", type: "String | @ViewBuilder () -> some View", defaultValue: "-"),
        .init(property: "trigger", description: "The view the tooltip is about", type: "@ViewBuilder () -> Trigger", defaultValue: "-"),
        .init(property: "arrow", description: "Whether the tooltip has an arrow pointer", type: "Bool?", defaultValue: "false"),
        .init(property: "placement", description: "Where it sits; it flips to the other side when it does not fit", type: "TooltipPlacement?", defaultValue: ".top"),
        .init(property: "hotkey", description: "A shortcut shown after the title, such as mod+k", type: "String?", defaultValue: "-"),
        .init(property: "openDelay", description: "Milliseconds before it opens on hover", type: "Int?", defaultValue: "400"),
        .init(property: "closeDelay", description: "Milliseconds before it closes on hover out", type: "Int?", defaultValue: "100"),
        .init(property: "disabled", description: "Disable tooltip behavior", type: "Bool?", defaultValue: "false"),
        .init(property: "open", description: "Controlled open state", type: "Binding<Bool>?", defaultValue: "-"),
        .init(property: "defaultOpen", description: "Open as soon as it appears", type: "Bool", defaultValue: "false"),
        .init(property: "standalone", description: "Render on its own even inside a TooltipGroup", type: "Bool", defaultValue: "false"),
        .init(property: "onOpenChange", description: "Called when it opens or closes", type: "(Bool) -> Void", defaultValue: "-"),
    ]

    static let group: [APITable.Row] = [
        .init(property: "content", description: "Tooltip subtree that shares a single tooltip card", type: "@ViewBuilder () -> Content", defaultValue: "-"),
        .init(property: "arrow", description: "Shared arrow", type: "Bool?", defaultValue: "-"),
        .init(property: "placement", description: "Shared placement", type: "TooltipPlacement?", defaultValue: "-"),
        .init(property: "hotkey", description: "Shared hotkey", type: "String?", defaultValue: "-"),
        .init(property: "openDelay", description: "Shared open delay in milliseconds", type: "Int?", defaultValue: "-"),
        .init(property: "closeDelay", description: "Shared close delay in milliseconds", type: "Int?", defaultValue: "-"),
        .init(property: "disabled", description: "Disable every tooltip inside", type: "Bool?", defaultValue: "-"),
    ]

    static let modifier: [APITable.Row] = [
        .init(property: "title", description: "What the tooltip says; none when nil or empty", type: "String?", defaultValue: "-"),
        .init(property: "arrow", description: "Whether the tooltip has an arrow pointer", type: "Bool?", defaultValue: "false"),
        .init(property: "placement", description: "Where it sits", type: "TooltipPlacement?", defaultValue: ".top"),
        .init(property: "hotkey", description: "A shortcut shown after the title", type: "String?", defaultValue: "-"),
        .init(property: "disabled", description: "Disable tooltip behavior", type: "Bool?", defaultValue: "false"),
    ]
}
