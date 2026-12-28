import AppKit
import ContentKit
@testable import MarkdownKit
import Testing
import ThemeKit

@MainActor
@Suite("Any Markdown")
struct MarkdownPropertyTests {
    private static let pieces = [
        "word", " ", "\n", "\n\n", "\r\n", "你好，", "👩🏽‍💻", "e\u{301}", "`", "``", "```", "```swift\n", "~~~\n", "*", "**", "_", "~~", "[", "](", ")", "[^1]",
        "[^1]: note", "[a]: b", "![", "| a | b |\n|---|:-:|\n", "| ", " |", "- ", "- [ ] ", "1. ", "999999999999999999999. ", "> ", "> [!NOTE]\n", "# ", "####### ",
        "---", "===", "<", ">", "<br>", "&amp;", "&#x110000;", "\\", "\t", "    ", "#ff0000", "https://a.b/c?d=(e)", "[Write](timeline-skill://tag?label=Write)", "\u{0}", "\u{200D}", "\u{FFFC}",
    ]

    private static func document(_ random: inout Seeded) -> String {
        (0 ..< Int.random(in: 0 ... 40, using: &random)).map { _ in pieces.randomElement(using: &random)! }.joined()
    }

    /// Drawn again from what is kept, or by a renderer that never saw it, a document is the same.
    @Test("draws, and draws the same from the cache")
    func draws() {
        var random = Seeded(state: 1)
        let renderer = MarkdownRenderer()
        for _ in 0 ..< 1200 {
            let source = Self.document(&random)
            let first = renderer.document(from: [source])
            let again = renderer.document(from: [source])
            let fresh = MarkdownRenderer().document(from: [source])
            #expect(first.fragments[0].string == again.fragments[0].string, "\(source.debugDescription)")
            #expect(first.fragments[0].string == fresh.fragments[0].string, "\(source.debugDescription)")
            #expect(first.footnotes.string == again.footnotes.string, "\(source.debugDescription)")
        }
    }

    /// A size chosen in Settings makes every part of a document larger or smaller alike, also for a
    /// renderer that drew it in another size before.
    @Test("is drawn in the chosen size, each part in proportion")
    func followsTheChosenSize() {
        defer { ThemeTypography.shared.select(.init()) }
        var random = Seeded(state: 3)
        let renderer = MarkdownRenderer()
        for _ in 0 ..< 600 {
            let source = Self.document(&random)
            ThemeTypography.shared.select(.init())
            let standard = renderer.attributedString(from: source)
            ThemeTypography.shared.select(.init(size: random.pick([10, 11, 17, 20])))
            let scale = ThemeTypography.shared.choice.scale
            let chosen = renderer.attributedString(from: source)
            guard chosen.string == standard.string else {
                Issue.record("\(source.debugDescription) says something else at \(scale)")
                continue
            }
            chosen.enumerateAttribute(.font, in: NSRange(location: 0, length: chosen.length)) { font, range, _ in
                guard let size = (font as? NSFont)?.pointSize,
                      let standardSize = (standard.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)?.pointSize else { return }
                #expect(abs(size - standardSize * scale) < 0.01, "\((chosen.string as NSString).substring(with: range).debugDescription) in \(source.debugDescription)")
            }
        }
    }

    @Test("sets formulas in the chosen size")
    func setsFormulasInTheChosenSize() async throws {
        defer { ThemeTypography.shared.select(.init()) }
        var random = Seeded(state: 4)
        let renderer = MarkdownRichContentRenderer(), appearance = try #require(NSAppearance(named: .aqua))
        for index in 0 ..< 40 {
            let source = (0 ... Int.random(in: 0 ... 3, using: &random)).map { _ in random.pick(["x^2", "\\frac{a}{b}", "+", "\\sum_{i=0}^n i", "\\sqrt{y}", "z"]) }.joined(separator: " ")
            let formula = RichContent(id: "\(index)", kind: .math, source: source, isInline: random.once(in: 2))
            ThemeTypography.shared.select(.init())
            let standard = try await renderer.render(formula, width: 1600, appearance: appearance).size
            ThemeTypography.shared.select(.init(size: random.pick([10, 17, 20])))
            let scale = ThemeTypography.shared.choice.scale
            let chosen = try await renderer.render(formula, width: 1600, appearance: appearance).size
            // Its edges stand on whole points, and a little room is kept around it at any size.
            #expect(abs(chosen.width - standard.width * scale) < 8, "\(source) was \(standard), is \(chosen) at \(scale)")
            let grew = chosen.height > standard.height && chosen.width > standard.width
            let shrank = chosen.height < standard.height && chosen.width < standard.width
            #expect(scale > 1 ? grew : shrank, "\(source) was \(standard), is \(chosen) at \(scale)")
        }
    }

    /// All but what a fence says after its marks, which is no text of the document.
    @Test("keeps every word")
    func keepsWords() {
        var random = Seeded(state: 2)
        let marks = ["**", "*", " ", " ", "\n", "\n\n", "- ", "> ", "# ", "1. ", "    ", "\n```\n"]
        for _ in 0 ..< 1200 {
            var words: [String] = []
            let source = (0 ..< 25).map { position in
                guard Bool.random(using: &random) else { return marks.randomElement(using: &random)! }
                words.append("word\(position)x")
                return words.last!
            }.joined()
            let drawn = MarkdownRenderer().attributedString(from: source).string
            #expect(words.allSatisfy(drawn.contains), "\(source.debugDescription) drew \(drawn.debugDescription)")
        }
    }
}
