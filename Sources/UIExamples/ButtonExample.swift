import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Button, laid out as LobeHub UI documents it: the variants, sizes and shapes, icons and
/// loading, text and ghost, the split button, then the parameters.
struct ButtonExample: View {
    var body: some View {
        ExamplePage(title: "Button", summary: "A polished button with shadcn-style variants.") {
            ExampleBlock(
                title: "Variants",
                note: "The names follow shadcn/ui, with outline as the default and two additions, text and dashed. danger turns any other variant red; a filled red button is destructive.",
                code: ButtonCode.variants
            ) {
                VariantsDemo()
            }
            ExampleBlock(title: "Sizes, shapes & block", code: ButtonCode.sizes) {
                SizesDemo()
            }
            ExampleBlock(title: "Icons, loading & link", code: ButtonCode.icons) {
                IconsDemo()
            }
            ExampleBlock(
                title: "Text and ghost",
                note: "text is only text: no fill, border or inline padding, so it lines up with the copy around it. ghost keeps the padding and adds a hover wash that shows the hit area.",
                code: ButtonCode.textGhost
            ) {
                TextGhostDemo()
            }
            ExampleBlock(
                title: "Split button",
                note: "A main action and a menu of others, sharing the same variant, size and state.",
                code: ButtonCode.split
            ) {
                SplitDemo()
            }
            ButtonAPIs()
        }
    }
}

/// A caption over a row of buttons, as LobeHub UI's demos group them.
struct DemoRow<Content: View>: View {
    let caption: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SwiftUI.Text(caption).font(.app(size: 12)).foregroundStyle(.textTertiary)
            HStack(spacing: 8) { content }
        }
    }
}

private struct VariantsDemo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                ForEach(ButtonVariant.allCases, id: \.self) { variant in
                    NoraUI.Button(variant.rawValue, variant: variant)
                }
            }
            DemoRow(caption: "danger") {
                ForEach(ButtonVariant.allCases.filter { $0 != .destructive && $0 != .primary }, id: \.self) { variant in
                    NoraUI.Button(variant.rawValue, variant: variant, danger: true)
                }
            }
            DemoRow(caption: "disabled") {
                ForEach(ButtonVariant.allCases, id: \.self) { variant in
                    NoraUI.Button(variant.rawValue, variant: variant, disabled: true)
                }
            }
        }
    }
}

private struct SizesDemo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                DemoRow(caption: "Size") {
                    ForEach(ButtonSize.allCases, id: \.self) { size in
                        NoraUI.Button(size.rawValue.capitalized, variant: .primary, size: size)
                    }
                }
                HStack(spacing: 8) {
                    ForEach(ButtonSize.allCases, id: \.self) { size in
                        NoraUI.Button(size.rawValue.capitalized, size: size)
                    }
                }
            }
            DemoRow(caption: "Shape") {
                NoraUI.Button("Default", variant: .primary, shape: .default)
                NoraUI.Button("Round", variant: .primary, shape: .round)
                NoraUI.Button("Round", shape: .round)
            }
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("Block").font(.app(size: 12)).foregroundStyle(.textTertiary)
                NoraUI.Button("Sign in", variant: .primary, block: true)
                NoraUI.Button("Continue with Google", block: true)
            }
        }
    }
}

private struct IconsDemo: View {
    @State private var loading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            DemoRow(caption: "Icon") {
                NoraUI.Button("Download", variant: .primary, icon: .download04)
                NoraUI.Button("Search", icon: .search01)
                NoraUI.Button("Continue", variant: .primary, icon: .arrowRight02, iconPosition: .end)
                NoraUI.Button("Bare icon component", icon: .delete02)
            }
            DemoRow(caption: "Icon only") {
                NoraUI.Button(icon: .settings02, size: .small)
                NoraUI.Button(icon: .settings02)
                NoraUI.Button(icon: .settings02, size: .large)
                NoraUI.Button(icon: .delete02, variant: .destructive)
                NoraUI.Button(icon: .settings02, variant: .primary, shape: .circle)
            }
            DemoRow(caption: "Loading") {
                NoraUI.Button("Submit", variant: .primary, loading: loading, action: trigger)
                NoraUI.Button("Save draft", loading: loading, action: trigger)
                NoraUI.Button("Downloading", variant: .primary, icon: .download04, loading: true)
                NoraUI.Button(shape: .circle, loading: true)
            }
            DemoRow(caption: "Link (href)") {
                NoraUI.Button("Visit Nora", variant: .link, href: URL(string: "https://github.com/nora-release"))
                NoraUI.Button("Open", href: URL(string: "https://github.com/nora-release"))
            }
        }
    }

    private func trigger() {
        loading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { loading = false }
    }
}

private struct TextGhostDemo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("text: a text action, flush with the copy around it")
                    .font(.app(size: 12)).foregroundStyle(.textSecondary)
                DemoCard {
                    HStack {
                        SwiftUI.Text("Plan usage").font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary)
                        Spacer()
                        NoraUI.Button("View details", variant: .text, size: .small, icon: .arrowRight01, iconPosition: .end)
                    }
                    HStack {
                        NoraUI.Button("Attach screenshot", variant: .text, size: .small, icon: .imageAdd01)
                        Spacer()
                        NoraUI.Button("Remove", variant: .text, size: .small, danger: true)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("ghost: a hover wash marks the hit area")
                    .font(.app(size: 12)).foregroundStyle(.textSecondary)
                DemoCard {
                    HStack(spacing: 4) {
                        NoraUI.Button("Edit", variant: .ghost, size: .small, icon: .quillWrite01)
                        NoraUI.Button("Share", variant: .ghost, size: .small, icon: .fileUpload)
                        NoraUI.Button(icon: .delete02, variant: .ghost, size: .small, danger: true)
                    }
                }
            }
        }
    }
}

