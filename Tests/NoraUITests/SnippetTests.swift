import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct SnippetTests {
    @Test func thePrefixIsShownAndNotPartOfTheCode() {
        let snippet = Snippet("  pnpm install\n", prefix: "$")
        #expect(snippet.shown == "$ pnpm install")
        #expect(snippet.code == "pnpm install")
        #expect(Snippet("ls").shown == "ls")
        #expect(Snippet("ls", prefix: "").shown == "ls")
    }

    @Test func itIsOneRowAsWideAsItsRoomHoweverLongTheCode() {
        for code in ["ls", String(repeating: "word ", count: 200)] {
            let size = NSHostingController(rootView: Snippet(code, prefix: "$", language: "sh")).sizeThatFits(in: CGSize(width: 300, height: 1000))
            #expect(size == CGSize(width: 300, height: 38))
        }
    }
}
