import AppKit
import Testing
@testable import CodeKit

@Suite("Code diffs")
struct CodeDiffTests {
    @Test("Git patches preserve paths, line numbers, empty lines, and trailing-newline annotations")
    func parsesGitPatch() throws {
        let patch = """
        diff --git "a/文件 name.swift" "b/文件 name.swift"
        index 123..456 100644
        --- "a/文件 name.swift"
        +++ "b/文件 name.swift"
        @@ -5,3 +5,4 @@ func greet()
         before
        -let value = "old"
        +let value = "new"
        +
         after
        \\ No newline at end of file
        @@ -20 +21 @@
        -old tail
        +new tail
        """
        let file = try #require(CodeDiffDocument.parse(patch).files.first)
        #expect(file.title == "文件 name.swift")
        #expect(file.additions == 3)
        #expect(file.deletions == 2)
        #expect(file.hunks.count == 2)
        #expect(file.hunks[0].lines.map(\.content) == ["before", "let value = \"old\"", "let value = \"new\"", "", "after", "\\ No newline at end of file"])
        #expect(file.hunks[0].lines.map(\.oldNumber) == [5, 6, nil, nil, 7, nil])
        #expect(file.hunks[0].lines.map(\.newNumber) == [5, nil, 6, 7, 8, nil])
        #expect(file.hunks[1].lines[0].oldNumber == 20)
        #expect(file.hunks[1].lines[1].newNumber == 21)
    }

    @Test("Added, deleted, renamed, binary, and mode-only files remain visible")
    func parsesFileChanges() throws {
        let patch = """
        diff --git a/new.txt b/new.txt
        new file mode 100644
        --- /dev/null
        +++ b/new.txt
        @@ -0,0 +1,2 @@
        +first
        +second
        diff --git a/gone.txt b/gone.txt
        deleted file mode 100644
        --- a/gone.txt
        +++ /dev/null
        @@ -1 +0,0 @@
        -deleted
        diff --git a/old.txt b/renamed.txt
        similarity index 100%
        rename from old.txt
        rename to renamed.txt
        diff --git a/image.png b/image.png
        Binary files a/image.png and b/image.png differ
        diff --git a/script.sh b/script.sh
        old mode 100644
        new mode 100755
        """
        let document = CodeDiffDocument.parse(patch)
        #expect(document.files.map(\.title) == ["new.txt", "gone.txt", "old.txt → renamed.txt", "image.png", "script.sh"])
        #expect(document.files[0].hunks[0].lines.map(\.newNumber) == [1, 2])
        #expect(document.files[1].hunks[0].lines[0].oldNumber == 1)
        #expect(document.files[3].metadata == ["Binary files differ"])
        #expect(document.files[4].metadata == ["old mode 100644", "new mode 100755"])
    }

    @Test("Quoted Git paths decode escaped UTF-8 and ordinary unified patches parse without Git headers")
    func parsesPathsAndPlainPatch() {
        let quoted = #"diff --git "a/\346\226\207\344\273\266.swift" "b/\346\226\207\344\273\266.swift""#
        #expect(CodeDiffDocument.parse(quoted).files.first?.title == "文件.swift")
        let plain = "--- old.txt\r\n+++ old.txt\r\n@@ -1 +1 @@\r\n-old\r\n+new\r\n--- second.txt\r\n+++ second.txt\r\n@@ -1 +1 @@\r\n-a\r\n+b\r\n"
        #expect(CodeDiffDocument.parse(plain).files.map(\.title) == ["old.txt", "second.txt"])
        let modeOnly = "diff --git a/file name.txt b/file name.txt\nold mode 100644\nnew mode 100755\n"
        #expect(CodeDiffDocument.parse(modeOnly).files.first?.title == "file name.txt")
        let embeddedPrefix = "diff --git a/folder b/file name.txt b/folder b/file name.txt\nold mode 100644\nnew mode 100755\n"
        #expect(CodeDiffDocument.parse(embeddedPrefix).files.first?.title == "folder b/file name.txt")
    }