/// A bordered card, 360 points at most, that the text and ghost demos sit in.
private struct DemoCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .frame(maxWidth: 360, alignment: .leading)
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
            }
    }
}

private struct SplitDemo: View {
    static let primaryItems = [
        DropdownMenuItem(key: "download", label: "Download", icon: .download04),
        DropdownMenuItem(key: "share", label: "Share link", icon: .fileUpload),
        DropdownMenuItem(key: "duplicate", label: "Duplicate", icon: .copy01),
    ]

    static let dangerItems = [
        DropdownMenuItem(key: "delete", label: "Delete permanently", icon: .delete02),
        DropdownMenuItem(key: "archive", label: "Move to archive"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            DemoRow(caption: "Type") {
                SplitButton("Save", menu: Self.primaryItems, variant: .primary)
                SplitButton("Save", menu: Self.primaryItems)
                SplitButton("Save", menu: Self.primaryItems, variant: .dashed)
            }
            DemoRow(caption: "Danger") {
                SplitButton("Delete", menu: Self.dangerItems, variant: .destructive)
                SplitButton("Delete", menu: Self.dangerItems, danger: true)
            }
            DemoRow(caption: "Sizes") {
                ForEach(ButtonSize.allCases, id: \.self) { size in
                    SplitButton("Save", menu: Self.primaryItems, variant: .primary, size: size)
                }
            }
            DemoRow(caption: "States") {
                SplitButton("Save", menu: Self.primaryItems, variant: .primary, disabled: true)
                SplitButton("Saving", menu: Self.primaryItems, variant: .primary, loading: true)
                SplitButton("Commit", menu: Self.primaryItems, variant: .primary, block: true).frame(width: 260)
            }
        }
    }
}

/// Button's parameters, as LobeHub UI's documentation lists them.
private struct ButtonAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Button") { APITable(rows: Self.button) }
            section("SplitButton") { APITable(rows: Self.split) }
            section("DropdownMenuItem") { APITable(rows: Self.menuItem) }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    static let button: [APITable.Row] = [
        .init(property: "title / label", description: "The button's text, or a view", type: "String | @ViewBuilder", defaultValue: "-"),
        .init(property: "variant", description: "How the button looks", type: ".primary | .secondary | .outline | .dashed | .ghost | .text | .link | .destructive", defaultValue: ".outline"),
        .init(property: "size", description: "Height, padding and text size: 24, 32 or 40 points tall", type: ".small | .middle | .large", defaultValue: ".middle"),
        .init(property: "shape", description: "Corners, a circle, or a capsule", type: ".default | .circle | .round", defaultValue: ".default"),
        .init(property: "icon", description: "An icon beside the label; alone, a square button", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "iconPosition", description: "Which side of the label the icon is on", type: ".start | .end", defaultValue: ".start"),
        .init(property: "danger", description: "Turns any variant red: border, fill, wash or text", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "loading", description: "Show a loader in the icon's place and ignore presses", type: "Bool", defaultValue: "false"),
        .init(property: "block", description: "Fill the width it is given", type: "Bool", defaultValue: "false"),
        .init(property: "href", description: "Open this address when pressed", type: "URL?", defaultValue: "-"),
        .init(property: "action", description: "Called when pressed", type: "() -> Void", defaultValue: "-"),
    ]

    static let split: [APITable.Row] = [
        .init(property: "title", description: "The main action's text", type: "String", defaultValue: "-"),
        .init(property: "icon", description: "The main action's icon", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "menu", description: "The menu's rows", type: "[DropdownMenuItem]", defaultValue: "-"),
        .init(property: "menuIcon", description: "The menu button's icon", type: "Hugeicon", defaultValue: ".chevronDown"),
        .init(property: "variant", description: "How both halves look", type: "ButtonVariant", defaultValue: ".outline"),
        .init(property: "size", description: "Both halves' size", type: "ButtonSize", defaultValue: ".middle"),
        .init(property: "danger", description: "Turns both halves red", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "loading", description: "Show a loader and ignore presses", type: "Bool", defaultValue: "false"),
        .init(property: "action", description: "Called when the main action is pressed", type: "() -> Void", defaultValue: "-"),
        .init(property: "block", description: "Fills the width with the main action", type: "Bool", defaultValue: "false"),
    ]

    static let menuItem: [APITable.Row] = [
        .init(property: "key", description: "Unique among the menu's rows", type: "String", defaultValue: "-"),
        .init(property: "label", description: "The row's text", type: "String", defaultValue: "-"),
        .init(property: "icon", description: "An icon before the text", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "danger", description: "Red text, for an action that cannot be undone", type: "Bool", defaultValue: "false"),
        .init(property: "action", description: "Called when the row is chosen", type: "() -> Void", defaultValue: "-"),
    ]
}
