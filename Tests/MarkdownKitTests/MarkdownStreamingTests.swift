import AppKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("A reply that streams in")
struct MarkdownStreamingTests {
    /// The code is in no known language: a line that takes too long to colour stays plain, which a busy machine decides.
    private static let pieces = [
        "word", "你好，", " ", "\n", "\n", "\n\n", "\n\n\n", "`code`", "**bold**", "*", "[a](https://b.c)", "[a]", "```\n", "```unknown\nlet a = 1\n", "- ", "  - ",
        "1. ", "- [x] ", "> ", "> [!NOTE]\n", "# ", "---\n", "===\n", "| a | b |\n", "|---|---|\n", "| 1 | 2 |\n", "    ", "\t", "#ff0000", "[^1]", "\n[^1]: note\n", "\n[a]: https://d.e\n",
    ]

    /// What the text looks like, without the identity of the objects that say so.
    private func look(_ text: NSAttributedString) -> [String] {
        var runs: [String] = []
        text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attributes, range, _ in
            let values = attributes.map { key, value -> String in
                switch value {
                case let spacing as MarkdownBlockSpacing: "\(key.rawValue)=\(spacing.before),\(spacing.after),\(spacing.isParagraph)"
                case let style as NSParagraphStyle where style.textBlocks.isEmpty: "\(key.rawValue)=\(style.copy())"
                case let style as NSParagraphStyle: "\(key.rawValue)=\(style.paragraphSpacingBefore),\(style.paragraphSpacing),\(style.textBlocks.count)"
                case let color as NSColor: "\(key.rawValue)=\(color.usingColorSpace(.sRGB)?.description ?? "pattern")"
                case is NSFont, is NSNumber: "\(key.rawValue)=\(value)"
                // A footnote's address is of the document it was drawn in.
                case is String, is URL: "\(key.rawValue)=\(value)".replacing(/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/, with: "document")
                default: "\(key.rawValue)=\(type(of: value))"
                }
            }
            runs.append((text.string as NSString).substring(with: range).debugDescription + values.sorted().joined(separator: ";"))
        }
        return runs
    }

    @Test("looks at every moment as it would drawn at once")
    func looksTheSame() {
        var random = Seeded(state: 1)
        for _ in 0 ..< 120 {
            let renderer = MarkdownRenderer(alerts: true)
            var source = ""
            for _ in 0 ..< 25 {
                source += Self.pieces.randomElement(using: &random)!
                // Now and then the text is changed where it was already drawn.
                if Int.random(in: 0 ..< 12, using: &random) == 0 { source = String(source.dropFirst(Int.random(in: 0 ... 3, using: &random))) }
                let streamed = renderer.document(from: [source])
                let whole = MarkdownRenderer(alerts: true).document(from: [source])
                #expect(look(streamed.fragments[0]) == look(whole.fragments[0]), "\(source.debugDescription)")
            }
        }
    }
}
