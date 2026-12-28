import CoreGraphics
import Testing
@testable import NoraUI

struct TooltipTests {
    private let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
    private let size = CGSize(width: 100, height: 24)

    @Test func centersAboveTheTrigger() {
        let trigger = CGRect(x: 450, y: 400, width: 100, height: 30)
        let layout = TooltipLayout.place(size, against: trigger, placement: .top, arrow: false, in: screen)
        #expect(layout.side == .top)
        #expect(layout.card == CGRect(x: 450, y: 430 + TooltipMetrics.gap, width: 100, height: 24))
        #expect(layout.arrowOffset == 50)
    }

    @Test func anArrowLeavesRoomForItself() {
        let trigger = CGRect(x: 450, y: 400, width: 100, height: 30)
        let layout = TooltipLayout.place(size, against: trigger, placement: .bottom, arrow: true, in: screen)
        #expect(layout.card.maxY == 400 - TooltipMetrics.arrowGap)
    }

    @Test func flipsWhenTheSideHasNoRoom() {
        let trigger = CGRect(x: 450, y: 770, width: 100, height: 20)
        #expect(TooltipLayout.place(size, against: trigger, placement: .top, arrow: false, in: screen).side == .bottom)
        let left = CGRect(x: 10, y: 400, width: 40, height: 20)
        #expect(TooltipLayout.place(size, against: left, placement: .left, arrow: false, in: screen).side == .right)
    }

    @Test func staysOnItsSideWhenNeitherFits() {
        let tall = CGSize(width: 100, height: 500)
        let trigger = CGRect(x: 450, y: 390, width: 100, height: 20)
        #expect(TooltipLayout.place(tall, against: trigger, placement: .top, arrow: false, in: screen).side == .top)
    }

    @Test func shiftsInsideTheScreenAndKeepsTheArrowOnTheTrigger() {
        let trigger = CGRect(x: 0, y: 400, width: 20, height: 20)
        let layout = TooltipLayout.place(size, against: trigger, placement: .top, arrow: true, in: screen)
        #expect(layout.card.minX == PopupLayout.screenPadding)
        #expect(layout.arrowOffset == PopupArrow.size.width / 2 + 6)
    }

    @Test func alignsToTheStartOrEnd() {
        let trigger = CGRect(x: 400, y: 400, width: 200, height: 30)
        #expect(TooltipLayout.place(size, against: trigger, placement: .topLeft, arrow: false, in: screen).card.minX == 400)
        #expect(TooltipLayout.place(size, against: trigger, placement: .topRight, arrow: false, in: screen).card.maxX == 600)
        let side = TooltipLayout.place(size, against: trigger, placement: .rightTop, arrow: false, in: screen)
        #expect(side.card.maxY == 430)
        #expect(side.card.minX == 600 + TooltipMetrics.gap)
    }
}
