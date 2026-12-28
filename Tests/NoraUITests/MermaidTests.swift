import AppKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("Mermaid")
struct MermaidTests {
    private static let source = "flowchart LR\n    A[One] --> B[Two]"

    /// The height a view settles at once its drawing is done.
    private func settled(_ view: some View, until isDone: (CGFloat) -> Bool) async throws -> CGFloat {
        let host = NSHostingView(rootView: view.frame(width: 480).fixedSize(horizontal: false, vertical: true))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 600), styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        for _ in 0 ..< 300 where !isDone(host.fittingSize.height) {
            try await Task.sleep(for: .milliseconds(10))
            host.layoutSubtreeIfNeeded()
        }
        return host.fittingSize.height
    }

    @Test("a diagram is drawn without a background, no wider than its place")
    func drawing() async throws {
        let appearance = try #require(NSAppearance(named: .aqua))
        let diagram = try await SyntaxMermaid.renderer.renderDiagram(Self.source, width: 120, appearance: appearance)
        #expect(diagram.size.width <= 120)
        let image = try #require(diagram.image.cgImage(forProposedRect: nil, context: nil, hints: nil))
        #expect(NSBitmapImageRep(cgImage: image).colorAt(x: 0, y: 0)?.alphaComponent == 0)
    }

    @Test("the place takes the diagram's height, and padding unless borderless")
    func size() async throws {
        let appearance = try #require(NSAppearance(named: .aqua))
        let diagram = try await SyntaxMermaid.renderer.renderDiagram(Self.source, width: 480, appearance: appearance)
        let bare = try await settled(SyntaxMermaid(Self.source)) { abs($0 - diagram.size.height) < 1 }
        #expect(abs(bare - diagram.size.height) < 1)
        let filled = try await settled(Mermaid(Self.source)) { $0 > bare + 31 }
        #expect(filled > bare)
    }

    @Test("a source that is no diagram shows as written, but not while it is still being written")
    func failure() async throws {
        let lines = "nonsense\none\ntwo\nthree\nfour\nfive\nsix"
        let failed = try await settled(SyntaxMermaid(lines)) { $0 > 100 }
        #expect(failed > 100)
        let streaming = try await settled(SyntaxMermaid(lines, animated: true)) { _ in false }
        #expect(streaming < 100)
    }
}
