import Testing
@testable import NoraUI

@MainActor
@Suite("Highlighter")
struct HighlighterTests {
    @Test("takes LobeHub UI's defaults and trims the code")
    func defaults() {
        let highlighter = Highlighter("\n  let a = 1  \n\n")
        #expect(highlighter.code == "let a = 1")
        #expect(highlighter.language == "markdown")
        #expect(highlighter.copyable)
        #expect(highlighter.showLanguage)
        #expect(highlighter.variant == .filled)
        #expect(!highlighter.fullFeatured)
        #expect(highlighter.collapsible)
        #expect(highlighter.fileName == nil)
        #expect(Highlighter("x", fileName: "").fileName == nil)
    }

    @Test("names a language and its icon's file as LobeHub UI does")
    func languageNames() {
        #expect(HighlighterLanguage.displayName("tsx") == "TSX")
        #expect(HighlighterLanguage.displayName("TS") == "TypeScript")
        #expect(HighlighterLanguage.displayName("nora-unknown") == "Plaintext")
        #expect(HighlighterLanguage.filename("typescript") == "*.ts")
        #expect(HighlighterLanguage.filename("nora-unknown") == "*.txt")
        #expect(HighlighterLanguage.filename("") == "Plaintext")
    }

    @Test("the language select lists Plaintext first and picks a language by its id")
    func languageSelect() {
        #expect(HighlighterLanguageSelect.options.count == 236)
        #expect(HighlighterLanguageSelect.optionValue("ts") == "typescript")
        #expect(HighlighterLanguageSelect.optionValue("nora-unknown") == "plaintext")
    }

    @Test("pads the code unless borderless")
    func padding() {
        #expect(HighlighterVariant.filled.padded)
        #expect(HighlighterVariant.outlined.padded)
        #expect(!HighlighterVariant.borderless.padded)
    }

    @Test("carries Shiki's colours into SwiftUI text, character for character")
    func attributed() {
        let code = "let greeting = \"你好 🐈\""
        let text = HighlighterText.highlighted(code, language: "swift")
        #expect(String(text.characters) == code)
        #expect(text.runs.count > 1)
    }
}
