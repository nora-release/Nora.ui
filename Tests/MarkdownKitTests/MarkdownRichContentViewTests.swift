import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("HTML preview state and controls", .serialized)
struct MarkdownRichContentViewTests {
    @Test("unsupported native content keeps selectable original source across resize and recovers after editing")
    func retainsFailedSource() async throws {
        _ = NSApplication.shared
        var renders = 0
        let view = MarkdownRichContentView { content, width, _ in
            renders += 1
            if content.source == "unsupported" { throw MarkdownRichRenderingError.invalidSource }
            return .init(image: NSImage(size: NSSize(width: width, height: 24)), size: NSSize(width: width, height: 24))
        }
        defer { view.invalidate() }
        let appearance = try #require(NSAppearance(named: .aqua))
        var updates = 0
        let failed = RichContent(id: "source", kind: .mermaid, source: "unsupported")
        view.configure(content: failed, width: 420, appearance: appearance, onHeightChanged: { updates += 1 })
        for _ in 0..<100 where updates == 0 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(view.isShowingSource)
        let text = try #require(descendants(view).compactMap { $0 as? NSTextView }.first)
        #expect(text.isSelectable && text.string == failed.source)
        view.configure(content: failed, width: 280, appearance: appearance, onHeightChanged: { updates += 1 })
        await Task.yield()
        #expect(view.isShowingSource && renders == 1)
        view.configure(content: .init(id: failed.id, kind: .mermaid, source: "corrected"), width: 280, appearance: appearance, onHeightChanged: { updates += 1 })
        for _ in 0..<100 where renders < 2 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(!view.isShowingSource && renders == 2)
        view.configure(content: failed, width: 280, appearance: appearance, onHeightChanged: { updates += 1 })
        for _ in 0..<100 where renders < 3 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(view.isShowingSource)
        view.configure(content: .init(id: failed.id, kind: .mermaid, source: "corrected"), width: 280, appearance: appearance, onHeightChanged: { updates += 1 })
        for _ in 0..<100 where renders < 4 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(!view.isShowingSource && renders == 4)
        #expect(descendants(view).compactMap { $0 as? NSImageView }.first?.image != nil)
    }

    @Test("fragments force source without replacing the user's document mode")
    func preservesChosenDocumentMode() {
        var state = MarkdownHTMLPreviewState()
        state.update(source: "<div>片段</div>", isStreaming: true)
        #expect(state.effectiveMode == .source)
        state.update(source: "<!doctype html><html><head>", isStreaming: true)
        #expect(state.effectiveMode == .preview)
        #expect(state.isLoadingPreview)
        state.select(.source)
        state.update(source: "<!doctype html><html><head></head><body>正文", isStreaming: true)
        #expect(state.effectiveMode == .source)
        #expect(state.liveCommitted)
        state.update(source: "<!doctype html><html><body>正文</body></html>", isStreaming: false)
        #expect(state.effectiveMode == .source)
    }

    @Test("script detection defers initial preview while a previously committed live preview stays live")
    func retainsStreamingGate() {
        var deferred = MarkdownHTMLPreviewState()
        deferred.update(source: "<html><head><SCRIPT src='demo.js'></SCRIPT></head>", isStreaming: true)
        #expect(deferred.scriptLocked && deferred.headClosed)
        #expect(deferred.isLoadingPreview)
        deferred.update(source: "<html><head></head>", isStreaming: true)
        #expect(deferred.scriptLocked && deferred.isLoadingPreview)
        deferred.update(source: "<html></html>", isStreaming: true)
        #expect(deferred.isStable)
        deferred.update(source: "<html></html>", isStreaming: false)
        deferred.update(source: "<html><style>body {color:red}</style>", isStreaming: true)
        #expect(!deferred.scriptLocked && deferred.headClosed && deferred.liveCommitted)
        deferred.update(source: "<html><style></style><script>late()</script>", isStreaming: true)
        #expect(deferred.scriptLocked && deferred.liveCommitted && deferred.isStable)
        var ordinary = MarkdownHTMLPreviewState()
        ordinary.update(source: "<html><head><scripture>Text</scripture></head>", isStreaming: true)
        #expect(!ordinary.scriptLocked && ordinary.liveCommitted)
    }

