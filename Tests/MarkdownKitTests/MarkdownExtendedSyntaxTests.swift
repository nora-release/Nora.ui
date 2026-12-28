import AppKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Markdown tags, colours and alerts")
struct MarkdownExtendedSyntaxTests {
    private func render(_ source: String, alerts: Bool = false) -> NSAttributedString {
        MarkdownRenderer(alerts: alerts).attributedString(from: source)
    }

    private func attribute<Value>(_ key: NSAttributedString.Key, of word: String, in text: NSAttributedString, as _: Value.Type) -> Value? {
        let range = (text.string as NSString).range(of: word)
        guard range.location != NSNotFound else { return nil }
        return text.attribute(key, at: range.location, effectiveRange: nil) as? Value
    }

    @Test("Raised, lowered and underlined text loses its tags")
    func tags() throws {
        let text = render("H<sub>two</sub>O x<sup>three</sup> <ins>under</ins> <b><i>both</i></b> <del>gone</del>")
        #expect(text.string == "Htwo" + "O xthree under both gone")
        let body = try #require(attribute(.font, of: "H", in: text, as: NSFont.self)).pointSize
        #expect(try #require(attribute(.font, of: "two", in: text, as: NSFont.self)).pointSize == body * 0.75)
        #expect(try #require(attribute(.baselineOffset, of: "two", in: text, as: CGFloat.self)) < 0)
        #expect(try #require(attribute(.baselineOffset, of: "three", in: text, as: CGFloat.self)) > 0)
        #expect(attribute(.underlineStyle, of: "under", in: text, as: Int.self) == NSUnderlineStyle.single.rawValue)
        #expect(attribute(.strikethroughStyle, of: "gone", in: text, as: Int.self) == NSUnderlineStyle.single.rawValue)
        let both = try #require(attribute(.font, of: "both", in: text, as: NSFont.self))
        #expect(NSFontManager.shared.traits(of: both).contains(.italicFontMask))
    }

    @Test("A tag left open, one not known, and one in code stay as written")
    func literalTags() {
        #expect(render("a <sub>b").string == "a <sub>b")
        #expect(render("a <blink>b</blink>").string == "a <blink>b</blink>")
        #expect(render("`<sub>b</sub>` `a<br>b`").string == "<sub>b</sub> a<br>b")
    }

    @Test("Every way of writing <br> breaks the line, and copies as one")
    func lineBreaks() {
        let text = render("one<br>two<br/>three<br >four< br/>five")
        #expect(text.string == "one\u{2028}two\u{2028}three\u{2028}four\u{2028}five")
        #expect(text.markdownCopyText(in: NSRange(location: 0, length: text.length)) == "one\ntwo\nthree\nfour\nfive")
        #expect(render("| A |\n| - |\n| x<br>y |").string.contains("x\u{2028}y"))
    }

    @Test("Keys are written as the Mac writes them, on a chip")
    func keys() {
        let text = render("Press <kbd>mod+c</kbd>")
        #expect(text.string == "Press ⌘ C")
        #expect(attribute(.markdownInlineCode, of: "⌘", in: text, as: NSColor.self) != nil)
    }

    @Test("Code that names a colour shows it, and copies without it", arguments: ["#0969DA", "#09d", "rgb(9, 105, 218)", "hsl(212, 92%, 45%)"])
    func colors(code: String) throws {
        let text = render("Blue is `\(code)`.")
        #expect(text.string.contains("\u{FFFC}"))
        #expect(text.markdownCopyText(in: NSRange(location: 0, length: text.length)) == "Blue is \(code).")
        let color = try #require(MarkdownColorModel.color(in: code)?.usingColorSpace(.sRGB))
        #expect(color.blueComponent > 0.8 && color.redComponent < 0.1)
    }

    @Test("Code that names no colour stays plain", arguments: ["#12", "#12345g", "rgb(300, 0, 0)", "hsl(0, 120%, 0%)", "#1234567"])
    func notColors(code: String) {
        #expect(!render("`\(code)`").string.contains("\u{FFFC}"))
    }

    @Test("An alert has its title, its colour and text as strong as the document's", arguments: MarkdownAlert.allCases)
    func alerts(alert: MarkdownAlert) throws {
        let source = "> [!\(alert.rawValue.uppercased())]\n> Body text"
        let text = render(source, alerts: true)
        #expect(text.markdownCopyText(in: NSRange(location: 0, length: text.length)) == "\(alert.title)\nBody text")
        #expect(attribute(.foregroundColor, of: alert.title, in: text, as: NSColor.self) == alert.color)
        #expect(attribute(.foregroundColor, of: "Body", in: text, as: NSColor.self) == MarkdownStyle.text)
        #expect(attribute(.markdownQuoteBars, of: "Body", in: text, as: [CGFloat: MarkdownQuoteBar].self)?[0]?.color == alert.color)
        // A reply in a conversation keeps it a quote.
        #expect(render(source).string.hasPrefix("[!"))
    }

    @Test("A table's divider may be one dash, and formulas in its cells keep their pipes")
    func tableFormulas() throws {
        let source = "|A|$x^2$|\n|:-|-|\n| $|3| = 3$ | costs $5 and $6 |\n| `$a$` | $\\nope{$ |"
        let text = MarkdownRenderer(tableFormulas: true).attributedString(from: source)
        var formulas: [String] = []
        text.enumerateAttribute(.markdownCellFormula, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            if let value = value as? String { formulas.append(value) }
        }
        #expect(formulas == ["$x^2$", "$|3| = 3$"])
        #expect(text.string.contains("costs $5 and $6"))
        #expect(text.string.contains("$\\nope{$"))
        #expect(text.markdownCopyText(in: NSRange(location: 0, length: text.length)).contains("$|3| = 3$"))
    }

    @Test("Text after an alert's name is its first line, and other names are quotes")
    func alertForms() {
        #expect(MarkdownAlert.read(["[!TIP] One", "Two"])?.body == ["One", "Two"])
        #expect(MarkdownAlert.read(["[!TIP]"])?.body == [])
        #expect(MarkdownAlert.read(["[!OTHER]", "Two"]) == nil)
        #expect(MarkdownAlert.read(["Text [!TIP]"]) == nil)
    }
}
