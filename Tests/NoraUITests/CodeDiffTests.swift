import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct CodeDiffTests {
    private func size(_ view: some View, width: CGFloat = 600) -> CGSize {
        let host = NSHostingView(rootView: view.frame(width: width).fixedSize())
        host.layoutSubtreeIfNeeded()
        return host.fittingSize
    }

    private let old = "a\nb\nc"
    private let new = "a\nB\nc\nd"

    @Test func itIsAsTallAsItsRowsUnderItsHeader() {
        let bare = size(CodeDiff(oldContent: old, newContent: new, showHeader: false))
        #expect(bare == CGSize(width: 600, height: 22 * 4))
        let unified = size(CodeDiff(oldContent: old, newContent: new, viewMode: .unified, showHeader: false))
        #expect(unified.height == CGFloat(110))
        let headed = size(CodeDiff(oldContent: old, newContent: new))
        #expect(headed.height > bare.height + 24)
    }

    @Test func foldedItIsOnlyItsHeader() {
        let open = size(PatchDiff("@@ -1 +1 @@\n-a\n+b", viewMode: .unified))
        let folded = size(PatchDiff("@@ -1 +1 @@\n-a\n+b", viewMode: .unified, defaultExpand: false))
        #expect(open.height == folded.height + 44)
        #expect(folded.height > 20)
    }

    @Test func withoutAHeaderToUnfoldItWithItStaysOpen() {
        #expect(size(CodeDiff(oldContent: old, newContent: new, showHeader: false, defaultExpand: false)).height == CGFloat(88))
    }

    @Test func aDiffIsReadOnceWhileItsSourceStaysTheSame() {
        let reader = DiffReader<String>()
        var reads = 0
        for source in ["a", "a", "b", "b"] {
            _ = reader.document(of: source) { reads += 1; return .parse($0) }
        }
        #expect(reads == 2)
    }

    @Test func openingLinesLeftOutMakesItTaller() async throws {
        let lines = (1 ... 30).map { "line \($0)" }.joined(separator: "\n")
        let host = NSHostingView(rootView: CodeDiff(oldContent: lines, newContent: lines + "\nmore", viewMode: .unified, showHeader: false).frame(width: 400).fixedSize())
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 900), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()
        #expect(host.fittingSize.height == CGFloat(132))
        let table = try #require(host.firstTable)
        let cell = try #require(table.view(atColumn: 0, row: 0, makeIfNecessary: true))
        #expect(cell.accessibilityPerformPress())
        for _ in 0 ..< 100 where host.fittingSize.height == 132 { try await Task.sleep(for: .milliseconds(10)) }
        #expect(host.fittingSize.height == CGFloat(682))
    }
}

private extension NSView {
    var firstTable: NSTableView? {
        (self as? NSTableView) ?? subviews.lazy.compactMap(\.firstTable).first
    }
}
