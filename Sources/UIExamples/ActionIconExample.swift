import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// ActionIcon, laid out as LobeHub UI documents it: the playground, a dropdown menu's trigger,
/// outdent, then the parameters.
struct ActionIconExample: View {
    var body: some View {
        ExamplePage(
            title: "ActionIcon",
            summary: "Compact icon button with size presets, visual variants, loading state, and tooltip integration."
        ) {
            ExampleBlock(title: "Playground", code: ActionIconCode.playground) {
                PlaygroundDemo()
            }
            ExampleBlock(title: "DropdownMenu trigger", code: ActionIconCode.dropdown) {
                HStack(spacing: 16) {
                    DropdownMenu(items: Self.menu, placement: .bottomRight) {
                        ActionIcon(icon: .moreHorizontal, title: "Open actions")
                    }
                    DropdownMenu(items: Self.menu, placement: .bottomRight) {
                        ActionIcon(icon: .moreHorizontal, title: "More options", variant: .outlined)
                    }
                }
            }
            ExampleBlock(
                title: "Outdent borderless",
                note: "outdent applies only to borderless, the default. It pulls the icon out by this size's inset, half of the square less the icon (small 5, middle 8, large 10), so a paperclip lines up with the title and list beside it.",
                code: ActionIconCode.outdent
            ) {
                VStack(alignment: .leading, spacing: 20) {
                    TaskHeader(caption: "default", outdent: nil)
                    TaskHeader(caption: "outdent", outdent: .start)
                }
            }
            ActionIconAPIs()
        }
    }

    static let menu: [DropdownMenuItem] = [
        DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01),
        DropdownMenuItem(key: "settings", label: "Settings", icon: .settings02),
        .divider(),
        DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
    ]
}

private struct PlaygroundDemo: View {
    @State private var loading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            group("Size") {
                ActionIcon(icon: .settings02, size: .small)
                ActionIcon(icon: .settings02, size: .middle)
                ActionIcon(icon: .settings02, size: .large)
                ActionIcon(icon: .settings02, size: 32)
            }
            group("Variant") {
                ActionIcon(icon: .settings02)
                ActionIcon(icon: .settings02, variant: .filled)
                ActionIcon(icon: .settings02, variant: .outlined)
                ActionIcon(icon: .settings02, variant: .outlined, shadow: true)
            }
            group("States") {
                ActionIcon(icon: .settings02, title: "Active", active: true)
                ActionIcon(icon: .delete02, title: "Danger", danger: true)
                ActionIcon(icon: .settings02, title: "Disabled", disabled: true)
                ActionIcon(icon: .settings02, title: "Glass", glass: true)
                ActionIcon(icon: .settings02, title: "Toggle loading", loading: loading) {
                    loading = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { loading = false }
                }
                ActionIcon(icon: .redo, title: "Spin", spin: true)
            }
            group("Custom size") {
                ActionIcon(icon: .settings02, size: .custom(blockSize: 48, borderRadius: 12))
                ActionIcon(icon: .settings02, size: .custom(blockSize: 40))
            }
        }
    }

    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SwiftUI.Text(title).font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary)
            HStack(spacing: 16) { content() }
        }
    }
}

/// A task card whose attach button sits under its title, pulled out to line up with it or not.
private struct TaskHeader: View {
    let caption: String
    let outdent: ActionIconOutdent?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SwiftUI.Text(caption).font(.app(size: 12)).foregroundStyle(.textSecondary)
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("Make the tasks page feel like a workbench")
                    .font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                SwiftUI.Text("The task list should read as a workbench: grouped, scannable, and ready to act on.")
                    .font(.app(size: 13)).foregroundStyle(.textSecondary)
                ActionIcon(icon: .attachment01, title: "Attach file", size: .small, outdent: outdent)
                VStack(alignment: .leading, spacing: 6) {
                    SwiftUI.Text("Review the current task list layout")
                    SwiftUI.Text("Propose a grouped workbench structure")
                    SwiftUI.Text("Ship the workbench grouping on the tasks page")
                }
                .font(.app(size: 13))
                .foregroundStyle(.textPrimary)
            }
            .padding(16)
            .frame(maxWidth: 560, alignment: .leading)
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
            }
        }
    }
}

/// ActionIcon's parameters, as LobeHub UI's documentation lists them.
private struct ActionIconAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("ActionIcon").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                APITable(rows: Self.rows)
            }
        }
    }

    static let rows: [APITable.Row] = [
        .init(property: "icon", description: "The icon", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "image", description: "A picture in the icon's place, such as a logo, in its own colours unless it is a template", type: "NSImage", defaultValue: "-"),
        .init(property: "title", description: "A tooltip shown under the pointer", type: "String?", defaultValue: "-"),
        .init(property: "variant", description: "Drawn as a ghost, secondary or outline button", type: ".borderless | .filled | .outlined", defaultValue: ".borderless"),
        .init(property: "size", description: "A preset (24, 36 or 44 points square), the icon's size (the square is 1.8 times it), or the square and its corners", type: ".small | .middle | .large | CGFloat | .custom(blockSize:borderRadius:size:)", defaultValue: ".middle"),
        .init(property: "active", description: "Keep a fill, as for a toggle that is on", type: "Bool", defaultValue: "false"),
        .init(property: "danger", description: "Red, for an action that cannot be undone", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "loading", description: "Show a loader in the icon's place and ignore presses", type: "Bool", defaultValue: "false"),
        .init(property: "glass", description: "Blur what is behind it", type: "Bool", defaultValue: "false"),
        .init(property: "shadow", description: "A shadow under it", type: "Bool", defaultValue: "false"),
        .init(property: "spin", description: "Turn the icon", type: "Bool", defaultValue: "false"),
        .init(property: "color", description: "The icon's colour, in place of the tertiary text", type: "Color?", defaultValue: "-"),
        .init(property: "outdent", description: "Borderless only: pull the icon out by its inset on one edge", type: ".start | .end", defaultValue: "-"),
        .init(property: "action", description: "Called when pressed", type: "() -> Void", defaultValue: "-"),
    ]
}
