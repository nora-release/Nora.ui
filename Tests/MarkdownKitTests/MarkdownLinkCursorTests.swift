import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Timeline link cursor")
struct MarkdownLinkCursorTests {
    @Test("links in timeline text show the pointing hand, not the text cursor")
    func linksShowPointingHand() {
        let view = MarkdownSelectableTextView()
        let cursor = view.linkTextAttributes?[.cursor] as? NSCursor
        #expect(cursor === NSCursor.pointingHand)
    }
}