    @Test("Unrepresentable hunk line numbers and ranges return no fabricated or partial preview")
    func rejectsUnrepresentableHunkNumbers() {
        let oversized = String(repeating: "9", count: 100)
        let validPrefix = "--- a/first.swift\n+++ b/first.swift\n@@ -1 +1 @@\n-old\n+new\n"
        for header in [
            "@@ -\(Int.max) +1 @@", "@@ -1 +\(Int.max) @@",
            "@@ -\(Int.max - 1),2 +1 @@", "@@ -1 +\(Int.max - 1),2 @@",
            "@@ -\(oversized) +1 @@", "@@ -1 +\(oversized) @@",
            "@@ -1,\(oversized) +1 @@", "@@ -1 +1,\(oversized) @@",
        ] {
            let invalid = "--- a/second.swift\n+++ b/second.swift\n\(header)\n-旧内容\n+新内容\n"
            #expect(CodeDiffDocument.parse(invalid).files.isEmpty)
            #expect(CodeDiffDocument.parse(validPrefix + invalid).files.isEmpty)
        }
    }

    @Test("Malformed zero-count hunks cannot overflow when consuming unexpected lines")
    func rejectsUnexpectedExtremeLineNumbers() {
        for patch in [
            "@@ -\(Int.max),0 +1 @@\n-old\n+new\n",
            "@@ -1 +\(Int.max),0 @@\n+new\n-old\n",
            "@@ -\(Int.max),0 +1 @@\n context\n",
            "@@ -1 +\(Int.max),0 @@\n context\n",
        ] {
            #expect(CodeDiffDocument.parse(patch).files.isEmpty)
        }
    }

    @Test("The largest supported line ranges preserve Unicode content and exact line numbers")
    func preservesBoundaryLineNumbers() throws {
        let maximumLine = Int.max - 1
        let patch = "@@ -\(maximumLine) +\(maximumLine) @@\n-👩🏽‍💻 旧内容\n+👩🏽‍💻 新内容\n"
        let file = try #require(CodeDiffDocument.parse(patch).files.first)
        let lines = try #require(file.hunks.first).lines
        #expect(lines.map(\.content) == ["👩🏽‍💻 旧内容", "👩🏽‍💻 新内容"])
        #expect(lines.map(\.oldNumber) == [maximumLine, nil])
        #expect(lines.map(\.newNumber) == [nil, maximumLine])
    }

    @Test("Split lines align replacements while stacked lines preserve their patch order")
    func alignsChanges() throws {
        let document = CodeDiffDocument.parse("--- a/file.swift\n+++ b/file.swift\n@@ -1,3 +1,4 @@\n context\n-old one\n-old two\n+new one\n+new two\n+new three\n")
        let split = CodeDiffRow.rows(document: document, split: true, collapsedFiles: [], showsFileHeaders: true)
        #expect(split.map(\.kind) == [.file, .hunk, .line, .line, .line, .line])
        #expect(split[3].left?.content == "old one")
        #expect(split[3].right?.content == "new one")
        #expect(split[5].left == nil)
        #expect(split[5].right?.newNumber == 4)
        let stacked = CodeDiffRow.rows(document: document, split: false, collapsedFiles: [], showsFileHeaders: false)
        #expect(stacked.compactMap { $0.left?.content } == ["context", "old one", "old two", "new one", "new two", "new three"])
        let collapsed = CodeDiffRow.rows(document: document, split: true, collapsedFiles: [0], showsFileHeaders: true)
        #expect(collapsed.count == 1)
        #expect(collapsed.first?.kind == .file)
    }

    @Test("Unicode replacement highlights cover complete characters at UTF-16 offsets")
    func unicodeChangedRanges() throws {
        let document = CodeDiffDocument.parse("--- a/x\n+++ b/x\n@@ -1 +1 @@\n-👩🏽‍💻 old 中文\n+👩🏽‍💻 new 中文\n")
        let row = try #require(CodeDiffRow.rows(document: document, split: true, collapsedFiles: [], showsFileHeaders: false).last)
        let left = try #require(row.left), right = try #require(row.right)
        #expect((left.content as NSString).substring(with: try #require(row.leftChange)) == "old")
        #expect((right.content as NSString).substring(with: try #require(row.rightChange)) == "new")
    }

