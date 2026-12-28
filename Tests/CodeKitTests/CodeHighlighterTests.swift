import AppKit
import Testing
import ThemeKit
import CodeKit

@MainActor
@Suite("Native Shiki highlighting")
struct CodeHighlighterTests {
    @Test
    func `Swift keywords and strings receive distinct native syntax colors`() throws {
        let code = "let greeting = \"你好 🐈\"\nprint(greeting)\n"
        let rendered = CodeHighlighter().attributedString(code: code, language: "swift")
        #expect(rendered.string.utf16.elementsEqual(code.utf16))
        let keyword = try color(rendered, at: 0, appearance: .aqua)
        let stringRange = (code as NSString).range(of: "你好")
        let string = try color(rendered, at: stringRange.location, appearance: .aqua)
        #expect(keyword != string)
        let font = try #require(rendered.attribute(.font, at: stringRange.location, effectiveRange: nil) as? NSFont)
        #expect(font.isFixedPitch)
    }

    @Test
    func `A language's first code is coloured to the end of its line`() throws {
        let code = "const person = { name: \"Alice\", age: 30 }; type PersonType = typeof person"
        let highlighter = CodeHighlighter()
        let first = highlighter.attributedString(code: code, language: "tsx")
        let later = highlighter.attributedString(code: code + " ", language: "tsx")
        for offset in 0 ..< (code as NSString).length {
            #expect(try color(first, at: offset, appearance: .aqua) == color(later, at: offset, appearance: .aqua))
        }
    }

    @Test(arguments: ["swift", nil])
    func `a highlighter already in use draws in the text size chosen since`(language: String?) throws {
        let highlighter = CodeHighlighter(fontSize: 13)
        func pointSize() throws -> CGFloat {
            let text = highlighter.attributedString(code: "let ready = true", language: language)
            return try #require(text.attribute(.font, at: 0, effectiveRange: nil) as? NSFont).pointSize
        }
        let standard = try pointSize()
        ThemeTypography.shared.select(.init(size: 20))
        defer { ThemeTypography.shared.select(.init()) }
        #expect(try abs(pointSize() - standard * ThemeTypography.shared.choice.scale) < 0.01)
    }

    @Test
    func `JSON strings and boolean literals receive distinct syntax colors`() throws {
        let code = "{\n  \"ready\": true,\n  \"name\": \"Nora\"\n}\n"
        let rendered = CodeHighlighter().attributedString(code: code, language: "json")
        #expect(rendered.string == code)
        let source = code as NSString
        let string = try color(rendered, at: source.range(of: "Nora").location, appearance: .aqua)
        let value = try color(rendered, at: source.range(of: "true").location, appearance: .aqua)
        #expect(string != value)
    }

    @Test
    func `Common language aliases use the same native highlighting`() throws {
        let highlighter = CodeHighlighter()
        let code = "const greeting = \"Nora\";\n"
        let canonical = highlighter.attributedString(code: code, language: "javascript")
        let alias = highlighter.attributedString(code: code, language: "js")
        #expect(alias === canonical)
        #expect(alias.string == code)
        let keyword = try color(alias, at: 0, appearance: .aqua)
        let string = try color(alias, at: (code as NSString).range(of: "Nora").location, appearance: .aqua)
        #expect(keyword != string)
    }

    @Test
    func `Unicode code units, CRLF, tabs, and trailing blank lines remain exact`() {
        let highlighter = CodeHighlighter()
        let decomposed = "let cafe\u{301} = \"👩🏽‍💻\"\r\n\tprint(cafe\u{301})\r\n\r\n"
        let precomposed = "let café = \"👩🏽‍💻\"\r\n\tprint(café)\r\n\r\n"
        for code in [decomposed, precomposed, decomposed] {
            let rendered = highlighter.attributedString(code: code, language: "swift")
            #expect(rendered.string.utf16.elementsEqual(code.utf16))
            #expect(rendered.length == code.utf16.count)
        }
    }

    @Test
    func `Missing and unsupported languages and oversized code remain selectable plain text`() throws {
        let highlighter = CodeHighlighter()
        let code = "\t**literal** <html> 🐈\n"
        for language in [nil, "text", "ansi", "nora-unknown-language"] as [String?] {
            let rendered = highlighter.attributedString(code: code, language: language)
            #expect(rendered.string.utf16.elementsEqual(code.utf16))
            #expect(rendered.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor == CodeHighlighter.plainText)
            let font = try #require(rendered.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
            #expect(font.isFixedPitch)
        }
        let oversized = String(repeating: "let value = 1\n", count: 2000)
        let tooManyLines = String(repeating: "let value = 1\r\n", count: 501)
        for code in [oversized, tooManyLines] {
            let rendered = highlighter.attributedString(code: code, language: "swift")
            #expect(rendered.string == code)
            #expect(rendered.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor == CodeHighlighter.plainText)
        }
    }

    @Test
    func `The same token follows both light and dark appearances without retokenizing`() throws {
        let highlighter = CodeHighlighter()
        let code = "let value = 42"
        let rendered = highlighter.attributedString(code: code, language: "swift")
        let light = try color(rendered, at: 0, appearance: .aqua)
        let dark = try color(rendered, at: 0, appearance: .darkAqua)
        #expect(light != dark)
        #expect(highlighter.attributedString(code: code, language: "swift") === rendered)
        #expect(highlighter.attributedString(code: code, language: " SWIFT ") === rendered)
    }

    @Test
    func `Repeated highlighting reuses the completed result`() {
        let highlighter = CodeHighlighter()
        let code = "struct Message {\n    let id: String\n    let text: String\n}\n"
        let started = ContinuousClock.now
        let rendered = highlighter.attributedString(code: code, language: "swift")
        let first = started.duration(to: .now)
        let warmStart = ContinuousClock.now
        let warm = highlighter.attributedString(code: code, language: "swift")
        let cached = warmStart.duration(to: .now)
        print("Shiki first highlight: \(first), cache: \(cached)")
        #expect(warm === rendered)
    }

    @Test
    func `Highlighted code takes each theme's code colours when the theme changes`() throws {
        defer { ThemeKit.Theme.select(ThemeKit.Theme.all[0].id) }
        let rendered = CodeHighlighter().attributedString(code: "let value = 42", language: "swift")
        var keywords: [String: NSColor] = [:]
        for theme in ThemeKit.Theme.all {
            ThemeKit.Theme.select(theme.id)
            keywords[theme.id] = try color(rendered, at: 0, appearance: .aqua)
        }
        // The themes' own keyword colours: Vitesse's green, GitHub's red, Vercel's pink.
        #expect(try hex(#require(keywords["vitesse"])) == 0x1E754F)
        #expect(try hex(#require(keywords["github"])) == 0xCF222E)
        #expect(try hex(#require(keywords["vercel"])) == 0xB32C62)
    }

    private func hex(_ color: NSColor) -> UInt32 {
        let channel = { (value: CGFloat) in UInt32((value * 255).rounded()) }
        return channel(color.redComponent) << 16 | channel(color.greenComponent) << 8 | channel(color.blueComponent)
    }

    private func color(_ text: NSAttributedString, at location: Int, appearance: NSAppearance.Name) throws -> NSColor {
        let dynamic = try #require(text.attribute(.foregroundColor, at: location, effectiveRange: nil) as? NSColor)
        let appearance = try #require(NSAppearance(named: appearance))
        var resolved: NSColor?
        appearance.performAsCurrentDrawingAppearance {
            resolved = dynamic.usingColorSpace(.sRGB)
        }
        return try #require(resolved)
    }
}
