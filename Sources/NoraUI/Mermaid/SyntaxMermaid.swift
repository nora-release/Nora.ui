import MarkdownKit
import SwiftUI
import ThemeKit

// After LobeHub UI's SyntaxMermaid (MIT, see LICENSE): the diagram alone. It is
// drawn by MarkdownKit, as the diagrams of a conversation are, in the current theme's colours.

/// A Mermaid diagram in the middle of its place, no taller than 480 points. A click opens it in a
/// window to zoom and pan. A source that is not a diagram shows as it is written.
public struct SyntaxMermaid: View {
    /// Shared so a diagram drawn once is drawn again at no cost, and to keep the windows it opens.
    static let renderer = MarkdownRichContentRenderer(transparentDiagrams: true)

    let source: String
    let animated: Bool
    let variant: HighlighterVariant

    @State private var diagram: MarkdownRenderedRichContent?
    @State private var failed = false
    @State private var width: CGFloat = 0
    @Environment(\.colorScheme) private var colorScheme

    /// - Parameters:
    ///   - source: The diagram's Mermaid source.
    ///   - animated: The source is still being written: what is not a diagram yet leaves the last
    ///     one drawn on screen, and is no error.
    ///   - variant: A padded variant puts 16 points around the diagram.
    public init(_ source: String, animated: Bool = false, variant: HighlighterVariant = .borderless) {
        self.source = source.trimmingCharacters(in: .whitespacesAndNewlines)
        self.animated = animated
        self.variant = variant
    }

    public var body: some View {
        content
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width.rounded(.down) } action: { width = $0 }
            .padding(variant.padded ? 16 : 0)
            .task(id: Drawing(source: source, width: width, scheme: colorScheme, theme: Theme.current.id, animated: animated)) { await draw() }
    }

    @ViewBuilder private var content: some View {
        if failed {
            fallback
        } else if let diagram {
            SwiftUI.Button { Self.renderer.openDiagram(source, appearance: appearance) } label: {
                SwiftUI.Image(nsImage: diagram.image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(diagram.size, contentMode: .fit)
                    .frame(maxWidth: diagram.size.width, maxHeight: diagram.size.height)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { $0 ? NSCursor.pointingHand.push() : NSCursor.pop() }
            .accessibilityLabel("Diagram")
            .accessibilityHint("Opens it to zoom")
            .transition(.opacity)
        } else {
            SwiftUI.Text(animated ? "Rendering…" : "Loading…")
                .font(.app(size: 14))
                .foregroundStyle(.textTertiary)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var fallback: some View {
        VStack(alignment: .leading, spacing: 8) {
            SwiftUI.Text("This diagram could not be drawn.")
                .font(.app(size: 12))
                .foregroundStyle(.textSecondary)
            SwiftUI.Text(verbatim: source)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.textTertiary)
                .textSelection(.enabled)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var appearance: NSAppearance {
        NSAppearance(named: colorScheme == .dark ? .darkAqua : .aqua) ?? NSApp.effectiveAppearance
    }

    private func draw() async {
        guard width > 0 else { return }
        do {
            let drawn = try await Self.renderer.renderDiagram(source, width: width, appearance: appearance)
            guard !Task.isCancelled else { return }
            // Only the first fades in: one that grows would show through the next.
            withAnimation(animated && diagram == nil ? .easeInOut(duration: 0.5) : nil) {
                diagram = drawn
                failed = false
            }
        } catch {
            guard !Task.isCancelled, !(error is CancellationError), !animated else { return }
            diagram = nil
            failed = true
        }
    }

    /// Everything a drawing depends on.
    private struct Drawing: Hashable {
        let source: String
        let width: CGFloat
        let scheme: ColorScheme
        let theme: String
        let animated: Bool
    }
}
