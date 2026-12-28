import Foundation

/// How big the pager's buttons are.
public enum PaginationSize: String, CaseIterable, Sendable {
    case small, middle
}

/// What an item `itemRender` is asked about is, as antd's item types: the ellipses are the jumps.
public enum PaginationItemType: String, CaseIterable, Sendable {
    case page, prev, next
    case jumpPrev = "jump-prev"
    case jumpNext = "jump-next"
}

/// Where a pager laid out as a full-width row puts its items.
public enum PaginationAlign: String, CaseIterable, Sendable {
    case start, center, end
}

/// A "Go to" page field after the pager: `true` applies on Enter or when the field is left; with
/// `goButton` it applies on Enter or the button only.
public struct PaginationQuickJumper: Sendable, ExpressibleByBooleanLiteral {
    public var isOn: Bool
    public var goButton: String?

    public init(booleanLiteral value: Bool) {
        isOn = value
        goButton = nil
    }

    /// A field with a confirm button titled `title`.
    public static func goButton(_ title: String = "Go") -> Self {
        var jumper: Self = true
        jumper.goButton = title
        return jumper
    }
}

/// The compact `prev [current] / pages next` pager; `readOnly` shows the current page as text.
public struct PaginationSimple: Sendable, ExpressibleByBooleanLiteral {
    public var isOn: Bool
    public var readOnly: Bool

    public init(booleanLiteral value: Bool) {
        isOn = value
        readOnly = false
    }

    public static let readOnly: Self = {
        var simple: Self = true
        simple.readOnly = true
        return simple
    }()
}

/// One entry of the windowed page list.
enum PaginationEntry: Hashable {
    case page(Int)
    case ellipsisPrev
    case ellipsisNext
}

/// The arithmetic of pages, as LobeHub UI's pagination helpers.
enum PaginationMath {
    static func pageCount(total: Int, pageSize: Int) -> Int {
        max(1, Int((Double(total) / Double(max(pageSize, 1))).rounded(.up)))
    }

    static func clamp(_ page: Int, pageCount: Int) -> Int {
        min(max(page, 1), pageCount)
    }

    /// The first and last pages, `buffer` pages on each side of `current`, and an ellipsis where
    /// pages are left out.
    static func entries(current: Int, pageCount: Int, buffer: Int = 2) -> [PaginationEntry] {
        guard pageCount > 1 else { return [.page(1)] }
        var entries: [PaginationEntry] = [.page(1)]
        let start = max(2, current - buffer)
        let end = min(pageCount - 1, current + buffer)
        if start > 2 { entries.append(.ellipsisPrev) }
        if start <= end { entries += (start ... end).map(PaginationEntry.page) }
        if end < pageCount - 1 { entries.append(.ellipsisNext) }
        entries.append(.page(pageCount))
        return entries
    }

    /// The first and last item on `current`, both 0 when there are none.
    static func range(current: Int, pageSize: Int, total: Int) -> (Int, Int) {
        guard total > 0 else { return (0, 0) }
        return ((current - 1) * pageSize + 1, min(current * pageSize, total))
    }

    /// The page typed into a field, or nil when it is not a whole number.
    static func typedPage(_ text: String, pageCount: Int) -> Int? {
        guard let page = Int(text.trimmingCharacters(in: .whitespaces)) else { return nil }
        return clamp(page, pageCount: pageCount)
    }
}
