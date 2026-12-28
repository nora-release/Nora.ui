import Foundation
import Hugeicons

/// One entry of a dropdown or context menu, as LobeHub UI's menu items are: a row, a line, a
/// labelled group, a submenu, or a row with a checkbox or a switch.
public struct DropdownMenuItem: Identifiable, Sendable {
    public enum Kind: Sendable {
        case item
        case divider(dashed: Bool)
        case group([DropdownMenuItem])
        case submenu([DropdownMenuItem], openOnHover: Bool)
        case checkbox(checked: Bool)
        case `switch`(checked: Bool)
    }

    public let key: String
    public let kind: Kind
    public let label: String
    public let icon: Hugeicon?
    /// A second line under the label.
    public let desc: String?
    /// Shown beside the menu while the pointer rests on the row, for what would crowd the list.
    public let tooltip: String?
    /// Text at the row's end, such as a shortcut.
    public let extra: String?
    public let disabled: Bool
    public let danger: Bool
    /// Shown as a loader, and not chosen, in an `ActionIconGroup`.
    public let loading: Bool
    /// Whether choosing the row closes the menu.
    public let closeOnClick: Bool
    public let action: @MainActor @Sendable () -> Void
    /// What a checkbox or switch row is told when it is turned on or off.
    public let onCheckedChange: @MainActor @Sendable (Bool) -> Void

    public var id: String { key }

    /// A row that runs `action` when chosen.
    public init(
        key: String,
        label: String,
        icon: Hugeicon? = nil,
        desc: String? = nil,
        tooltip: String? = nil,
        extra: String? = nil,
        disabled: Bool = false,
        danger: Bool = false,
        loading: Bool = false,
        closeOnClick: Bool = true,
        action: @escaping @MainActor @Sendable () -> Void = {}
    ) {
        self.init(
            key: key, kind: .item, label: label, icon: icon, desc: desc, tooltip: tooltip, extra: extra,
            disabled: disabled, danger: danger, loading: loading, closeOnClick: closeOnClick,
            action: action, onCheckedChange: { _ in }
        )
    }

    init(
        key: String,
        kind: Kind,
        label: String,
        icon: Hugeicon? = nil,
        desc: String? = nil,
        tooltip: String? = nil,
        extra: String? = nil,
        disabled: Bool = false,
        danger: Bool = false,
        loading: Bool = false,
        closeOnClick: Bool = true,
        action: @escaping @MainActor @Sendable () -> Void = {},
        onCheckedChange: @escaping @MainActor @Sendable (Bool) -> Void = { _ in }
    ) {
        self.key = key
        self.kind = kind
        self.label = label
        self.icon = icon
        self.desc = desc
        self.tooltip = tooltip
        self.extra = extra
        self.disabled = disabled
        self.danger = danger
        self.loading = loading
        self.closeOnClick = closeOnClick
        self.action = action
        self.onCheckedChange = onCheckedChange
    }

    /// A line between rows.
    public static func divider(_ key: String = UUID().uuidString, dashed: Bool = false) -> Self {
        Self(key: key, kind: .divider(dashed: dashed), label: "", disabled: true)
    }

    /// Rows under a small heading.
    public static func group(key: String, label: String = "", children: [DropdownMenuItem]) -> Self {
        Self(key: key, kind: .group(children), label: label)
    }

    /// A row that opens a menu of its own beside it.
    public static func submenu(
        key: String,
        label: String,
        icon: Hugeicon? = nil,
        desc: String? = nil,
        disabled: Bool = false,
        danger: Bool = false,
        openOnHover: Bool = true,
        children: [DropdownMenuItem]
    ) -> Self {
        Self(
            key: key, kind: .submenu(children, openOnHover: openOnHover), label: label, icon: icon,
            desc: desc, disabled: disabled, danger: danger
        )
    }

    /// A row with a check that shows while it is on; choosing it leaves the menu open.
    public static func checkbox(
        key: String,
        label: String,
        icon: Hugeicon? = nil,
        desc: String? = nil,
        extra: String? = nil,
        checked: Bool = false,
        disabled: Bool = false,
        danger: Bool = false,
        closeOnClick: Bool = false,
        onCheckedChange: @escaping @MainActor @Sendable (Bool) -> Void = { _ in }
    ) -> Self {
        Self(
            key: key, kind: .checkbox(checked: checked), label: label, icon: icon, desc: desc, extra: extra,
            disabled: disabled, danger: danger, closeOnClick: closeOnClick, onCheckedChange: onCheckedChange
        )
    }

    /// A row with a switch at its end; choosing it leaves the menu open.
    public static func `switch`(
        key: String,
        label: String,
        icon: Hugeicon? = nil,
        desc: String? = nil,
        checked: Bool = false,
        disabled: Bool = false,
        danger: Bool = false,
        closeOnClick: Bool = false,
        onCheckedChange: @escaping @MainActor @Sendable (Bool) -> Void = { _ in }
    ) -> Self {
        Self(
            key: key, kind: .switch(checked: checked), label: label, icon: icon, desc: desc,
            disabled: disabled, danger: danger, closeOnClick: closeOnClick, onCheckedChange: onCheckedChange
        )
    }

    public var isDivider: Bool {
        if case .divider = kind { return true }
        return false
    }

    /// The rows inside a group or a submenu.
    public var children: [DropdownMenuItem]? {
        switch kind {
        case let .group(children), let .submenu(children, _): children
        default: nil
        }
    }

    /// Whether the row can be highlighted and chosen.
    var isSelectable: Bool {
        switch kind {
        case .divider, .group: false
        default: !disabled
        }
    }

    /// Whether a checkbox or switch row starts on.
    var initiallyChecked: Bool? {
        switch kind {
        case let .checkbox(checked), let .switch(checked): checked
        default: nil
        }
    }

    var isCheckbox: Bool {
        if case .checkbox = kind { return true }
        return false
    }

    /// This item, running `extra` after its own action.
    func then(_ extra: @escaping @MainActor @Sendable () -> Void) -> Self {
        guard case .item = kind else { return self }
        let own = action
        return Self(
            key: key, kind: kind, label: label, icon: icon, desc: desc, tooltip: tooltip, extra: self.extra,
            disabled: disabled, danger: danger, loading: loading, closeOnClick: closeOnClick,
            action: {
                own()
                extra()
            },
            onCheckedChange: onCheckedChange
        )
    }
}

/// Whether rows keep an icon's room when they have none, across the menu or in each group.
public enum DropdownMenuIconSpaceMode: String, CaseIterable, Sendable {
    /// Every row keeps it once any row in the menu has an icon.
    case global
    /// Only the rows of a group with an icon keep it.
    case group
}

/// How a row's icon lines up with a label that has a second line.
public enum DropdownMenuIconAlign: String, CaseIterable, Sendable {
    case center
    /// With the label's first line.
    case start
}

/// What opens a dropdown menu.
public enum DropdownMenuTriggerAction: String, CaseIterable, Sendable {
    case click
    case hover
    case both
}
