import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// ActionIconGroup, laid out as LobeHub UI documents it: an introduction, the demo with its
/// controls, then the parameters.
struct ActionIconGroupExample: View {
    @State private var disabled = false
    @State private var horizontal = true
    @State private var shadow = false
    @State private var size = GroupSize.small
    @State private var variant = ActionIconVariant.filled
    @State private var lastEvent: ActionIconGroupEvent?

    var body: some View {
        ExamplePage(
            title: "ActionIconGroup",
            summary: "Several ActionIcons in one container, with unified styling and layout control."
        ) {
            SwiftUI.Text("ActionIconGroup is a container for organizing several ActionIcons. It gives them one style and one layout, so a row of icon buttons always looks and behaves the same.")
                .font(.app(size: 13))
                .foregroundStyle(.textSecondary)
            ExampleBlock(title: "Basic Usage", code: ActionIconGroupCode.basic(
                disabled: disabled, horizontal: horizontal, shadow: shadow, size: size, variant: variant
            )) {
                ExampleControl(name: "disabled", value: $disabled)
                ExampleControl(name: "horizontal", value: $horizontal)
                ExampleControl(name: "shadow", value: $shadow)
                ExampleControl(name: "size", values: GroupSize.allCases, value: $size)
                ExampleControl(name: "variant", values: ActionIconVariant.allCases, value: $variant)
            } content: {
                VStack(alignment: .leading, spacing: 20) {
                    ActionIconGroup(
                        items: Self.items,
                        menu: Self.menu,
                        onActionClick: { lastEvent = $0 },
                        variant: variant,
                        size: size.actionIconSize,
                        horizontal: horizontal,
                        disabled: disabled,
                        shadow: shadow
                    )
                    ExampleCode("onActionClick: \(lastEvent.map { "key \"\($0.key)\", keyPath \($0.keyPath)" } ?? "-")")
                }
            }
            ActionIconGroupAPIs()
        }
    }

    static let items: [ActionIconGroupItem] = [
        ActionIconGroupItem(key: "copy", label: "Copy", icon: .copy01, loading: true),
        ActionIconGroupItem(key: "regenerate", label: "Regenerate", icon: .redo, disabled: true),
    ]

    static let menu: [DropdownMenuItem] = [
        DropdownMenuItem(key: "copy", label: "Copy", icon: .copy01),
        DropdownMenuItem(key: "regenerate", label: "Regenerate", icon: .redo, disabled: true),
        .divider(),
        DropdownMenuItem(key: "delete", label: "Delete", icon: .delete02, danger: true),
    ]
}

/// The sizes the demo's control offers.
enum GroupSize: String, CaseIterable {
    case small
    case middle
    case large

    var actionIconSize: ActionIconSize {
        switch self {
        case .small: .small
        case .middle: .middle
        case .large: .large
        }
    }
}

/// ActionIconGroup's parameters, as LobeHub UI's documentation lists them.
private struct ActionIconGroupAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("ActionIconGroup") { APITable(rows: Self.group) }
            section("ActionIconGroupEvent") { APITable(rows: Self.event) }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    static let group: [APITable.Row] = [
        .init(property: "items", description: "The action icons; each label is its tooltip", type: "[ActionIconGroupItem]", defaultValue: "[]"),
        .init(property: "menu", description: "Rows of a menu behind a last … icon", type: "[DropdownMenuItem]?", defaultValue: "-"),
        .init(property: "onActionClick", description: "Called with the action an icon or menu row ran", type: "(ActionIconGroupEvent) -> Void", defaultValue: "-"),
        .init(property: "actionIconProps", description: "What every icon shares: variant, active, glass, shadow, spin", type: "ActionIconProps", defaultValue: "-"),
        .init(property: "variant", description: "The container's look", type: ".filled | .outlined | .borderless", defaultValue: ".filled"),
        .init(property: "size", description: "Every icon's size", type: "ActionIconSize", defaultValue: ".small"),
        .init(property: "horizontal", description: "Lay the icons in a row, or a column", type: "Bool", defaultValue: "true"),
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "glass", description: "Blur what is behind it", type: "Bool", defaultValue: "false"),
        .init(property: "shadow", description: "A shadow under it", type: "Bool", defaultValue: "false"),
    ]

    static let event: [APITable.Row] = [
        .init(property: "key", description: "The key of the clicked item", type: "String", defaultValue: "-"),
        .init(property: "keyPath", description: "The key path of the clicked item", type: "[String]", defaultValue: "-"),
    ]
}
