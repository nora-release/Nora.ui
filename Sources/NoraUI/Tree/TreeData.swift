import Hugeicons

/// One node of a ``Tree``.
public struct TreeDataNode: Identifiable, Hashable, Sendable {
    public var key: String
    public var title: String
    /// Shown while the tree shows icons; a folder or a file without it.
    public var icon: Hugeicon?
    public var children: [TreeDataNode]
    /// It can't be picked or checked, though it still opens.
    public var disabled: Bool
    public var selectable: Bool
    public var checkable: Bool
    /// Has nothing to open, whatever children it has.
    public var isLeaf: Bool

    public init(
        _ title: String,
        key: String? = nil,
        icon: Hugeicon? = nil,
        disabled: Bool = false,
        selectable: Bool = true,
        checkable: Bool = true,
        isLeaf: Bool = false,
        children: [TreeDataNode] = []
    ) {
        self.key = key ?? title
        self.title = title
        self.icon = icon
        self.disabled = disabled
        self.selectable = selectable
        self.checkable = checkable
        self.isLeaf = isLeaf
        self.children = children
    }

    public var id: String { key }
    var opens: Bool { !isLeaf && !children.isEmpty }
    var takesCheck: Bool { checkable && !disabled }
    var check: CheckNode<String> { CheckNode(id: key, takesCheck: takesCheck, children: children.map(\.check)) }
}

/// A row of the tree as it stands open.
struct TreeFlatRow: Equatable {
    let node: TreeDataNode
    let depth: Int
    let parentKey: String?
    let isLast: Bool
    /// For each level above it, whether more nodes follow there.
    let trail: [Bool]
}

enum TreeMath {
    static func visible(
        _ data: [TreeDataNode], expanded: Set<String>, depth: Int = 0, parentKey: String? = nil, trail: [Bool] = []
    ) -> [TreeFlatRow] {
        data.enumerated().flatMap { index, node -> [TreeFlatRow] in
            let isLast = index == data.count - 1
            let row = TreeFlatRow(node: node, depth: depth, parentKey: parentKey, isLast: isLast, trail: trail)
            guard node.opens, expanded.contains(node.key) else { return [row] }
            return [row] + visible(node.children, expanded: expanded, depth: depth + 1, parentKey: node.key, trail: trail + [!isLast])
        }
    }

    static func allKeys(_ data: [TreeDataNode]) -> [String] {
        data.flatMap { [$0.key] + allKeys($0.children) }
    }

    /// The checked keys after `node` is clicked, in the tree's order.
    static func toggled(_ node: TreeDataNode, in data: [TreeDataNode], checked keys: [String], strictly: Bool) -> [String] {
        if strictly { return keys.contains(node.key) ? keys.filter { $0 != node.key } : keys + [node.key] }
        let checked = CheckTree.toggled(node.key, in: data.map(\.check), checked: keys)
        return allKeys(data).filter(checked.contains)
    }
}
