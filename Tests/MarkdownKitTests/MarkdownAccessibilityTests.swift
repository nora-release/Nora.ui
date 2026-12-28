import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Native Markdown accessibility")
struct MarkdownAccessibilityTests {
    @Test("link and footnote text expose native interactive text while plain messages remain static")
    func linksExposeInteractiveText() {
        let view = makeView("Plain message")
        _ = view.accessibilityChildren()
        #expect(view.accessibilityRole() == .staticText)
        for source in ["Read [Nora](https://nora.ai)", "Text[^n]\n\n[^n]: Note"] {
            view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: source))
            _ = view.accessibilityChildren()
            #expect(view.accessibilityRole() == .textArea)
        }
        view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: "Plain again"))
        _ = view.accessibilityChildren()
        #expect(view.accessibilityRole() == .staticText)
    }

    @Test("task accessibility preserves Unicode labels and exposes readonly checkbox states")
    func taskLabelsAndStates() throws {
        let view = makeView("- [ ] 阅读 👩🏽‍💻 说明\n- [x] 已完成 你好\n- 普通列表")
        let first = view.markdownAccessibilityChildren().compactMap { $0 as? NSAccessibilityElement }
        let second = view.markdownAccessibilityChildren().compactMap { $0 as? NSAccessibilityElement }
        #expect(first.count == 2)
        #expect(second.count == first.count)
        #expect(first[0] === second[0])
        #expect(first[1] === second[1])
        #expect(first.map { $0.accessibilityLabel() } == ["阅读 👩🏽‍💻 说明", "已完成 你好"])
        #expect(first.map { ($0.accessibilityValue() as? NSNumber)?.boolValue } == [false, true])
        for element in first {
            #expect(element.accessibilityRole() == .checkBox)
            #expect(!element.isAccessibilityEnabled())
            #expect((element.accessibilityParent() as? MarkdownSelectableTextView) === view)
        }
    }

    @Test("task frames use screen coordinates and follow wrapped native layout")
    func taskScreenFrames() throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 180, y: 240, width: 500, height: 400), styleMask: [.titled], backing: .buffered, defer: false)
        let view = makeView("- [ ] \(String(repeating: "需要阅读 👩🏽‍💻 的长说明", count: 6))\n- [x] 已完成")
        view.frame.origin = NSPoint(x: 30, y: 40)
        try #require(window.contentView).addSubview(view)
        let elements = view.markdownAccessibilityChildren().compactMap { $0 as? NSAccessibilityElement }
        #expect(elements.count == 2)
        let manager = try #require(view.layoutManager)
        let storage = try #require(view.textStorage)
        var expectedFrames: [NSRect] = []
        storage.enumerateAttribute(.markdownTaskMarker, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            guard let task = value as? MarkdownTaskMarker else { return }
            let glyph = manager.glyphIndexForCharacter(at: range.location)
            let line = manager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
            let rect = NSRect(x: view.textContainerOrigin.x + task.indent, y: view.textContainerOrigin.y + line.midY - 6.5, width: 13, height: 13)
            expectedFrames.append(window.convertToScreen(view.convert(rect, to: nil)))
        }
        #expect(elements.map { $0.accessibilityFrame() } == expectedFrames)
        #expect(elements.allSatisfy {
            abs($0.accessibilityFrame().width - 13) < 0.001 && abs($0.accessibilityFrame().height - 13) < 0.001
        })
        #expect(elements[0].accessibilityLabel()?.contains("👩🏽‍💻") == true)
        #expect(elements[0].accessibilityFrame() != elements[1].accessibilityFrame())
    }

    @Test("task accessibility refreshes values and discards removed markers")
    func updatesAndRemoval() throws {
        let view = makeView("- [ ] 初始任务 👩🏽‍💻\n- [x] 第二项")
        let initial = view.markdownAccessibilityChildren().compactMap { $0 as? NSAccessibilityElement }
        #expect(initial.count == 2)
        view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: "- [x] 更新任务 👩🏽‍💻"))
        let updated = view.markdownAccessibilityChildren().compactMap { $0 as? NSAccessibilityElement }
        #expect(updated.count == 1)
        #expect(updated[0] === initial[0])
        #expect(updated[0].accessibilityLabel() == "更新任务 👩🏽‍💻")
        #expect((updated[0].accessibilityValue() as? NSNumber)?.boolValue == true)
        view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: "普通正文"))
        #expect(view.markdownAccessibilityChildren().isEmpty)
        #expect(view.markdownAccessibilityChildren().isEmpty)
    }

    private func makeView(_ markdown: String) -> MarkdownSelectableTextView {
        let view = MarkdownSelectableTextView(frame: NSRect(x: 0, y: 0, width: 220, height: 600), textContainer: nil)
        view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: markdown))
        return view
    }
}