    @MainActor @Test("Diff layout switching and file folding preserve virtual native rows")
    func nativeDiffControls() async throws {
        _ = NSApplication.shared
        let controller = CodeDiffViewController()
        defer { controller.invalidate() }
        let patch = "diff --git a/file.swift b/file.swift\n--- a/file.swift\n+++ b/file.swift\n@@ -1 +1,2 @@\n-old\n+new\n+another\n"
        controller.configure(patch: patch, layout: .split, showsFileHeaders: true)
        for _ in 0 ..< 300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(!controller.isParsing)
        controller.view.frame = NSRect(x: 0, y: 0, width: 479, height: 320)
        controller.view.needsLayout = true
        controller.view.layoutSubtreeIfNeeded()
        let scrolls = controller.view.subviews.compactMap { $0 as? NSScrollView }
        let table = try #require(scrolls.first?.documentView as? NSTableView)
        let afterScroll = try #require(scrolls.last)
        let afterTable = try #require(afterScroll.documentView as? NSTableView)
        #expect(table.numberOfRows == 4)
        #expect(afterTable.numberOfRows == 4)
        #expect(!afterScroll.isHidden)
        #expect(table.tableColumns[1].isHidden)
        let header = try #require(table.view(atColumn: 0, row: 0, makeIfNecessary: true))
        let button = try #require(header.subviews.first as? NSButton)
        button.performClick(nil)
        for _ in 0 ..< 300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(table.numberOfRows == 1)
        #expect(afterTable.numberOfRows == 1)
        button.performClick(nil)
        for _ in 0 ..< 300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(table.numberOfRows == 4)
        controller.configure(patch: patch, layout: .unified, showsFileHeaders: false)
        for _ in 0 ..< 300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(table.numberOfRows == 4)
        #expect(table.tableColumns[1].isHidden)
        #expect(afterScroll.isHidden)
        #expect(table.rowHeight == 22)
    }

    @MainActor @Test("Split diffs keep both panes visible with independent horizontal and synchronized vertical scrolling")
    func splitDiffViewports() async throws {
        _ = NSApplication.shared
        let controller = CodeDiffViewController()
        defer { controller.invalidate() }
        let oldLines = (0..<80).map { "let before\($0) = \"" + String(repeating: "old", count: 90) + "\"" }
        let newLines = (0..<80).map { "let after\($0) = \"" + String(repeating: "new", count: 90) + "\"" }
        let patch = "@@ -1,80 +1,80 @@\n" + oldLines.map { "-" + $0 + "\n" }.joined() + newLines.map { "+" + $0 + "\n" }.joined()
        controller.configure(patch: patch, layout: .split, showsFileHeaders: false, fileName: "Sources/Change.swift")
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(!controller.isParsing)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 360), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        controller.view.frame = NSRect(x: 0, y: 0, width: 700, height: 360)
        window.contentViewController = controller
        defer { window.orderOut(nil); window.close() }
        window.orderFront(nil)
        controller.view.needsLayout = true
        controller.view.layoutSubtreeIfNeeded()
        let scrolls = controller.view.subviews.compactMap { $0 as? NSScrollView }
        #expect(scrolls.count == 2)
        let before = try #require(scrolls.first)
        let after = try #require(scrolls.last)
        let beforeTable = try #require(before.documentView as? NSTableView)
        let afterTable = try #require(after.documentView as? NSTableView)
        #expect(beforeTable.accessibilityIdentifier() == "code.diff.table")
        #expect(afterTable.accessibilityIdentifier() == "code.diff.after.table")
        #expect(!before.isHidden && !after.isHidden)
        #expect(before.frame.width > 300 && after.frame.width > 300)
        #expect(before.frame.maxX + 1 == after.frame.minX)
        #expect(after.frame.maxX <= controller.view.bounds.maxX)
        #expect(before.contentView.frame.height == after.contentView.frame.height)
        #expect(beforeTable.numberOfRows == afterTable.numberOfRows)
        #expect(beforeTable.frame.width > before.contentSize.width + 1000)
        #expect(afterTable.frame.width > after.contentSize.width + 1000)
        let beforeCell = try #require(beforeTable.view(atColumn: 0, row: 1, makeIfNecessary: true))
        let afterCell = try #require(afterTable.view(atColumn: 0, row: 1, makeIfNecessary: true))
        #expect(beforeCell.subviews.compactMap { $0 as? NSTextField }.contains { $0.stringValue == oldLines[0] })
        #expect(afterCell.subviews.compactMap { $0 as? NSTextField }.contains { $0.stringValue == newLines[0] })

