import Hugeicons
import SwiftUI
import ThemeKit

/// A row of an action icon group: an action icon, its label shown as its tooltip.
public typealias ActionIconGroupItem = DropdownMenuItem

/// What an action icon group tells `onActionClick` about the action chosen.
public struct ActionIconGroupEvent: Sendable, Equatable {
    public let key: String
    public let keyPath: [String]
}

/// What every icon of an action icon group shares, besides its icon and size.
public struct ActionIconProps: Sendable {
    public var variant: ActionIconVariant
    public var active: Bool
    public var glass: Bool
    public var shadow: Bool
    public var spin: Bool

    public init(
        variant: ActionIconVariant = .borderless,
        active: Bool = false,
        glass: Bool = false,
        shadow: Bool = false,
        spin: Bool = false
    ) {
        self.variant = variant
        self.active = active
        self.glass = glass
        self.shadow = shadow
        self.spin = spin
    }
}

/// Several action icons in one container, with a menu of more behind the last, as LobeHub UI's
/// ActionIconGroup lays them out.
public struct ActionIconGroup: View {
    private let items: [ActionIconGroupItem]
    private let menu: [DropdownMenuItem]?
    private let onActionClick: (@MainActor @Sendable (ActionIconGroupEvent) -> Void)?
    private let actionIconProps: ActionIconProps
    private let variant: ActionIconVariant
    private let size: ActionIconSize
    private let horizontal: Bool
    private let disabled: Bool
    private let glass: Bool
    private let shadow: Bool

    @State private var isHovered = false

    public init(
        items: [ActionIconGroupItem] = [],
        menu: [DropdownMenuItem]? = nil,
        onActionClick: (@MainActor @Sendable (ActionIconGroupEvent) -> Void)? = nil,
        actionIconProps: ActionIconProps = ActionIconProps(),
        variant: ActionIconVariant = .filled,
        size: ActionIconSize = .small,
        horizontal: Bool = true,
        disabled: Bool = false,
        glass: Bool = false,
        shadow: Bool = false
    ) {
        self.items = items
        self.menu = menu
        self.onActionClick = onActionClick
        self.actionIconProps = actionIconProps
        self.variant = variant
        self.size = size
        self.horizontal = horizontal
        self.disabled = disabled
        self.glass = glass
        self.shadow = shadow
    }

    public var body: some View {
        let layout = horizontal ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
        TooltipGroup(placement: horizontal ? .top : .right) {
            layout {
                ForEach(items.filter { !$0.isDivider }) { item in
                    icon(item.icon, title: item.label, danger: item.danger, loading: item.loading, disabled: disabled || item.loading || item.disabled) {
                        onActionClick?(ActionIconGroupEvent(key: item.key, keyPath: [item.key]))
                        item.action()
                    }
                }
                if let menu {
                    DropdownMenu(items: menuItems(menu)) {
                        icon(.moreHorizontal, title: nil, danger: false, loading: false, disabled: disabled) {}
                    }
                }
            }
        }
        .padding(2)
        .background {
            BlockSurface(
                variant: variant.blockVariant,
                lit: isHovered && !disabled && variant == .borderless,
                hoverWash: true,
                glass: glass,
                shadow: shadow
            )
        }
        .opacity(disabled ? 0.5 : 1)
        .onHover { isHovered = $0 }
        .fixedSize()
    }

    private func icon(
        _ icon: Hugeicon?,
        title: String?,
        danger: Bool,
        loading: Bool,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> ActionIcon {
        ActionIcon(
            icon: icon,
            title: title,
            variant: actionIconProps.variant,
            size: size,
            active: actionIconProps.active,
            danger: danger,
            disabled: disabled,
            loading: loading,
            glass: actionIconProps.glass,
            shadow: actionIconProps.shadow,
            spin: actionIconProps.spin,
            action: action
        )
    }

    /// The menu's rows, each also telling `onActionClick` it was chosen.
    private func menuItems(_ menu: [DropdownMenuItem]) -> [DropdownMenuItem] {
        guard let onActionClick else { return menu }
        return menu.map { item in
            item.then { onActionClick(ActionIconGroupEvent(key: item.key, keyPath: [item.key])) }
        }
    }
}
