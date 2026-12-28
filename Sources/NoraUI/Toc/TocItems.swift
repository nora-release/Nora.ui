import Foundation

/// A heading's level in a table of contents: a section, or a section within one.
public enum TocLevel: Int, Sendable {
    case h2 = 2
    case h3 = 3
}

/// One heading of a flat table of contents, as LobeHub UI's TocItem. `href` is the target's id,
/// with or without a leading `#`.
public struct TocItem: Hashable, Sendable {
    public var href: String
    public var level: TocLevel
    public var title: String

    public init(href: String, level: TocLevel = .h2, title: String) {
        self.href = href
        self.level = level
        self.title = title
    }
}

/// What a link of a table of contents is: its target's id, its `#` href, its key, level and title.
public struct FlatTocItem: Hashable, Sendable {
    public var href: String
    public var id: String
    public var key: String
    public var level: TocLevel
    public var title: String
}

/// How a table of contents' items turn into its rows.
public enum TocItems {
    /// The id an href names: what follows its last `#`, percent-decoded.
    public static func id(from href: String) -> String {
        let hash = href.contains("#") ? String(href.split(separator: "#", omittingEmptySubsequences: false).last ?? "") : href
        return hash.removingPercentEncoding ?? hash
    }

    /// The rows of a flat list, keyed from 1; an item with no id or title is left out.
    public static func flatten(_ items: [TocItem]) -> [FlatTocItem] {
        items.enumerated().compactMap { index, item in
            let id = id(from: item.href)
            guard !id.isEmpty, !item.title.isEmpty else { return nil }
            return FlatTocItem(href: href(item.href, id: id), id: id, key: "\(index + 1)", level: item.level, title: item.title)
        }
    }

    /// The rows of an anchor tree: each top item a section, its children sections within it.
    public static func flatten(_ items: [AnchorItem]) -> [FlatTocItem] {
        items.flatMap { item -> [FlatTocItem] in
            let id = id(from: item.href)
            let top = id.isEmpty ? [] : [FlatTocItem(href: href(item.href, id: id), id: id, key: item.key, level: .h2, title: item.title)]
            let children = item.children.compactMap { child -> FlatTocItem? in
                let childId = Self.id(from: child.href)
                guard !childId.isEmpty else { return nil }
                return FlatTocItem(href: href(child.href, id: childId), id: childId, key: child.key, level: .h3, title: child.title)
            }
            return top + children
        }
    }

    /// The section a nested row belongs to, marked with it while it is active.
    public static func parentId(of activeId: String?, in items: [FlatTocItem]) -> String? {
        guard let index = items.firstIndex(where: { $0.id == activeId }), items[index].level == .h3 else { return nil }
        return items[..<index].last(where: { $0.level == .h2 })?.id
    }

    /// The active row: the last target whose top has passed `offset` below the container's top,
    /// else the first row. `tops` are the targets' tops from the container's top.
    public static func activeId(_ items: [FlatTocItem], tops: [String: CGFloat], offset: CGFloat) -> String? {
        var active: String?
        var activeTop = -CGFloat.infinity
        for item in items {
            guard let top = tops[item.id] else { continue }
            if top <= offset + 1, top >= activeTop {
                active = item.id
                activeTop = top
            }
        }
        return active ?? items.first?.id
    }

    private static func href(_ href: String, id: String) -> String {
        href.hasPrefix("#") ? href : "#\(id)"
    }
}
