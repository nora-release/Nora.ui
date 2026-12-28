import CoreGraphics
import Testing
@testable import NoraUI

@MainActor
@Suite("FloatingPanel")
struct FloatingPanelTests {
    private let window = CGSize(width: 1000, height: 640)
    private let offset = CGSize(width: 8, height: 8)

    @Test func toastsTakeTheLaneBesideASmallPanel() {
        let dodge = ToastDodge.resolve(panel: CGSize(width: 560, height: 400), offset: offset, window: window)
        #expect(dodge.mode == .left)
        #expect(dodge.shiftX == 564)
        #expect(dodge.shiftY == 0)
        #expect(dodge.reserve == 8)
    }

    @Test func toastsRideAboveAWideShortPanel() {
        let dodge = ToastDodge.resolve(panel: CGSize(width: 660, height: 320), offset: offset, window: window)
        #expect(dodge.mode == .up)
        #expect(dodge.shiftY == 324)
        #expect(dodge.alignInline == 8)
    }

    @Test func toastsNarrowInALaneUnder360() {
        let dodge = ToastDodge.resolve(panel: CGSize(width: 680, height: 624), offset: offset, window: window)
        #expect(dodge.mode == .shrink)
        #expect(dodge.width == 284)
    }

    @Test func thePanelLiftsWhenNothingIsLeft() {
        let dodge = ToastDodge.resolve(panel: CGSize(width: 800, height: 624), offset: offset, window: window)
        #expect(dodge.mode == .reserve)
        #expect(dodge.reserve == 108)
    }

    @Test func onlyThePanelThatMovedTheToastsPutsThemBack() {
        let center = ToastCenter()
        let first = FloatingPanelPresenter()
        let second = FloatingPanelPresenter()
        let dodge = ToastDodge.resolve(panel: CGSize(width: 560, height: 400), offset: offset, window: window)
        center.setDodge(dodge, owner: first)
        center.setDodge(dodge, owner: second)
        center.clearDodge(owner: first)
        #expect(center.dodge == dodge)
        center.clearDodge(owner: second)
        #expect(center.dodge == .none)
    }

    @Test func dragsGrowAwayFromTheAnchoredCorner() {
        let start = FloatingPanelSize(width: 500, height: 300)
        let min = FloatingPanelSize(width: 320, height: 180)
        let max = FloatingPanelSize(width: 700, height: 600)
        let topLeft = FloatingPanelMetrics.resized(start, by: CGSize(width: -50, height: -40), handle: .topLeft, min: min, max: max)
        #expect(topLeft == FloatingPanelSize(width: 550, height: 340))
        let right = FloatingPanelMetrics.resized(start, by: CGSize(width: 400, height: 99), handle: .right, min: min, max: max)
        #expect(right == FloatingPanelSize(width: 700, height: 300))
        let bottom = FloatingPanelMetrics.resized(start, by: CGSize(width: 0, height: -500), handle: .bottom, min: min, max: max)
        #expect(bottom.height == 180)
    }

    @Test func handlesFollowThePlacement() {
        #expect(FloatingPanelPlacement.bottomRight.resizeHandles == [.top, .left, .topLeft])
        #expect(FloatingPanelPlacement.topLeft.resizeHandles == [.bottom, .right, .bottomRight])
    }

    @Test func thePanelSitsAtItsCornerWithinTheWindow() {
        let model = FloatingPanelModel()
        model.available = window
        model.measuredHeight = 200
        #expect(model.size == FloatingPanelSize(width: 640, height: 200))
        #expect(model.frameInContent == CGRect(x: 352, y: 432, width: 640, height: 200))
        model.placement = .topLeft
        #expect(model.frameInContent.origin == CGPoint(x: 8, y: 8))
        model.height = 5000
        #expect(model.size.height == 608)
    }

    @Test func aDragIsForgottenWhenTheSizeIsGivenAnew() {
        let model = FloatingPanelModel()
        model.available = window
        model.width = 500
        model.height = 300
        model.resized = FloatingPanelSize(width: 600, height: 350)
        model.resizedFrom = (500, 300)
        #expect(model.size == FloatingPanelSize(width: 600, height: 350))
        model.width = 520
        #expect(model.size == FloatingPanelSize(width: 520, height: 300))
    }
}
