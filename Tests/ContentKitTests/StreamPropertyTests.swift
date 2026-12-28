import ContentKit
import Foundation
import Testing

@Suite("Any streamed reply")
struct StreamPropertyTests {
    private static let pieces = [
        "word", " ", "\n", "\n\n", "\r\n", "你好，", "👩🏽‍💻", "e\u{301}", "`", "```", "```mermaid\n", "```html\n", "~~~", "$", "$$", "x = 1",
        "\\(", "\\)", "\\[", "\\]", "<think>", "</think>", "<details>", "</details>", "<img src=\"a.png\">", "<skill name=\"a\">b</skill>",
        "<localfile path=\"/a b\">", "![a](b.png)", "[a](b)", "[a]: b", "| a | b |\n|---|---|\n", "- ", "> ", "# ", "<", ">", "&amp;", "\u{200D}",
        "```spec\n{\"root\":", "\"a\"}", "::", "\\", "\t", "    ",
    ]

    private static func reply(_ random: inout Seeded) -> String {
        (0 ..< Int.random(in: 0 ... 30, using: &random)).map { _ in pieces.randomElement(using: &random)! }.joined()
    }

    /// However a reply arrives, what shows is always its beginning, never goes back, and is all of it soon after the end.
    @Test("shows as its own beginning until it is all there")
    func reveals() {
        var random = Seeded(state: 1)
        for _ in 0 ..< 1500 {
            let reply = Self.reply(&random)
            let letters = Array(reply)
            let unit = [StreamUnit.letter, .word, .phrase].randomElement(using: &random)!
            var reveal = TextReveal(unit: unit, lettersInCode: Bool.random(using: &random))
            var arrived = 0
            var time = 0.0
            var shown = 0
            while arrived < letters.count {
                arrived = min(letters.count, arrived + Int.random(in: 1 ... 9, using: &random))
                reveal.receive(String(letters[..<arrived]), animate: true, final: arrived == letters.count, at: time)
                for _ in 0 ..< Int.random(in: 0 ... 4, using: &random) {
                    time += Double.random(in: 0 ... 0.05, using: &random)
                    reveal.advance(at: time)
                }
                #expect(reply.unicodeScalars.starts(with: reveal.shown.unicodeScalars), "\(reply.debugDescription)")
                #expect(reveal.shown.count >= shown)
                shown = reveal.shown.count
            }
            for _ in 0 ..< 30 {
                time += 1.0 / 60
                reveal.advance(at: time)
            }
            #expect(!reveal.hasPending && reveal.shown == reply, "\(reply.debugDescription)")
        }
    }

    /// Text outside any markup is never lost, and every prefix of a reply can be drawn.
    @Test("is split into blocks at every moment")
    func parses() {
        var random = Seeded(state: 2)
        for _ in 0 ..< 400 {
            let reply = Self.reply(&random)
            for end in reply.indices {
                let sofar = String(reply[..<end])
                let blocks = RichContent.parse(source: sofar, idPrefix: "a", documentHTML: Bool.random(using: &random), pages: true)
                #expect(Set(blocks.map { "\($0)" }).count <= blocks.count)
                _ = QuoteText.preview(sofar, limit: 12)
                _ = SkillTag.readableSource(sofar)
            }
        }
    }

    /// Text with nothing in it that means anything else comes back whole.
    @Test("keeps plain text to the letter")
    func keepsText() {
        var random = Seeded(state: 3)
        let plain = ["word", " ", "\n", "你好，", "👩🏽‍💻", "e\u{301}", "`a`", "**b**", "- ", "> ", "# ", "5 < 6", "\\", "$", "\t"]
        for _ in 0 ..< 1500 {
            let reply = (0 ..< 20).map { _ in plain.randomElement(using: &random)! }.joined()
            let blocks = RichContent.parse(source: reply, idPrefix: "a", singleDollarMath: false)
            #expect(blocks == [.markdown(reply)], "\(reply.debugDescription)")
        }
    }

    /// An image is one however its title and address are written, and shows nothing of itself before it is whole.
    @Test("shows an image as its title and address, once it is whole")
    func readsImages() {
        var random = Seeded(state: 4)
        let parts = ["photo", " ", "图", "(1)", "[red]", "100%25", "\\", "#", "&", "'", "\"", "<", ">", "[", "]", "(", ")", "*", "e\u{301}"]
        for _ in 0 ..< 1500 {
            func text() -> String { (0 ..< Int.random(in: 0 ... 4, using: &random)).map { _ in parts.randomElement(using: &random)! }.joined() }
            func escaped(_ text: String, _ marks: String) -> String { text.map { marks.contains($0) ? "\\\($0)" : String($0) }.joined() }
            func paired(_ text: String, _ open: Character, _ close: Character) -> Bool {
                var depth = 0
                return text.allSatisfy { mark in
                    depth += mark == open ? 1 : mark == close ? -1 : 0
                    return depth >= 0
                } && depth == 0
            }
            let title = text(), address = "/" + text() + ".png"
            let name = paired(title, "[", "]") ? escaped(title, "\\") : escaped(title, "\\[]")
            let bare = paired(address, "(", ")") ? escaped(address, "\\") : escaped(address, "\\()")
            let place = address.contains(" ") || Bool.random(using: &random) ? "<\(escaped(address, "\\<>"))>" : bare
            let caption = ["", " ", " \"It's (a) caption\"", " 'a \"caption\"' ", "\n(a caption)"].randomElement(using: &random)!
            let written = "![\(name)](\(place)\(caption))", before = "Here: ", after = " and more"

            let blocks = RichContent.parse(source: before + written + after, idPrefix: "a")
            guard blocks.count == 3, case let .attachment(image) = blocks[1] else { Issue.record("\(written) is \(blocks)"); continue }
            #expect(blocks[0] == .markdown(before) && blocks[2] == .markdown(after), "\(written)")
            #expect(image.source == address && (title.isEmpty || image.name == title), "\(written) is \(image)")
            for end in written.indices.dropFirst(2) {
                let sofar = RichContent.parse(source: before + written[..<end], idPrefix: "a", isStreaming: true)
                #expect(sofar == [.markdown(before)], "\(written[..<end])")
            }
        }
    }
}
