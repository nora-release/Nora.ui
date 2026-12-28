import Hugeicons
import SwiftUI

/// What a row's `onClick`, and the list's, is told.
public struct ListClickInfo {
    public let item: ListItem
    public let key: String
}

/// One row of a `List`, as LobeHub UI's `ListItemType`.
public struct ListItem {
    /// The row's identity; a row without one is keyed by its index.
    public var key: String?
    public var label: String
    public var description: String?
    public var icon: Hugeicon?
    /// Shown in the leading column in place of `icon`.
    public var avatar: AnyView?
    /// Text in the leading column when there is no avatar or icon, such as a step number. It
    /// replaces the list's bullet or number on this row.
    public var marker: String?
    /// Width of this row's leading column; overrides the list's `maxMarkerSize`.
    public var markerSize: CGFloat?
    public var extra: String?
    /// A fact on the right of the label, shown as `extra` when `extra` is not set.
    public var value: String?
    /// Buttons over the row's end, shown while the pointer is on the row, or always with
    /// `showAction`. They never select the row.
    public var actions: AnyView?
    public var showAction: Bool
    /// More under the label and description, such as a badge or a link.
    public var children: AnyView?
    public var danger: Bool
    public var disabled: Bool
    /// Whether what the row stands for is at work: a loader in place of its icon, or at its end
    /// when it has none.
    public var loading: Bool
    /// What the loader at the row's end turns round, such as the icon of what is being done; an
    /// `EmptyView` keeps its room until there is something to show.
    public var loadingMark: AnyView?
    /// What VoiceOver says of the loader.
    public var loadingLabel: String
    /// Whether the rows under this one show, for a row that folds them away; nil for any other.
    /// It is what VoiceOver says of the row.
    public var expanded: Bool?
    public var href: URL?
    public var onClick: ((ListClickInfo) -> Void)?

    public init(
        key: String? = nil,
        label: String,
        description: String? = nil,
        icon: Hugeicon? = nil,
        avatar: AnyView? = nil,
        marker: String? = nil,
        markerSize: CGFloat? = nil,
        extra: String? = nil,
        value: String? = nil,
        actions: AnyView? = nil,
        showAction: Bool = false,
        children: AnyView? = nil,
        danger: Bool = false,
        disabled: Bool = false,
        loading: Bool = false,
        loadingMark: AnyView? = nil,
        loadingLabel: String = "Loading",
        expanded: Bool? = nil,
        href: URL? = nil,
        onClick: ((ListClickInfo) -> Void)? = nil
    ) {
        self.key = key
        self.label = label
        self.description = description
        self.icon = icon
        self.avatar = avatar
        self.marker = marker
        self.markerSize = markerSize
        self.extra = extra
        self.value = value
        self.actions = actions
        self.showAction = showAction
        self.children = children
        self.danger = danger
        self.disabled = disabled
        self.loading = loading
        self.loadingMark = loadingMark
        self.loadingLabel = loadingLabel
        self.expanded = expanded
        self.href = href
        self.onClick = onClick
    }
}

/// An entry of a `List`: a row, or a separator between rows. A string literal is a row with
/// only a label.
public enum ListEntry: ExpressibleByStringLiteral {
    case item(ListItem)
    case divider

    public init(stringLiteral value: String) {
        self = .item(ListItem(label: value))
    }

    /// A row, as `.item(ListItem(…))` without the wrapping.
    public static func row(
        _ label: String,
        key: String? = nil,
        description: String? = nil,
        icon: Hugeicon? = nil,
        extra: String? = nil,
        value: String? = nil,
        danger: Bool = false,
        disabled: Bool = false
    ) -> Self {
        .item(ListItem(
            key: key, label: label, description: description, icon: icon,
            extra: extra, value: value, danger: danger, disabled: disabled
        ))
    }
}

/// What `extraRender` is told about a row.
public struct ListExtraRenderInfo {
    /// Whether the row is a button or link.
    public let interactive: Bool
    public let item: ListItem
}

/// The markers a list draws before its rows: `bullet` and `number` draw them, `rich` and `none`
/// leave each row its own avatar, icon or marker.
public enum ListMarker: String, CaseIterable, Sendable {
    case bullet, number, rich, none
}

/// A line down the start edge of the rows, for steps or a history.
public enum ListConnector: String, CaseIterable, Sendable {
    case none, solid
}

public enum ListDirection: String, CaseIterable, Sendable {
    case vertical, horizontal
}

/// Where a row's `extra` sits: at the end of the row, or on the label's line so the description
/// runs under both.
public enum ListExtraPlacement: String, CaseIterable, Sendable {
    case end, label
}

/// The list's frame: none, a filled panel or an outlined panel.
public enum ListVariant: String, CaseIterable, Sendable {
    case borderless, filled, outlined
}

/// Which rows are buttons: all of them, like a menu; only those with an `href` or an `onClick`
/// (the row's or the list's), or every row of a selectable list (`auto`); or none.
public enum ListInteractive: Sendable, Hashable, ExpressibleByBooleanLiteral {
    case on, off, auto

    public init(booleanLiteral value: Bool) {
        self = value ? .on : .off
    }
}
