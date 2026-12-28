import SwiftUI
import ThemeKit
import NoraUI

/// Tree, laid out as LobeHub UI documents it: the default, guide lines, checkable, multiple
/// selection, the keys, then its parameters.
struct TreeExample: View {
    static let files: [TreeDataNode] = [
        .init("src", children: [
            .init("base-ui", key: "src/base-ui", children: [
                .init("Tree", key: "src/Tree", children: [
                    .init("Tree.tsx"), .init("TreeNode.tsx"), .init("utils.ts"), .init("style.ts"),
                ]),
                .init("Accordion", key: "src/Accordion", children: [.init("Accordion.tsx"), .init("atoms.tsx")]),
                .init("index.ts"),
            ]),
            .init("chat", key: "src/chat", children: [.init("Message.tsx")]),
        ]),
        .init("docs", disabled: true, children: [.init("home", key: "docs/home")]),
        .init("package.json", isLeaf: true),
    ]

    private static let tasks: [TreeDataNode] = [
        .init("Research Collapsible height animation", key: "LOBE-412", children: [
            .init("Compare with the Accordion panel-height approach", key: "LOBE-413"),
        ]),
        .init("Implement flattenVisible / conductCheck", key: "LOBE-414", children: [
            .init("utils.test.ts", key: "LOBE-415"), .init("checkStrictly branch", key: "LOBE-416"),
        ]),
        .init("Keyboard navigation + roving tabindex", key: "LOBE-417"),
    ]

    @State private var blockNode = true
    @State private var showIcon = true
    @State private var disabled = false
    @State private var size = TreeSize.middle
    @State private var checked = ["src/Tree"]
    @State private var checkStrictly = false
    @State private var picked: [String] = []

    var body: some View {
        ExamplePage(
            title: "Tree",
            summary: "Nodes that open onto more nodes, with single or multiple selection, checkboxes that agree, the keys, and rounded guide lines."
        ) {
            ExampleBlock(
                title: "Default", note: "blockNode makes the whole row the target; showIcon shows a folder, a file or the node's own icon.",
                code: TreeCode.playground(blockNode: blockNode, showIcon: showIcon, disabled: disabled, size: size)
            ) {
                ExampleControl(name: "blockNode", value: $blockNode)
                ExampleControl(name: "showIcon", value: $showIcon)
                ExampleControl(name: "disabled", value: $disabled)
                ExampleControl(name: "size", values: TreeSize.allCases, value: $size)
            } content: {
                Tree(
                    Self.files, defaultExpanded: ["src", "src/base-ui"], defaultSelected: ["src/base-ui"],
                    options: .init(blockNode: blockNode, showIcon: showIcon, size: size, disabled: disabled)
                )
                .frame(maxWidth: 360)
            }
            ExampleBlock(title: "Guide lines", note: "showLine joins each node to its parent. The rows here have content of their own.", code: TreeCode.lines) {
                Tree(Self.tasks, defaultExpandAll: true, options: .init(blockNode: true, showLine: true, size: .large)) { task in
                    HStack(spacing: 8) {
                        NoraUI.Text(task.key, type: .secondary, fontSize: 12)
                        NoraUI.Text(task.title, fontSize: 13, ellipsis: true)
                    }
                }
                .frame(maxWidth: 480)
            }
            ExampleBlock(
                title: "Checkable",
                note: "Parents and children agree unless checkStrictly makes every checkbox stand on its own. Half-checked parents are not among the checked keys.",
                code: TreeCode.checkable(strictly: checkStrictly)
            ) {
                ExampleControl(name: "checkStrictly", value: $checkStrictly)
            } content: {
                VStack(alignment: .leading, spacing: 12) {
                    Tree(Self.files, checked: $checked, defaultExpandAll: true, options: .init(checkable: true, checkStrictly: checkStrictly))
                    NoraUI.Text(checked.isEmpty ? "Nothing checked" : checked.joined(separator: ", "), type: .secondary, fontSize: 12)
                }
                .frame(maxWidth: 360)
            }
            ExampleBlock(title: "Multiple selection", note: "⌘-click adds or takes away a node, ⇧-click picks everything up to it.", code: TreeCode.multiple) {
                VStack(alignment: .leading, spacing: 12) {
                    Tree(Self.files, selected: $picked, defaultExpandAll: true, options: .init(blockNode: true, multiple: true))
                    NoraUI.Text(picked.isEmpty ? "Click, ⌘-click, or ⇧-click rows" : picked.joined(separator: ", "), type: .secondary, fontSize: 12)
                }
                .frame(maxWidth: 360)
            }
            keys
            api
        }
    }

