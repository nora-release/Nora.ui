import ContentKit
import MarkdownKit
import SwiftUI
import ThemeKit

// After LobeHub UI's Markdown (MIT, see LICENSE): a document of Markdown with
// its code, tables, formulas, diagrams and footnotes. It is drawn by MarkdownKit, as the messages of
// a conversation are, rather than by react-markdown; what the web version takes as remark and rehype
// plugins or React components has no counterpart here.

/// How close a Markdown document is set.
public enum MarkdownVariant: String, CaseIterable, Sendable {
    /// A page to read: large headings, and room between blocks.
    case `default`
    /// A message in a conversation: headings near the size of the text, set close.
    case chat
}

/// A Markdown document, as wide as its place and as tall as its text.
public struct Markdown: View {
    let source: String
    let options: MarkdownDocumentView.Options
    let animated: Bool
    let mediaURL: (@MainActor (String) async throws -> URL)?
    @Environment(\.openURL) private var openURL

    /// - Parameters:
    ///   - children: The Markdown source.
    ///   - variant: The sizes the ones below start from.
    ///   - fontSize: The size of the body text; 16, or 14 in a chat.
    ///   - headerMultiple: How much larger headings are than the body; 1, or 0.25 in a chat.
    ///   - marginMultiple: How much room there is between blocks; 2, or 1 in a chat.
    ///   - lineHeight: The height of a line, in ems; 1.8, or 1.6 in a chat.
    ///   - borderRadius: The corners of tables, images and films.
    ///   - animated: The source is still being written: what is added to it fades in.
    ///   - enableLatex: Sets `$…$` and `$$…$$` as formulas.
    ///   - enableMermaid: Draws `mermaid` fences as diagrams.
    ///   - enableHtmlPreview: Shows `html` fences as the pages they are, without running their scripts.
    ///   - enableGithubAlert: Draws a quote that opens with `[!NOTE]` and the like as GitHub does.
    ///   - showFootnotes: Lists the footnotes under the document.
    ///   - mediaURL: Finds where the picture, film or sound at an address is, for an app that
    ///     fetches them itself: a file it saved, say. One it throws for shows as unavailable.
    public init(
        _ children: String, variant: MarkdownVariant = .default, fontSize: CGFloat? = nil, headerMultiple: CGFloat? = nil,
        marginMultiple: CGFloat? = nil, lineHeight: CGFloat? = nil, borderRadius: CGFloat = 8, animated: Bool = false,
        enableLatex: Bool = true, enableMermaid: Bool = true, enableHtmlPreview: Bool = false,
        enableGithubAlert: Bool = false, showFootnotes: Bool = true,
        mediaURL: (@MainActor (String) async throws -> URL)? = nil
    ) {
        source = children
        self.animated = animated
        self.mediaURL = mediaURL
        let base: MarkdownTypography = variant == .chat ? .chat : .document
        options = .init(
            typography: .init(
                fontSize: fontSize ?? base.fontSize, headerMultiple: headerMultiple ?? base.headerMultiple,
                lineHeight: lineHeight ?? base.lineHeight, marginMultiple: marginMultiple ?? base.marginMultiple,
                listMarker: base.listMarker
            ),
            cornerRadius: borderRadius, formulas: enableLatex, diagrams: enableMermaid, pages: enableHtmlPreview,
            footnotes: showFootnotes, alerts: enableGithubAlert
        )
    }

    public var body: some View {
        MarkdownDocument(source: source, options: options, animated: animated, mediaURL: mediaURL) { openURL($0) }
    }
}

/// MarkdownKit's document in SwiftUI, sized by its text.
private struct MarkdownDocument: NSViewRepresentable {
    let source: String
    let options: MarkdownDocumentView.Options
    let animated: Bool
    let mediaURL: (@MainActor (String) async throws -> URL)?
    let onOpenLink: (URL) -> Void
    /// Counts the times the document changed its own height, such as when a diagram was drawn.
    @State private var changes = 0

    private var mediaURLProvider: MediaURLProvider? {
        guard let mediaURL else { return nil }
        return { attachment in try await mediaURL(attachment.source) }
    }

    func makeNSView(context _: Context) -> MarkdownDocumentView {
        MarkdownPopups.useUI()
        return MarkdownDocumentView()
    }

    func updateNSView(_ view: MarkdownDocumentView, context _: Context) {
        // Setting the source sizes the view at once; only what comes later changes the page.
        _ = changes
        view.onHeightChange = nil
        view.onOpenLink = onOpenLink
        view.mediaURLProvider = mediaURLProvider
        view.configure(source: source, options: options, isStreaming: animated)
        view.onHeightChange = { Task { changes += 1 } }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: MarkdownDocumentView, context _: Context) -> CGSize? {
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 480, height: 0)).width
        guard width.isFinite else { return nil }
        return CGSize(width: width, height: nsView.height(width: width))
    }

    static func dismantleNSView(_ view: MarkdownDocumentView, coordinator _: ()) { view.invalidate() }
}
