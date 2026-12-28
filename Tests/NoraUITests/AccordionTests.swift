import AppKit
import SwiftUI
import Testing
@testable import NoraUI

struct AccordionTests {
    @Test func severalItemsOpenAndCloseOnTheirOwn() {
        #expect(AccordionValue.toggled("b", in: ["a"], multiple: true) == ["a", "b"])
        #expect(AccordionValue.toggled("a", in: ["a", "b"], multiple: true) == ["b"])
    }

    @Test func aSingleOneClosesTheOther() {
        #expect(AccordionValue.toggled("b", in: ["a"], multiple: false) == ["b"])
        #expect(AccordionValue.toggled("b", in: ["b"], multiple: false) == [])
    }

    @Test func theArrowKeysGoRoundTheHeaders() {
        let keys = ["a", "b", "c"]
        #expect(AccordionValue.neighbour(of: "a", .downArrow, in: keys) == "b")
        #expect(AccordionValue.neighbour(of: "c", .downArrow, in: keys) == "a")
        #expect(AccordionValue.neighbour(of: "a", .upArrow, in: keys) == "c")
        #expect(AccordionValue.neighbour(of: "b", .home, in: keys) == "a")
        #expect(AccordionValue.neighbour(of: "b", .end, in: keys) == "c")
        #expect(AccordionValue.neighbour(of: "x", .end, in: keys) == nil)
        #expect(AccordionValue.neighbour(of: "a", .space, in: keys) == nil)
    }

    @Test func aPanelLinesUpWithATitleBehindAChevron() {
        #expect(AccordionPanelInsets.of(.borderless, .start, hidesIndicator: false) == EdgeInsets(top: 0, leading: 24, bottom: 12, trailing: 0))
        #expect(AccordionPanelInsets.of(.borderless, .start, hidesIndicator: true).leading == 0)
        #expect(AccordionPanelInsets.of(.borderless, .inline, hidesIndicator: false).bottom == 0)
        #expect(AccordionPanelInsets.of(.filled, .inline, hidesIndicator: false).bottom == 12)
        #expect(AccordionPanelInsets.of(.outlined, .start, hidesIndicator: false).leading == 40)
        #expect(AccordionPanelInsets.of(.outlined, .end, hidesIndicator: false).leading == 16)
    }
}

@MainActor
struct CollapsibleTests {
    private func height(_ view: some View) -> CGFloat {
        NSHostingController(rootView: view.fixedSize()).sizeThatFits(in: CGSize(width: 1000, height: 1000)).height
    }

    @Test func oneThatStartsOpenHasItsHeightAtOnce() {
        #expect(height(Collapsible(open: true) { Color.clear.frame(width: 50, height: 80) }) == 80)
        #expect(height(Collapsible(open: false) { Color.clear.frame(width: 50, height: 80) }) == 0)
        #expect(height(Collapsible(open: false, keepMounted: true) { Color.clear.frame(width: 50, height: 80) }) == 0)
    }

    @Test func itSlidesUpBothWays() {
        func y(_ progress: CGFloat, _ isEntering: Bool) -> CGFloat {
            CollapsibleSlide(progress: progress, isEntering: isEntering).effectValue(size: .zero).m32
        }
        #expect(y(0, true) == 6 && y(0.5, true) == 3 && y(1, true) == 0)
        #expect(y(0.5, false) == -3)
    }
}
