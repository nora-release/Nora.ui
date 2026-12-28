import AppKit
import CodeKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite(.serialized)
struct MarkdownFileIconTests {
    @Test
    func `language names and aliases match the original highlighter`() {
        for (input, name) in [("tsx", "TSX"), ("jsx", "JSX"), ("SCSS", "SCSS"), ("rs", "Rust"), ("python", "Python"), ("unknown-language", "Plaintext")] {
            #expect(MarkdownCodeBlock(language: input, source: "").displayLanguage == name)
        }
        #expect(MarkdownCodeBlock(language: nil, source: "").displayLanguage == "Plaintext")
        #expect(CodeLanguage.matching("js")?.icon == .iconJavascript)
        #expect(CodeLanguage.matching("typescript")?.icon == .iconTypescript)
    }

    @Test
    func `a language draws the same icon as its files, and a plain file's when none stands for it`() throws {
        _ = NSApplication.shared
        #expect(CodeLanguage.languages.count == 235)
        #expect(CodeLanguage.languages.filter { $0.icon != nil }.count > 160)
        for language in CodeLanguage.languages {
            let image = try #require(MarkdownFileIcon.image(language: language.id))
            #expect(image.size == NSSize(width: 18, height: 18))
            #expect(!image.isTemplate)
        }
        #expect(MarkdownFileIcon.image(language: "swift", size: 16) === MarkdownFileIcon.image(path: "App.swift", size: 16))
        #expect(MarkdownFileIcon.image(language: nil) === MarkdownFileIcon.image(language: "unknown-language"))
        #expect(MarkdownFileIcon.image(language: "swift", size: 0) == nil)
    }

    @Test
    func `a path's icon is drawn at its size and reused`() {
        let image = MarkdownFileIcon.image(path: "/repo/.env.local", size: 16)
        #expect(image?.size == NSSize(width: 16, height: 16))
        #expect(MarkdownFileIcon.image(path: "/repo/.env.local", size: 16) === image)
    }
}