        before.contentView.scroll(to: NSPoint(x: 280, y: 440))
        before.reflectScrolledClipView(before.contentView)
        #expect(before.contentView.bounds.origin.x == 280)
        #expect(after.contentView.bounds.origin.x == 0)
        #expect(before.contentView.bounds.origin.y == after.contentView.bounds.origin.y)
        after.contentView.scroll(to: NSPoint(x: 420, y: 660))
        after.reflectScrolledClipView(after.contentView)
        #expect(after.contentView.bounds.origin.x == 420)
        #expect(before.contentView.bounds.origin.x == 280)
        #expect(before.contentView.bounds.origin.y == after.contentView.bounds.origin.y)

        window.setContentSize(NSSize(width: 980, height: 460))
        controller.view.needsLayout = true
        controller.view.layoutSubtreeIfNeeded()
        #expect(before.frame.width > 450 && after.frame.width > 450)
        #expect(before.frame.maxX + 1 == after.frame.minX)
        #expect(after.frame.maxX <= controller.view.bounds.maxX)
        #expect(before.contentView.frame.height == after.contentView.frame.height)
        #expect(before.contentView.bounds.origin.y == after.contentView.bounds.origin.y)
        #expect(before.contentView.bounds.origin.x == 280)
        #expect(after.contentView.bounds.origin.x == 420)

        let previousClipboard = NSPasteboard.general.pasteboardItems?.map { item in
            Dictionary(uniqueKeysWithValues: item.types.compactMap { type in item.data(forType: type).map { (type, $0) } })
        } ?? []
        defer {
            NSPasteboard.general.clearContents()
            let items = previousClipboard.map { values in
                let item = NSPasteboardItem()
                for (type, data) in values { item.setData(data, forType: type) }
                return item
            }
            NSPasteboard.general.writeObjects(items)
        }
        afterTable.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
        #expect(beforeTable.selectedRowIndexes == afterTable.selectedRowIndexes)
        _ = afterTable.perform(NSSelectorFromString("copy:"), with: nil)
        #expect(NSPasteboard.general.string(forType: .string) == oldLines[0] + "\t" + newLines[0])

