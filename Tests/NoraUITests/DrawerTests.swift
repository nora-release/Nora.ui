import CoreGraphics
import Testing
@testable import NoraUI

@MainActor
@Suite("Drawer")
struct DrawerTests {
    @Test func lengthsResolveAgainstTheWindow() {
        #expect(WindowLength.points(378).resolve(in: 900) == 378)
        #expect(WindowLength.points(1200).resolve(in: 900) == 900)
        #expect(WindowLength.fraction(0.5).resolve(in: 900) == 450)
        #expect(WindowLength.capped(920, fraction: 0.9).resolve(in: 800) == 720)
        #expect(WindowLength.capped(920, fraction: 0.9).resolve(in: 1200) == 920)
    }

    @Test func onlyAFullWindowLengthIsFlush() {
        #expect(WindowLength.fraction(1).fills)
        #expect(!WindowLength.fraction(0.9).fills)
        #expect(!WindowLength.points(10000).fills)
    }

    @Test func theModelDefaultsTo378AlongItsAxis() {
        let model = DrawerModel()
        model.available = CGSize(width: 1000, height: 300)
        #expect(model.length == 378)
        model.placement = .bottom
        #expect(model.length == 300)
        model.height = .fraction(0.5)
        #expect(model.length == 150)
    }

    @Test func aNestedDrawerPushesTowardsTheMiddle() {
        let model = DrawerModel()
        #expect(model.pushOffset == 0)
        model.children.childOpened()
        #expect(model.pushOffset == -180)
        model.placement = .left
        #expect(model.pushOffset == 180)
        model.push = .on(distance: 60)
        model.placement = .bottom
        #expect(model.pushOffset == -60)
        model.push = .off
        #expect(model.pushOffset == 0)
        model.push = .default
        model.children.childClosed()
        model.children.childClosed()
        #expect(model.pushOffset == 0)
        #expect(model.children.openChildren == 0)
    }

    @Test func theHeaderShowsUnlessNothingWouldBeInIt() {
        let model = DrawerModel()
        #expect(model.showsHeader)
        model.closable = false
        #expect(!model.showsHeader)
        model.title = "Settings"
        #expect(model.showsHeader)
        model.noHeader = true
        #expect(!model.showsHeader)
    }
}
