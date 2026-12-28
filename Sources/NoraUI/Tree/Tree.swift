import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Tree (MIT, see LICENSE).

public enum TreeSize: String, CaseIterable, Sendable {
    case small, middle, large

    var rowHeight: CGFloat {
        switch self {
        case .small: 24
        case .middle: 32
        case .large: 40
        }
    }
}

public struct TreeOptions: Sendable {
    /// The whole row picks the node and lights up, rather than its title alone.
    public var blockNode: Bool
    public var checkable: Bool
    /// Every checkbox stands on its own; otherwise parents and children agree.
    public var checkStrictly: Bool
    /// ⌘-click adds a node to the picked ones, ⇧-click picks up to it.
    public var multiple: Bool
    public var showIcon: Bool
    public var showLine: Bool
    public var size: TreeSize
    public var indent: CGFloat
    public var disabled: Bool

    public init(
        blockNode: Bool = false,
        checkable: Bool = false,
        checkStrictly: Bool = false,
        multiple: Bool = false,
        showIcon: Bool = false,
        showLine: Bool = false,
        size: TreeSize = .middle,
        indent: CGFloat = 20,
        disabled: Bool = false
    ) {
        self.blockNode = blockNode
        self.checkable = checkable
        self.checkStrictly = checkStrictly
        self.multiple = multiple
        self.showIcon = showIcon
        self.showLine = showLine
        self.size = size
        self.indent = indent
        self.disabled = disabled
    }
}

/// Nodes that open onto more nodes, to pick or check, with the mouse or the keys.
public struct Tree<Title: View>: View {
    private let data: [TreeDataNode]
    private let options: TreeOptions
    private let expandedBinding: Binding<[String]>?
    private let selectedBinding: Binding<[String]>?
    private let checkedBinding: Binding<[String]>?
    private let onRightClick: ((TreeDataNode) -> Void)?
    private let title: (TreeDataNode) -> Title

    @State private var localExpanded: [String]
    @State private var localSelected: [String]
    @State private var localChecked: [String]
    /// Where the keys are, and where a ⇧-click picks from.
    @State private var activeKey: String?
    @State private var anchor: String?
    @State private var usedKeys = false
    @FocusState private var focused: Bool

    /// - Parameters:
    ///   - expanded: The open nodes; without it the tree keeps them, from `defaultExpanded`.
    ///   - selected: The picked nodes.
    ///   - checked: The checked nodes; half-checked parents are not among them.
    ///   - defaultExpandAll: Starts with every node open.
    ///   - title: A row's content, in place of the node's title.
    public init(
        _ data: [TreeDataNode],
        expanded: Binding<[String]>? = nil,
        selected: Binding<[String]>? = nil,
        checked: Binding<[String]>? = nil,
        defaultExpanded: [String] = [],
        defaultSelected: [String] = [],
        defaultChecked: [String] = [],
        defaultExpandAll: Bool = false,
        options: TreeOptions = .init(),
        onRightClick: ((TreeDataNode) -> Void)? = nil,
        @ViewBuilder title: @escaping (TreeDataNode) -> Title
    ) {
        self.data = data
        self.options = options
        expandedBinding = expanded
        selectedBinding = selected
        checkedBinding = checked
        self.onRightClick = onRightClick
        self.title = title
        _localExpanded = State(initialValue: defaultExpandAll ? TreeMath.allKeys(data) : defaultExpanded)
        _localSelected = State(initialValue: defaultSelected)
        _localChecked = State(initialValue: defaultChecked)
    }

