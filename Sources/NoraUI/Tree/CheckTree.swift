/// Something with a checkbox, and what lies under it.
struct CheckNode<ID: Hashable> {
    let id: ID
    let takesCheck: Bool
    let children: [CheckNode]
}

/// Checkboxes of parents and children that agree, for a tree and for a table's rows.
enum CheckTree {
    /// What is checked once they agree: a checked parent checks its children, one whose children
    /// are all checked is checked too, and one with only some of them is half checked.
    static func conduct<ID>(_ nodes: [CheckNode<ID>], checked ids: some Sequence<ID>) -> (checked: Set<ID>, half: Set<ID>) {
        var checked = Set(ids)
        var half: Set<ID> = []

        func down(_ node: CheckNode<ID>, inherited: Bool) {
            let isOn = (inherited || checked.contains(node.id)) && node.takesCheck
            if isOn { checked.insert(node.id) }
            node.children.forEach { down($0, inherited: isOn) }
        }
        func up(_ node: CheckNode<ID>) -> Bool {
            // Every child is walked, so what is under one that takes no check still agrees with itself.
            let results = node.children.map { ($0, up($0)) }.filter(\.0.takesCheck)
            guard !results.isEmpty else { return checked.contains(node.id) }
            if results.allSatisfy(\.1) {
                checked.insert(node.id)
                return true
            }
            checked.remove(node.id)
            if results.contains(where: { $0.1 || half.contains($0.0.id) }) { half.insert(node.id) }
            return false
        }
        nodes.forEach { down($0, inherited: false) }
        nodes.forEach { _ = up($0) }
        return (checked, half)
    }

    /// What is checked after `id` is clicked: it and all under it are checked, or cleared along
    /// with those above it.
    static func toggled<ID>(_ id: ID, in nodes: [CheckNode<ID>], checked ids: some Sequence<ID>) -> Set<ID> {
        guard let path = path(to: id, in: nodes), let node = path.last else { return Set(ids) }
        var base = conduct(nodes, checked: ids).checked
        if base.contains(id) {
            base.subtract(covered(node))
            base.subtract(path.map(\.id))
        } else {
            base.formUnion(covered(node))
        }
        return conduct(nodes, checked: base).checked
    }

    /// The nodes from the top down to `id`.
    static func path<ID>(to id: ID, in nodes: [CheckNode<ID>]) -> [CheckNode<ID>]? {
        for node in nodes {
            if node.id == id { return [node] }
            if let below = path(to: id, in: node.children) { return [node] + below }
        }
        return nil
    }

    private static func covered<ID>(_ node: CheckNode<ID>) -> [ID] {
        (node.takesCheck ? [node.id] : []) + node.children.flatMap(covered)
    }
}
