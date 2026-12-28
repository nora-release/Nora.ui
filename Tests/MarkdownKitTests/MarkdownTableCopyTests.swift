import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Native Markdown table copying")
struct MarkdownTableCopyTests {
    @Test("table metadata retains exact Markdown including spacing, escapes and alignment")
    func retainsTableSource() throws {
        let source = """
        Before

        | 名称 👩🏽‍💻  |  内容 |
        | :--- | ---: |
        | **Nora** | `a\\|b` |
        | Next | 42 |

        After
        """
        let text = MarkdownRenderer().attributedString(from: source)
        var tableRanges: [NSRange] = []
        var tables: [MarkdownTableMetadata] = []
        text.enumerateAttribute(.markdownTable, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            guard let metadata = value as? MarkdownTableMetadata else { return }
            tableRanges.append(range)
            tables.append(metadata)
        }
        let metadata = try #require(tables.first)
        #expect(tables.count == 1)
        #expect(metadata.source == "| 名称 👩🏽‍💻  |  内容 |\n| :--- | ---: |\n| **Nora** | `a\\|b` |\n| Next | 42 |")
        #expect(metadata.table.numberOfColumns == 2)
        #expect(text.attributedSubstring(from: tableRanges[0]).string == "名称 👩🏽‍💻\n内容\nNora\na|b\nNext\n42\n")
        #expect(text.attribute(.markdownTable, at: 0, effectiveRange: nil) == nil)
        #expect(text.attribute(.markdownTable, at: text.length - 1, effectiveRange: nil) == nil)
    }

    @Test("adjacent tables copy their own Markdown without neighboring text")
    func copiesIndependentTables() throws {
        _ = NSApplication.shared
        let first = try metadata("A | B\n--- | ---\nOne | Two")
        let second = try metadata("C | D\n--- | ---\nThree | Four")
        let view = MarkdownTableCopyView(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        let button = try #require(view.subviews.compactMap { $0 as? MarkdownActionButton }.first)
        var copied: [String] = []
        view.onCopy = { copied.append($0) }
        view.metadata = first
        button.performClick(nil)
        view.metadata = second
        button.performClick(nil)
        view.metadata = nil
        button.performClick(nil)
        #expect(copied == [first.source, second.source])
        #expect(button.accessibilityLabel() == "Copy table")
        #expect(button.accessibilityIdentifier() == "markdown.table.copy")
    }

    @Test("success feedback belongs to the currently displayed table")
    func isolatesCopyFeedback() throws {
        _ = NSApplication.shared
        let first = try metadata("A | B\n--- | ---\nOne | Two")
        let second = try metadata("C | D\n--- | ---\nThree | Four")
        let view = MarkdownTableCopyView(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        let button = try #require(view.subviews.compactMap { $0 as? MarkdownActionButton }.first)
        view.metadata = first
        view.copyDidComplete(text: first.source)
        #expect(!button.isShowingCopyFeedback)
        button.performClick(nil)
        view.copyDidComplete(text: second.source)
        #expect(!button.isShowingCopyFeedback)
        view.copyDidComplete(text: first.source)
        #expect(button.isShowingCopyFeedback)
        #expect(button.alphaValue == 1)
        #expect(button.accessibilityValue() as? String == "Copied")
        view.metadata = second
        #expect(!button.isShowingCopyFeedback)
        #expect(button.alphaValue == 0)
        view.copyDidComplete(text: first.source)
        #expect(!button.isShowingCopyFeedback)
        button.performClick(nil)
        view.copyDidComplete(text: second.source)
        #expect(button.isShowingCopyFeedback)
        view.resetCopyFeedback()
        #expect(!button.isShowingCopyFeedback)
        #expect(button.alphaValue == 0)
    }

    @Test("streaming updates preserve source spacing and reuse feedback only for unchanged source")
    func updatesStreamingSource() throws {
        _ = NSApplication.shared
        let first = try metadata("A | B\n--- | ---\nFirst | **value**")
        let sameSource = try metadata(first.source)
        let expanded = try metadata(first.source + "\nLater | `a\\|b`")
        let view = MarkdownTableCopyView(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        let button = try #require(view.subviews.compactMap { $0 as? MarkdownActionButton }.first)
        var copied: String?
        view.onCopy = { copied = $0 }
        view.metadata = first
        button.performClick(nil)
        view.copyDidComplete(text: first.source)
        view.metadata = sameSource
        #expect(button.isShowingCopyFeedback)
        view.metadata = expanded
        #expect(!button.isShowingCopyFeedback)
        button.performClick(nil)
        #expect(copied == expanded.source)
    }

    private func metadata(_ source: String) throws -> MarkdownTableMetadata {
        let text = MarkdownRenderer().attributedString(from: source)
        return try #require(text.attribute(.markdownTable, at: 0, effectiveRange: nil) as? MarkdownTableMetadata)
    }
}