    public var body: some View {
        let context = context
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(data.enumerated()), id: \.element.key) { index, node in
                TreeBranch(node: node, depth: 0, isLast: index == data.count - 1, trail: [], context: context, title: title)
            }
        }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onKeyPress(phases: [.down, .repeat], action: press)
        .onChange(of: focused) { _, now in if !now { usedKeys = false } }
        .accessibilityElement(children: .contain)
    }

    private var expanded: [String] { expandedBinding?.wrappedValue ?? localExpanded }
    private var selected: [String] { selectedBinding?.wrappedValue ?? localSelected }
    private var checked: [String] { checkedBinding?.wrappedValue ?? localChecked }

    private func set(_ keys: [String], _ binding: Binding<[String]>?, _ local: inout [String]) {
        if let binding { binding.wrappedValue = keys } else { local = keys }
    }

    private var context: TreeContext {
        let marks = options.checkStrictly ? (checked: Set(checked), half: []) : CheckTree.conduct(data.map(\.check), checked: checked)
        return TreeContext(
            options: options, expanded: Set(expanded), selected: Set(selected), checked: marks.checked, half: marks.half,
            ringKey: focused && usedKeys ? currentKey : nil,
            toggle: toggle, pick: pick, check: check, rightClick: onRightClick
        )
    }

    // MARK: What a click does

    private func toggle(_ node: TreeDataNode) {
        let keys = expanded
        set(keys.contains(node.key) ? keys.filter { $0 != node.key } : keys + [node.key], expandedBinding, &localExpanded)
    }

    private func pick(_ node: TreeDataNode) {
        pick(node, modifiers: EventModifiers(NSEvent.modifierFlags))
        focused = true
        usedKeys = false
    }

    private func pick(_ node: TreeDataNode, modifiers: EventModifiers) {
        guard !options.disabled, !node.disabled, node.selectable else { return }
        var next = [node.key]
        if options.multiple, modifiers.contains(.shift), let anchor {
            let rows = rows
            if let from = rows.firstIndex(where: { $0.node.key == anchor }), let to = rows.firstIndex(where: { $0.node.key == node.key }) {
                next = rows[min(from, to) ... max(from, to)].map(\.node).filter { !$0.disabled && $0.selectable }.map(\.key)
            }
        } else {
            if options.multiple, modifiers.contains(.command) {
                next = selected.contains(node.key) ? selected.filter { $0 != node.key } : selected + [node.key]
            }
            anchor = node.key
        }
        activeKey = node.key
        set(next, selectedBinding, &localSelected)
    }

    private func check(_ node: TreeDataNode) {
        guard !options.disabled, node.takesCheck else { return }
        activeKey = node.key
        set(TreeMath.toggled(node, in: data, checked: checked, strictly: options.checkStrictly), checkedBinding, &localChecked)
    }

    // MARK: Keys

    private var rows: [TreeFlatRow] { TreeMath.visible(data, expanded: Set(expanded)) }

    /// The row the keys act on: the last one used, else the picked one, else the first.
    private var currentKey: String? {
        let keys = rows.map(\.node.key)
        if let activeKey, keys.contains(activeKey) { return activeKey }
        return selected.first(where: keys.contains) ?? keys.first
    }

    private func press(_ press: KeyPress) -> KeyPress.Result {
        let rows = rows
        guard let index = rows.firstIndex(where: { $0.node.key == currentKey }) else { return .ignored }
        let row = rows[index]
        let isOpen = row.node.opens && expanded.contains(row.node.key)
        switch press.key {
        case .downArrow: activeKey = rows[min(index + 1, rows.count - 1)].node.key
        case .upArrow: activeKey = rows[max(index - 1, 0)].node.key
        case .home: activeKey = rows.first?.node.key
        case .end: activeKey = rows.last?.node.key
        case .rightArrow:
            guard row.node.opens else { return .ignored }
            if isOpen { activeKey = rows[index + 1].node.key } else { toggle(row.node) }
        case .leftArrow:
            if isOpen { toggle(row.node) } else if let parent = row.parentKey { activeKey = parent }
        case .return: pick(row.node, modifiers: press.modifiers)
        case .space:
            if options.checkable, row.node.checkable { check(row.node) } else { pick(row.node, modifiers: press.modifiers) }
        case "*":
            let closed = rows.filter { $0.parentKey == row.parentKey && $0.node.opens && !expanded.contains($0.node.key) }
            set(expanded + closed.map(\.node.key), expandedBinding, &localExpanded)
        default: return .ignored
        }
        usedKeys = true
        return .handled
    }
}

public extension Tree where Title == SwiftUI.Text {
    init(
        _ data: [TreeDataNode],
        expanded: Binding<[String]>? = nil,
        selected: Binding<[String]>? = nil,
        checked: Binding<[String]>? = nil,
        defaultExpanded: [String] = [],
        defaultSelected: [String] = [],
        defaultChecked: [String] = [],
        defaultExpandAll: Bool = false,
        options: TreeOptions = .init(),
        onRightClick: ((TreeDataNode) -> Void)? = nil
    ) {
        self.init(
            data, expanded: expanded, selected: selected, checked: checked,
            defaultExpanded: defaultExpanded, defaultSelected: defaultSelected, defaultChecked: defaultChecked,
            defaultExpandAll: defaultExpandAll, options: options, onRightClick: onRightClick
        ) { SwiftUI.Text(verbatim: $0.title) }
    }
}

private extension EventModifiers {
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.shift) { insert(.shift) }
        if flags.contains(.command) { insert(.command) }
    }
}