        controller.configure(patch: patch, layout: .unified, showsFileHeaders: false, fileName: "Sources/Change.swift")
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(after.isHidden)
        #expect(before.frame.width > 950)
        #expect(beforeTable.numberOfRows == 161)
        #expect(beforeTable.tableColumns[1].isHidden)
        before.contentView.scroll(to: NSPoint(x: 300, y: 440))
        before.reflectScrolledClipView(before.contentView)
        #expect(before.contentView.bounds.origin.x == 300)
        #expect(before.contentView.bounds.origin.y == 440)
    }

    @MainActor @Test("Diff content height follows projected rows, headers, folding, and clearing")
    func diffContentHeight() async throws {
        _ = NSApplication.shared
        let controller = CodeDiffViewController()
        defer { controller.invalidate() }
        var heights: [CGFloat] = []
        controller.onContentHeightChange = { heights.append($0) }
        #expect(heights == [0])
        let patch = "diff --git a/file.swift b/file.swift\n--- a/file.swift\n+++ b/file.swift\n@@ -1 +1,2 @@\n-old\n+new\n+another\n"
        controller.configure(patch: patch, layout: .split, showsFileHeaders: true)
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(!controller.isParsing)
        #expect(controller.contentHeight == CGFloat(102))
        #expect(heights == [0, 102])
        let table = try #require((controller.view.subviews.first as? NSScrollView)?.documentView as? NSTableView)
        let header = try #require(table.view(atColumn: 0, row: 0, makeIfNecessary: true))
        let button = try #require(header.subviews.first as? NSButton)
        button.performClick(nil)
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(controller.contentHeight == 36)
        #expect(heights.last == 36)
        button.performClick(nil)
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        controller.configure(patch: patch, layout: .unified, showsFileHeaders: false)
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(controller.contentHeight == CGFloat(88))
        #expect(heights.last == 88)
        controller.configure(patch: "@@ -1 +1 @@\n-before\n+after\n", layout: .unified, showsFileHeaders: false)
        #expect(controller.contentHeight == 0)
        #expect(heights.last == 0)
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(controller.contentHeight == 66)
        #expect(heights.last == 66)
        controller.invalidate()
        #expect(controller.contentHeight == 0)
        #expect(heights.last == 0)
        #expect(table.numberOfRows == 0)
    }

    @MainActor @Test("Diff background stays consistent across native panes, rows, and unused space")
    func diffBackground() async throws {
        _ = NSApplication.shared
        let controller = CodeDiffViewController()
        defer { controller.invalidate() }
        let initial = NSColor(srgbRed: 0.09, green: 0.12, blue: 0.17, alpha: 1)
        controller.backgroundColor = initial
        controller.configure(patch: "@@ -1,2 +1,2 @@\n context\n-before\n+after\n", layout: .split, showsFileHeaders: false)
        for _ in 0..<300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(!controller.isParsing)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 360), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        controller.view.frame = NSRect(x: 0, y: 0, width: 700, height: 360)
        window.contentViewController = controller
        defer { window.orderOut(nil); window.close() }
        window.orderFront(nil)
        controller.view.needsLayout = true
        controller.view.layoutSubtreeIfNeeded()
        let tables = controller.view.subviews.compactMap { ($0 as? NSScrollView)?.documentView as? NSTableView }
        #expect(tables.count == 2)
        for table in tables {
            #expect(table.backgroundColor == initial)
            #expect(try #require(table.rowView(atRow: 1, makeIfNecessary: true)).backgroundColor == initial)
        }
        let replacement = NSColor(srgbRed: 0.15, green: 0.10, blue: 0.20, alpha: 1)
        controller.backgroundColor = replacement
        for table in tables {
            #expect(table.backgroundColor == replacement)
            #expect(try #require(table.rowView(atRow: 1, makeIfNecessary: true)).backgroundColor == replacement)
        }
        let bitmap = try #require(controller.view.bitmapImageRepForCachingDisplay(in: controller.view.bounds))
        controller.view.cacheDisplay(in: controller.view.bounds, to: bitmap)
        let expected = try #require(bitmap.colorAt(x: bitmap.pixelsWide - 1, y: bitmap.pixelsHigh / 2)?.usingColorSpace(.sRGB))
        for fraction in [CGFloat(0.25), 0.75] {
            let blank = try #require(bitmap.colorAt(x: Int(CGFloat(bitmap.pixelsWide) * fraction), y: bitmap.pixelsHigh / 2)?.usingColorSpace(.sRGB))
            #expect(abs(blank.redComponent - expected.redComponent) < 0.02)
            #expect(abs(blank.greenComponent - expected.greenComponent) < 0.02)
            #expect(abs(blank.blueComponent - expected.blueComponent) < 0.02)
        }
    }

    @MainActor @Test("Switching diff layout during parsing keeps the pending patch hidden until it is ready")
    func pendingDiffLayout() async throws {
        _ = NSApplication.shared
        let controller = CodeDiffViewController()
        defer { controller.invalidate() }
        let old = "--- a/old.txt\n+++ b/old.txt\n@@ -1 +1 @@\n-old\n+first\n"
        controller.configure(patch: old)
        for _ in 0 ..< 300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        let patch = "--- a/new.txt\n+++ b/new.txt\n@@ -1 +1 @@\n-before\n+latest\n"
        controller.configure(patch: patch)
        #expect(controller.isParsing)
        let scroll = try #require(controller.view.subviews.first as? NSScrollView)
        #expect(scroll.isHidden)
        controller.configure(patch: patch, layout: .unified, showsFileHeaders: false)
        #expect(scroll.isHidden)
        for _ in 0 ..< 300 where controller.isParsing { try await Task.sleep(for: .milliseconds(5)) }
        let table = try #require(scroll.documentView as? NSTableView)
        #expect(!scroll.isHidden)
        #expect(table.numberOfRows == 3)
        #expect(table.tableColumns[1].isHidden)
        let cell = try #require(table.view(atColumn: 0, row: 2, makeIfNecessary: true))
        #expect(cell.subviews.compactMap { $0 as? NSTextField }.contains { $0.stringValue == "latest" })
    }

    @Test("A wide character takes two columns of the longest line")
    func measuresWideLines() {
        let patch = "--- a/x\n+++ b/x\n@@ -1 +1 @@\n-a\n+" + String(repeating: "字", count: 200)
        #expect(CodeDiffDocument.parse(patch).maximumColumns == 400)
    }

    @Test("Two versions of a file differ as Git tells it, with the lines left out kept to open")
    func comparesContents() throws {
        let old = (1 ... 30).map { "line \($0)" }
        var new = old
        new[9] = "changed"
        new.insert("added", at: 25)
        let document = CodeDiffDocument(old: old.joined(separator: "\n"), new: new.joined(separator: "\n"), fileName: "a.txt", context: 3)
        let file = try #require(document.files.first)
        #expect(document.additions == 2 && document.deletions == 1)
        #expect(file.hunks.map(\.header) == ["@@ -7,7 +7,7 @@", "@@ -23,6 +23,7 @@"])
        #expect(file.hunks.map(\.unmodifiedBefore) == [6, 9])
        #expect(file.hunks[1].linesBefore.map(\.oldNumber) == Array(14 ... 22))
        #expect(file.linesAfter.map(\.content) == ["line 29", "line 30"])
        let closed = CodeDiffRow.rows(document: document, split: true, collapsedFiles: [], showsFileHeaders: false, hunkHeaders: .unmodified(open: []))
        #expect(closed.filter { $0.kind == .unmodified }.map(\.title) == ["6 unmodified lines", "9 unmodified lines", "2 unmodified lines"])
        let gaps = Set(closed.compactMap(\.gap))
        let open = CodeDiffRow.rows(document: document, split: true, collapsedFiles: [], showsFileHeaders: false, hunkHeaders: .unmodified(open: gaps))
        #expect(open.map(\.right?.content) == new)
    }

    @Test("Every line of both versions is in the diff, whatever changed", arguments: [
        ("", ""), ("a", "a"), ("", "a\nb"), ("a\nb", ""), ("a\nb\nc", "c\nb\na"), ("a\n\nb\n", "a\nb\n\n"),
        ("x\ny\nx\ny", "y\nx\nz\ny\nx"), ("a\r\nb", "a\nb\nc"),
    ])
    func keepsEveryLine(_ old: String, _ new: String) {
        let document = CodeDiffDocument(old: old, new: new, context: 100)
        let lines = document.files.flatMap(\.hunks).flatMap(\.lines).filter { $0.kind != .annotation }
        func contents(_ source: String) -> [String] {
            var parts = source.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
            if parts.last == "" { parts.removeLast() }
            return parts
        }
        guard contents(old) != contents(new) else { #expect(document.files.isEmpty); return }
        #expect(lines.filter { $0.kind != .addition }.map(\.content) == contents(old))
        #expect(lines.filter { $0.kind != .deletion }.map(\.content) == contents(new))
        #expect(lines.compactMap(\.oldNumber) == Array(1 ..< contents(old).count + 1))
        #expect(lines.compactMap(\.newNumber) == Array(1 ..< contents(new).count + 1))
    }

    @Test("A last line that gains a line break is a change that says so")
    func comparesLastBreak() throws {
        let lines = try #require(CodeDiffDocument(old: "a\nb", new: "a\nb\n").files.first?.hunks.first).lines
        #expect(lines.map(\.kind) == [.context, .deletion, .annotation, .addition])
        #expect(CodeDiffDocument(old: "a", new: "a\nb").files.first?.hunks.first?.lines.map(\.kind) == [.context, .addition])
    }

    @Test("Large files with nothing in common are compared at once", arguments: [2000, 8000])
    func comparesLargeFiles(_ count: Int) {
        let old = (0 ..< count).map { "old \($0)" }.joined(separator: "\n")
        let new = (0 ..< count).map { "new \($0)" }.joined(separator: "\n")
        let document = CodeDiffDocument(old: old, new: new)
        #expect(document.additions == count && document.deletions == count)
    }

    @Test("One line left out is shown, a line that counted it being no shorter")
    func showsOneLine() {
        let old = (1 ... 5).map(String.init).joined(separator: "\n")
        let rows = CodeDiffRow.rows(document: .init(old: old, new: old + "\n7"), split: false, collapsedFiles: [], showsFileHeaders: false, hunkHeaders: .unmodified(open: []))
        #expect(rows.count == 6)
        #expect(CodeDiffRow.rows(document: .init(old: "0\n" + old, new: "0\n" + old + "\n7"), split: false, collapsedFiles: [], showsFileHeaders: false, hunkHeaders: .unmodified(open: [])).first?.title == "2 unmodified lines")
    }

    @Test("A patch counts the lines between its hunks and has none to open")
    func countsPatchGaps() {
        let document = CodeDiffDocument.parse("--- a/x\n+++ b/x\n@@ -3 +3 @@\n-a\n+b\n@@ -10,0 +11 @@\n+c\n")
        let rows = CodeDiffRow.rows(document: document, split: false, collapsedFiles: [], showsFileHeaders: false, hunkHeaders: .unmodified(open: []))
        #expect(rows.map(\.title) == ["2 unmodified lines", "", "", "7 unmodified lines", ""])
        #expect(rows.allSatisfy { $0.gap == nil })
    }

    @MainActor @Test("An embedded diff is as tall as its rows at once, and opens what it leaves out")
    func embeds() throws {
        _ = NSApplication.shared
        let controller = CodeDiffViewController(presentation: .embedded)
        var heights: [CGFloat] = []
        controller.onContentHeightChange = { heights.append($0) }
        let old = (1 ... 20).map { "line \($0)" }.joined(separator: "\n")
        controller.configure(document: CodeDiffDocument(old: old, new: old + "\nmore"), layout: .unified)
        #expect(controller.contentHeight == CGFloat(132))
        #expect(heights == [0, 132])
        controller.view.frame = NSRect(x: 0, y: 0, width: 400, height: controller.contentHeight)
        controller.view.layoutSubtreeIfNeeded()
        let scroll = try #require(controller.view.subviews.first as? NSScrollView)
        #expect(!scroll.hasVerticalScroller)
        #expect(controller.view.subviews.last?.isHidden == true)
        let table = try #require(scroll.documentView as? NSTableView)
        let cell = try #require(table.view(atColumn: 0, row: 0, makeIfNecessary: true))
        #expect(cell.subviews.compactMap { $0 as? NSTextField }.contains { $0.stringValue == "16 unmodified lines" })
        let line = try #require(table.view(atColumn: 0, row: 1, makeIfNecessary: true))
        #expect(!line.accessibilityPerformPress())
        #expect(controller.contentHeight == CGFloat(132))
        #expect(cell.accessibilityPerformPress())
        #expect(controller.contentHeight == CGFloat(22 * 21))
        controller.configure(document: CodeDiffDocument(old: old, new: old + "\nmore"), layout: .split)
        #expect(controller.contentHeight == CGFloat(22 * 21))
        #expect(heights == [0, 132, 462])
    }
}
