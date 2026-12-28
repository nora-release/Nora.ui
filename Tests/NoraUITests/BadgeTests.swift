import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("Badge")
struct BadgeTests {
    @Test("a number hides at zero unless showZero and caps at overflowCount")
    func countLabels() {
        #expect(BadgeCount.number(5).label(overflowCount: 99, showZero: false) == "5")
        #expect(BadgeCount.number(128).label(overflowCount: 99, showZero: false) == "99+")
        #expect(BadgeCount.number(99).label(overflowCount: 99, showZero: false) == "99")
        #expect(BadgeCount.number(0).label(overflowCount: 99, showZero: false) == nil)
        #expect(BadgeCount.number(0).label(overflowCount: 99, showZero: true) == "0")
        #expect(BadgeCount.text("new").label(overflowCount: 99, showZero: false) == "new")
    }

    @Test("takes LobeHub UI's defaults")
    func defaults() {
        let badge = Badge(count: 5) { SwiftUI.Text("x") }
        #expect(badge.overflowCount == 99)
        #expect(!badge.showZero)
        #expect(badge.size == .default)
        #expect(badge.offset == .zero)
        #expect(BadgeSize.default.height == 18)
        #expect(BadgeSize.small.height == 14)
    }

    @Test("status or text with no content is a status dot; a count is a pill")
    func modes() {
        #expect(Badge(status: .success).isStatus)
        #expect(Badge(text: "Custom").isStatus)
        #expect(!Badge(count: 3).isStatus)
        #expect(Badge(count: 3).pill == .some("3"))
        #expect(Badge(dot: true).pill == .some(nil))
        #expect(Badge(count: 0).pill == nil)
        #expect(Badge(count: 0) { SwiftUI.Text("x") }.pill == nil)
    }
}
