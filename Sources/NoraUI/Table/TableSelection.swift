import SwiftUI

public enum TableSelectionType: String, CaseIterable, Sendable {
    case checkbox, radio
}

/// What changed a table's selection.
public enum TableSelectMethod: String, Sendable {
    /// One row.
    case single
    /// A ⇧-click, which takes every row up to it.
    case multiple
    case all, invert, none
}

/// A row of the menu beside the checkbox that selects a whole page.
public struct TableSelectionItem<ID: Hashable> {
    enum Kind { case all, invert, none, custom(([ID]) -> Void) }
    let title: String
    let kind: Kind

    /// Every row of every page.
    public static var all: Self { .init(title: "Select all data", kind: .all) }
    /// Turns the selection of the page around.
    public static var invert: Self { .init(title: "Invert current page", kind: .invert) }
    public static var none: Self { .init(title: "Clear all data", kind: .none) }

    /// `action` is given the ids of the page that can be selected.
    public static func custom(_ title: String, action: @escaping ([ID]) -> Void) -> Self {
        .init(title: title, kind: .custom(action))
    }
}

/// A column of checkboxes, or radios, that select rows.
public struct TableRowSelection<Row, ID: Hashable> {
    var keys: Binding<[ID]>?
    var initial: [ID]
    var type: TableSelectionType
    var items: [TableSelectionItem<ID>]
    var checkStrictly: Bool
    var hideSelectAll: Bool
    var preserveKeys: Bool
    var columnWidth: CGFloat?
    var fixed: Bool
    var title: String?
    var isDisabled: (Row) -> Bool
    var onChange: (([ID], [Row], TableSelectMethod) -> Void)?
    var cell: ((Bool, Row, Int, AnyView) -> AnyView)?

    /// - Parameters:
    ///   - keys: The selected rows; without it the table keeps them, from `initial`.
    ///   - items: A menu beside the checkbox that selects the page, such as `[.all, .invert, .none]`.
    ///   - checkStrictly: Off, a tree's parents and children agree.
    ///   - preserveKeys: Keeps the ids of rows the table is no longer given, as on another page of a server's.
    ///   - fixed: Stays at the start while the table scrolls sideways.
    ///   - title: In place of the checkbox that selects the page.
    public init(
        _ keys: Binding<[ID]>? = nil,
        initial: [ID] = [],
        type: TableSelectionType = .checkbox,
        items: [TableSelectionItem<ID>] = [],
        checkStrictly: Bool = true,
        hideSelectAll: Bool = false,
        preserveKeys: Bool = false,
        columnWidth: CGFloat? = nil,
        fixed: Bool = false,
        title: String? = nil,
        isDisabled: @escaping (Row) -> Bool = { _ in false },
        onChange: (([ID], [Row], TableSelectMethod) -> Void)? = nil
    ) {
        self.keys = keys
        self.initial = initial
        self.type = type
        self.items = items
        self.checkStrictly = checkStrictly
        self.hideSelectAll = hideSelectAll
        self.preserveKeys = preserveKeys
        self.columnWidth = columnWidth
        self.fixed = fixed
        self.title = title
        self.isDisabled = isDisabled
        self.onChange = onChange
    }

    /// Draws each row's cell, given whether it is selected, the row, its place and its box.
    public func cell(@ViewBuilder _ cell: @escaping (Bool, Row, Int, AnyView) -> some View) -> Self {
        var selection = self
        selection.cell = { AnyView(cell($0, $1, $2, $3)) }
        return selection
    }

    func width(outlined: Bool) -> CGFloat {
        columnWidth ?? (outlined ? 48 : 32) + (items.isEmpty || hideSelectAll || type == .radio ? 0 : 24)
    }
}

/// How the checkbox over a table's checkboxes stands.
struct TableSelectionSummary: Equatable {
    var isOn = false
    var isHalf = false
    var isDisabled = false
}

enum TableSelectionMath {
    /// `ids` are the rows of the page, with whether each can be selected.
    static func summary<ID: Hashable>(_ page: [(id: ID, isDisabled: Bool)], selected: Set<ID>) -> TableSelectionSummary {
        let free = page.filter { !$0.isDisabled }
        // With every row disabled it says how they stand.
        let counted = free.isEmpty ? page : free
        let picked = counted.count { selected.contains($0.id) }
        return TableSelectionSummary(
            isOn: !counted.isEmpty && picked == counted.count,
            isHalf: picked > 0 && picked < counted.count,
            isDisabled: free.isEmpty
        )
    }

    /// Selects the whole page, or clears it once it is.
    static func toggledPage<ID: Hashable>(_ free: [ID], selected: [ID]) -> [ID] {
        let picked = Set(selected)
        if free.allSatisfy(picked.contains) {
            let page = Set(free)
            return selected.filter { !page.contains($0) }
        }
        return selected + free.filter { !picked.contains($0) }
    }

    static func inverted<ID: Hashable>(_ free: [ID], selected: [ID]) -> [ID] {
        let picked = Set(selected)
        let page = Set(free)
        return selected.filter { !page.contains($0) } + free.filter { !picked.contains($0) }
    }

    /// What a ⇧-click at `index` leaves selected: the rows from the last one clicked, all of them
    /// unless they all were, and where the next one starts from.
    static func range<ID: Hashable>(from anchor: Int?, to index: Int, in free: [ID], selected: [ID]) -> (keys: [ID], anchor: Int?) {
        let start = min(anchor ?? index, free.count - 1)
        let rows = Array(free[min(start, index) ... max(start, index)])
        let picked = Set(selected)
        guard rows.allSatisfy(picked.contains) else {
            return (selected + rows.filter { !picked.contains($0) }, max(start, index))
        }
        let cleared = Set(rows)
        return (selected.filter { !cleared.contains($0) }, nil)
    }
}