    private var keys: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("Keyboard").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            Descriptions(items: [
                DescriptionsItem("↓ / ↑", value: "Move to the next or previous row"),
                DescriptionsItem("Home / End", value: "First or last row"),
                DescriptionsItem("→", value: "Open, or move to the first child when open"),
                DescriptionsItem("←", value: "Close, or move to the parent when closed"),
                DescriptionsItem("Return", value: "Pick"),
                DescriptionsItem("Space", value: "Check while the tree is checkable, else pick"),
                DescriptionsItem("*", value: "Open every node beside it"),
            ])
        }
    }

    private var api: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Tree").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "data", description: "The nodes", type: "[TreeDataNode]", defaultValue: "-"),
                .init(property: "expanded", description: "The open nodes; without it the tree keeps them", type: "Binding<[String]>?", defaultValue: "-"),
                .init(property: "selected", description: "The picked nodes; without it the tree keeps them", type: "Binding<[String]>?", defaultValue: "-"),
                .init(property: "checked", description: "The checked nodes; without it the tree keeps them", type: "Binding<[String]>?", defaultValue: "-"),
                .init(property: "defaultExpanded", description: "The nodes open at first", type: "[String]", defaultValue: "[]"),
                .init(property: "defaultSelected", description: "The nodes picked at first", type: "[String]", defaultValue: "[]"),
                .init(property: "defaultChecked", description: "The nodes checked at first", type: "[String]", defaultValue: "[]"),
                .init(property: "defaultExpandAll", description: "Starts with every node open", type: "Bool", defaultValue: "false"),
                .init(property: "options", description: "How it looks and picks, below", type: "TreeOptions", defaultValue: ".init()"),
                .init(property: "onRightClick", description: "A row was right-clicked", type: "((TreeDataNode) -> Void)?", defaultValue: "-"),
                .init(property: "title", description: "A row's content, in place of the node's title", type: "(TreeDataNode) -> View", defaultValue: "-"),
            ])
            SwiftUI.Text("TreeOptions").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "blockNode", description: "The whole row picks the node and lights up", type: "Bool", defaultValue: "false"),
                .init(property: "checkable", description: "A checkbox in every row", type: "Bool", defaultValue: "false"),
                .init(property: "checkStrictly", description: "Every checkbox stands on its own", type: "Bool", defaultValue: "false"),
                .init(property: "multiple", description: "⌘-click and ⇧-click pick more than one", type: "Bool", defaultValue: "false"),
                .init(property: "showIcon", description: "A folder, a file or the node's own icon", type: "Bool", defaultValue: "false"),
                .init(property: "showLine", description: "Lines that join each node to its parent", type: "Bool", defaultValue: "false"),
                .init(property: "size", description: "Rows of 24, 32 or 40 points", type: "TreeSize", defaultValue: ".middle"),
                .init(property: "indent", description: "How far each level is set in", type: "CGFloat", defaultValue: "20"),
                .init(property: "disabled", description: "Nothing can be picked or checked, though it still opens", type: "Bool", defaultValue: "false"),
            ])
            SwiftUI.Text("TreeDataNode").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "title", description: "What the row says", type: "String", defaultValue: "-"),
                .init(property: "key", description: "Tells it from every other node", type: "String", defaultValue: "title"),
                .init(property: "icon", description: "Shown with showIcon", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "disabled", description: "Can't be picked or checked, though it still opens", type: "Bool", defaultValue: "false"),
                .init(property: "selectable", description: "Whether it can be picked", type: "Bool", defaultValue: "true"),
                .init(property: "checkable", description: "Whether it has a checkbox", type: "Bool", defaultValue: "true"),
                .init(property: "isLeaf", description: "Has nothing to open, whatever children it has", type: "Bool", defaultValue: "false"),
                .init(property: "children", description: "The nodes under it", type: "[TreeDataNode]", defaultValue: "[]"),
            ])
        }
    }
}
