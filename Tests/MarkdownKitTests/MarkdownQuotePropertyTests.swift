import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Any quote")
struct MarkdownQuotePropertyTests {
    private static let pieces = [
        "one", "two", "one two", " ", " ", " ", "\n", "\n\n", "caf\u{E9}", "cafe\u{301}", "👩🏽‍💻", "你好，", "**", "*", "`", "~~", "- ", "1. ", "> ", "# ", "[one](https://a.b)", "```\n", "&amp;", "\\*", "| a | one |\n|---|---|\n| two | b |\n\n",
    ]

    private func document(_ random: inout Seeded) -> String {
        (0 ..< Int.random(in: 1 ... 24, using: &random)).map { _ in Self.pieces.randomElement(using: &random)! }.joined()
    }

    /// Where a text stands in another, unit by unit.
    private func places(of text: String, in source: String) -> [Int] {
        let text = Array(text.utf16), source = Array(source.utf16)
        guard !text.isEmpty, text.count <= source.count else { return [] }
        return (0 ... source.count - text.count).filter { source[$0 ..< $0 + text.count].elementsEqual(text) }
    }

    @Test("is recorded by its place exactly when it stands there once")
    func isRecordedWhenUnique() {
        var random = Seeded(state: 61)
        for _ in 0 ..< 3000 {
            let source = document(&random), units = Array(source.utf16)
            let start = Int.random(in: 0 ..< units.count, using: &random)
            let cut = String(decoding: units[start ..< min(units.count, start + Int.random(in: 0 ... 8, using: &random))], as: UTF16.self)
            let text = Bool.random(using: &random) ? cut : Self.pieces.randomElement(using: &random)!
            let places = places(of: text, in: source)
            #expect(QuoteText.uniqueRange(of: text, in: source) == (places.count == 1 ? NSRange(location: places[0], length: text.utf16.count) : nil), "\(text.debugDescription) in \(source.debugDescription)")
        }
    }

    /// A reader selects any part of a message and quotes it, without the blanks around it; opened
    /// later, the quote shows the same words where the message has them.
    @Test("is found again as the words that were quoted")
    func isFoundAgain() {
        var random = Seeded(state: 62)
        for _ in 0 ..< 3000 {
            let source = document(&random)
            let shown = MarkdownRenderer().attributedString(from: source).string
            guard !shown.isEmpty else { continue }
            let from = shown.indices.randomElement(using: &random)!
            let quoted = shown[from...].prefix(Int.random(in: 1 ... 12, using: &random)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard let place = QuoteText.uniqueRange(of: quoted, in: source) else { continue }
            let found = MarkdownQuoteFocus.range(source: source, sourceRange: place, rendered: shown, expectedText: quoted)
            #expect(found.map { (shown as NSString).substring(with: $0) } == quoted, "\(quoted.debugDescription) from \(source.debugDescription) shown as \(shown.debugDescription)")
        }
    }
}