    @Test("pending preview uses faded real source and source selection survives appended Unicode")
    func usesNativeSourceAndModeControls() throws {
        _ = NSApplication.shared
        var rendered = 0
        let view = MarkdownRichContentView { _, width, _ in
            rendered += 1
            return .init(image: NSImage(size: NSSize(width: width, height: 60)), size: NSSize(width: width, height: 60))
        }
        defer { view.invalidate() }
        view.frame = NSRect(x: 0, y: 0, width: 420, height: 400)
        let appearance = try #require(NSAppearance(named: .aqua))
        let source = "  <!doctype html><html><head>\n" + String(repeating: "<!-- 中文 👩🏽‍💻 -->\n", count: 30)
        var copied: [String] = []
        view.configure(content: .init(id: "doc", kind: .html, source: source), width: 420, appearance: appearance, isStreaming: true, onHeightChanged: {}, onCopy: { copied.append($0) })
        view.layoutSubtreeIfNeeded()
        let text = try #require(descendants(view).compactMap { $0 as? NSTextView }.first)
        let scroll = try #require(descendants(view).compactMap { $0 as? NSScrollView }.first)
        let group = try #require(descendants(view).compactMap { $0 as? MarkdownRichModeGroupView }.first)
        #expect(view.isLoadingPreview && !view.isShowingSource)
        #expect(view.measuredHeight(width: 420) == 400)
        #expect(scroll.alphaValue == 0.45 && !text.isSelectable)
        #expect(scroll.contentView.bounds.minY > 0)
        #expect(group.previewButton.isSelected && !group.sourceButton.isSelected)
        #expect(rendered == 0)
        group.sourceButton.performClick(nil)
        #expect(view.isShowingSource && !view.isLoadingPreview)
        #expect(text.isSelectable && scroll.alphaValue == 1)
        let selection = (text.string as NSString).range(of: "中文 👩🏽‍💻")
        text.setSelectedRange(selection)
        let appended = source + "</head><body>新增正文</body></html>  "
        view.configure(content: .init(id: "doc", kind: .html, source: appended), width: 420, appearance: appearance, isStreaming: false, onHeightChanged: {}, onCopy: { copied.append($0) })
        #expect(view.isShowingSource)
        #expect(text.selectedRange() == selection)
        let copy = try #require(descendants(view).compactMap { $0 as? NSButton }.first { $0.accessibilityIdentifier() == "markdown.rich.copy.doc" })
        copy.performClick(nil)
        #expect(copied == [appended.trimmingCharacters(in: .whitespacesAndNewlines)])
    }

    @Test("live updates keep one throttle timer, flush the latest source and cancel on reuse", .timeLimit(.minutes(1)))
    func throttlesAndCancelsNativeRenders() async throws {
        _ = NSApplication.shared
        var committed: [String] = []
        let events = AsyncStream<String>.makeStream()
        var commits = events.stream.makeAsyncIterator()
        defer { events.continuation.finish() }
        let view = MarkdownRichContentView { content, width, _ in
            committed.append(content.source)
            events.continuation.yield(content.source)
            return .init(image: NSImage(size: NSSize(width: width, height: 60)), size: NSSize(width: width, height: 60))
        }
        defer { view.invalidate() }
        let appearance = try #require(NSAppearance(named: .aqua))
        let prefix = "<!doctype html><html><head></head><body>"
        func configure(_ suffix: String, streaming: Bool = true, id: String = "live") {
            view.configure(content: .init(id: id, kind: .html, source: prefix + suffix), width: 420, appearance: appearance, isStreaming: streaming, onHeightChanged: {})
        }
        configure("A")
        let first = await commits.next()
        #expect(first == prefix + "A")
        #expect(committed == [prefix + "A"])
        configure("AB")
        configure("ABC")
        #expect(committed == [prefix + "A"])
        let second = await commits.next()
        #expect(second == prefix + "ABC")
        #expect(committed == [prefix + "A", prefix + "ABC"])
        #expect(view.measuredHeight(width: 420) == 400)
        configure("完成</body></html>", streaming: false)
        let completed = await commits.next()
        #expect(completed == prefix + "完成</body></html>")
        #expect(committed.last == prefix + "完成</body></html>")
        configure("下一轮")
        await Task.yield()
        configure("不应提交")
        view.configure(content: .init(id: "new", kind: .html, source: "<div>新内容</div>"), width: 420, appearance: appearance, isStreaming: true, onHeightChanged: {})
        let count = committed.count
        try await Task.sleep(for: .milliseconds(270))
        #expect(committed.count == count)
        #expect(view.isShowingSource)
    }

    @Test("a shared selected pill moves between labels while radio controls retain keyboard semantics")
    func movesOneNativePill() throws {
        _ = NSApplication.shared
        let group = MarkdownRichModeGroupView()
        group.previewButton.title = "Preview"
        group.sourceButton.title = "Source"
        group.frame = NSRect(origin: .zero, size: group.measuredSize)
        let window = NSWindow(contentRect: group.frame, styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = group
        defer { window.close() }
        group.select(source: false, animated: false)
        group.layoutSubtreeIfNeeded()
        let first = group.selectedFrame
        #expect(first == group.previewButton.frame)
        #expect(group.layer?.sublayers?.contains { $0.animation(forKey: "markdown.rich.segment") != nil } == false)
        group.select(source: true, animated: true)
        #expect(group.selectedFrame == group.sourceButton.frame)
        #expect(group.selectedFrame.minX > first.minX)
        #expect(group.sourceButton.accessibilityRole() == .radioButton)
        #expect(group.sourceButton.isSelected && !group.previewButton.isSelected)
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            #expect(group.layer?.sublayers?.contains { $0.animation(forKey: "markdown.rich.segment")?.duration == 0.24 } == true)
        }
    }

    private func descendants(_ view: NSView) -> [NSView] { view.subviews.flatMap { [$0] + descendants($0) } }
}
