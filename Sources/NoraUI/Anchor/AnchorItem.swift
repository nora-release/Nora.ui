/// A link to a place in a page, with the links under it, as LobeHub UI's AnchorItem. `href` is
/// the target's id, with or without a leading `#`.
public struct AnchorItem: Hashable, Sendable {
    public var key: String
    public var href: String
    public var title: String
    public var children: [AnchorItem]

    public init(key: String, href: String, title: String, children: [AnchorItem] = []) {
        self.key = key
        self.href = href
        self.title = title
        self.children = children
    }
}
