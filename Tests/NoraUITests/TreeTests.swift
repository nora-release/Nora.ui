import Testing
@testable import NoraUI

struct TreeTests {
    private let data: [TreeDataNode] = [
        .init("a", children: [
            .init("a-1", children: [.init("a-1-x")]),
            .init("a-2"),
            .init("a-3", checkable: false),
        ]),
        .init("b", children: [.init("b-1")]),
        .init("c", isLeaf: true),
    ]

    @Test func onlyOpenNodesShowTheirChildren() {
        #expect(TreeMath.visible(data, expanded: ["a"]).map(\.node.key) == ["a", "a-1", "a-2", "a-3", "b", "c"])
        let rows = TreeMath.visible(data, expanded: ["a", "a-1", "b"])
        let deep = rows.first { $0.node.key == "a-1-x" }
        #expect(deep?.depth == 2)
        #expect(deep?.parentKey == "a-1")
        #expect(deep?.isLast == true)
        #expect(deep?.trail == [true, true])
        #expect(rows.first { $0.node.key == "b-1" }?.trail == [true])
    }

    @Test func parentsAndChildrenAgree() {
        #expect(CheckTree.conduct(data.map(\.check), checked: ["b"]).checked == ["b", "b-1"])
        let some = CheckTree.conduct(data.map(\.check), checked: ["a-2"])
        #expect(some.checked == ["a-2"])
        #expect(some.half == ["a"])
        #expect(CheckTree.conduct(data.map(\.check), checked: ["a-1-x", "a-2"]).checked == ["a", "a-1", "a-1-x", "a-2"])
        #expect(CheckTree.conduct(data.map(\.check), checked: ["a-1-x"]).half == ["a"])
    }

    @Test func disabledNodesKeepOutOfIt() {
        let nodes: [TreeDataNode] = [.init("p", children: [.init("p-1"), .init("p-2", disabled: true)])]
        #expect(CheckTree.conduct(nodes.map(\.check), checked: ["p"]).checked == ["p", "p-1"])
    }

    @Test func aClickChecksOrClearsTheBranch() {
        #expect(TreeMath.toggled(data[1], in: data, checked: [], strictly: false) == ["b", "b-1"])
        #expect(TreeMath.toggled(data[1].children[0], in: data, checked: ["b", "b-1"], strictly: false) == [])
        #expect(TreeMath.toggled(data[1], in: data, checked: [], strictly: true) == ["b"])
        #expect(TreeMath.toggled(data[1], in: data, checked: ["b"], strictly: true) == [])
    }

    @Test func aPathGoesFromTheTopDown() {
        #expect(CheckTree.path(to: "a-1-x", in: data.map(\.check))?.map(\.id) == ["a", "a-1", "a-1-x"])
        #expect(CheckTree.path(to: "z", in: data.map(\.check)) == nil)
    }
}
