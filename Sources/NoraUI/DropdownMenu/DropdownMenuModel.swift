import CoreGraphics
import Observation

/// One line of a menu's card: a row, a line between rows, or a group's heading.
enum DropdownMenuRow: Identifiable {
    /// A row, keeping an icon's room when `reserveIcon`, with a checkbox's check at its end
    /// rather than in that room when `indicatorOnRight`.
    case item(DropdownMenuItem, reserveIcon: Bool, indicatorOnRight: Bool)
    case separator(key: String, dashed: Bool)
    case groupLabel(key: String, label: String, isFirst: Bool)

    var id: String {
        switch self {
        case let .item(item, _, _): item.key
        case let .separator(key, _): "separator-\(key)"
        case let .groupLabel(key, _, _): "group-\(key)"
        }
    }

    /// The rows of one menu, as LobeHub UI lays them out: rows keep an icon's room once any row
    /// has one (a checkbox counts), across the menu or, in `group` mode, within each group.
    static func rows(for items: [DropdownMenuItem], iconSpaceMode: DropdownMenuIconSpaceMode) -> [Self] {
        rows(
            for: items,
            iconSpaceMode: iconSpaceMode,
            reserveIcon: hasAnyIcon(items, recursive: iconSpaceMode == .global),
            indicatorOnRight: hasCheckboxAndIcon(items),
            isTop: true
        )
    }

    private static func rows(
        for items: [DropdownMenuItem],
        iconSpaceMode: DropdownMenuIconSpaceMode,
        reserveIcon: Bool,
        indicatorOnRight: Bool,
        isTop: Bool
    ) -> [Self] {
        items.enumerated().flatMap { index, item -> [Self] in
            switch item.kind {
            case let .divider(dashed):
                return [.separator(key: item.key, dashed: dashed)]
            case let .group(children):
                let label: [Self] = item.label.isEmpty
                    ? []
                    : [.groupLabel(key: item.key, label: item.label, isFirst: isTop && index == 0)]
                let groupReserve = iconSpaceMode == .group ? hasAnyIcon(children, recursive: false) : reserveIcon
                return label + rows(
                    for: children,
                    iconSpaceMode: iconSpaceMode,
                    reserveIcon: groupReserve,
                    indicatorOnRight: hasCheckboxAndIcon(children),
                    isTop: false
                )
            default:
                return [.item(item, reserveIcon: reserveIcon, indicatorOnRight: indicatorOnRight)]
            }
        }
    }

    static func hasAnyIcon(_ items: [DropdownMenuItem], recursive: Bool) -> Bool {
        items.contains { item in
            if item.isCheckbox || item.icon != nil { return true }
            guard recursive, let children = item.children else { return false }
            return hasAnyIcon(children, recursive: true)
        }
    }

    static func hasCheckboxAndIcon(_ items: [DropdownMenuItem]) -> Bool {
        items.contains(where: \.isCheckbox) && items.contains { $0.icon != nil }
    }
}

/// One open card of a menu: the root, or a submenu opened from one of its rows.
@MainActor
@Observable
final class DropdownMenuLevel {
    let depth: Int
    let rows: [DropdownMenuRow]
    let iconAlign: DropdownMenuIconAlign
    var highlighted: String?
    /// The row whose submenu is open beside this card.
    var openSubmenu: String?
    var isShown = false
    /// Each row's frame in the card, top-left origin, which a submenu opens beside.
    @ObservationIgnored var rowFrames: [String: CGRect] = [:]

    init(depth: Int, items: [DropdownMenuItem], iconSpaceMode: DropdownMenuIconSpaceMode, iconAlign: DropdownMenuIconAlign) {
        self.depth = depth
        rows = DropdownMenuRow.rows(for: items, iconSpaceMode: iconSpaceMode)
        self.iconAlign = iconAlign
    }

    var selectableKeys: [String] {
        rows.compactMap { row in
            guard case let .item(item, _, _) = row, item.isSelectable else { return nil }
            return item.key
        }
    }

    func item(_ key: String) -> DropdownMenuItem? {
        for row in rows {
            if case let .item(item, _, _) = row, item.key == key { return item }
        }
        return nil
    }

    /// Moves the highlight to the next or previous row that can be chosen, round the ends.
    func moveHighlight(by step: Int) {
        let keys = selectableKeys
        guard !keys.isEmpty else { return }
        guard let current = highlighted, let index = keys.firstIndex(of: current) else {
            highlighted = step > 0 ? keys.first : keys.last
            return
        }
        highlighted = keys[(index + step + keys.count) % keys.count]
    }
}

/// Which checkbox and switch rows are on while the menu is open: as each item says, until the
/// person turns one.
@MainActor
@Observable
final class DropdownMenuChecks {
    private var values: [String: Bool] = [:]

    func isOn(_ item: DropdownMenuItem) -> Bool {
        values[item.key] ?? item.initiallyChecked ?? false
    }

    func set(_ item: DropdownMenuItem, on: Bool) {
        values[item.key] = on
    }

    /// Back to what the items say, as the menu opens again.
    func reset() {
        values = [:]
    }
}

/// The sizes LobeHub UI's menu is drawn with.
enum DropdownMenuMetrics {
    static let gap: CGFloat = 6
    static let padding: CGFloat = 4
    static let minWidth: CGFloat = 140
    static let rowHeight: CGFloat = 32
    static let iconSize: CGFloat = 14
    /// The room round the card for its shadow.
    static let margin: CGFloat = 20
    /// How long the pointer rests on a submenu's row before it opens, or on another row before it
    /// closes, in seconds.
    static let submenuDelay = 0.1
    /// How long a hover-opened menu waits after the pointer leaves it before it closes.
    static let hoverCloseDelay = 0.15
    static let animation = 0.14

    /// The most room a card takes: the screen's, or the menu's own limits when they are less.
    static func room(on screen: CGRect, maxWidth: CGFloat?, maxHeight: CGFloat?) -> CGSize {
        let padding = PopupLayout.screenPadding * 2
        return CGSize(
            width: min(screen.width - padding, max(maxWidth ?? .infinity, minWidth)),
            height: min(screen.height - padding, maxHeight ?? .infinity)
        )
    }
}
