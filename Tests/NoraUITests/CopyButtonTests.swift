import AppKit
import Testing
@testable import NoraUI

@MainActor
@Suite("CopyButton")
struct CopyButtonTests {
    @Test("takes LobeHub UI's defaults: the copy icon, a Copy tooltip, on glass")
    func defaults() {
        let button = CopyButton(content: "content")
        #expect(button.icon == .copy01)
        #expect(button.title == "Copy")
        #expect(button.glass)
        #expect(button.content() == "content")
        #expect(CopyButton.copiedDuration == .seconds(2))
    }

    @Test("reads a closure's content when it copies")
    func readsClosureLate() {
        var text = "before"
        let button = CopyButton(content: { text })
        text = "after"
        #expect(button.content() == "after")
    }
}
