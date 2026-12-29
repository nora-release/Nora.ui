import SwiftUI
import ThemeKit
import NoraUI

/// Markdown, laid out as LobeHub UI documents it: what each piece of syntax looks like, the
/// variants, a document as it streams in, then the parameters.
struct MarkdownExample: View {
    var body: some View {
        ExamplePage(
            title: "Markdown",
            summary: """
            Markdown renders markdown text. It supports headings, lists, links, images, code blocks and more, with \
            formulas, diagrams and footnotes.
            """
        ) {
            basic
            media
            lists
            code
            diagrams
            notes
            section("Variants")
            MarkdownDemo(title: "Variants", note: "Explore different component variants default and chat.", source: MarkdownSamples.full, variant: .chat)
            section("Streaming")
            MarkdownStreamingDemo()
            MarkdownAPIs()
        }
    }

    @ViewBuilder private var basic: some View {
        section("Basic")
        MarkdownDemo(
            title: "Headings",
            note: "Add one to six # symbols before the heading text. How many there are decides the heading's level and size.",
            source: MarkdownSamples.headings
        )
        MarkdownDemo(title: "Paragraph", note: "Leave an empty line between paragraphs.", source: MarkdownSamples.paragraphs)
        MarkdownDemo(
            title: "Styling text",
            note: """
            Bold is ** ** or __ __, italic * * or _ _, strikethrough ~~ ~~, underline <ins>, subscript <sub>, superscript \
            <sup>, and keys <kbd>.
            """,
            source: MarkdownSamples.stylingText
        )
        MarkdownDemo(title: "Break Lines", note: "Support <br> tags to create a line break.", source: MarkdownSamples.breakLines)
        MarkdownDemo(title: "Quoting text", note: "Quote text with a >. It has a line on its left and is gray.", source: MarkdownSamples.quotes)
        MarkdownDemo(
            title: "Links",
            note: "Wrap link text in brackets [ ], then the URL in parentheses ( ). A valid URL on its own becomes a link too.",
            source: MarkdownSamples.links
        )
        MarkdownDemo(
            title: "Tables",
            note: "Divide words with hyphens - for the first row, then separate each column with a pipe |.",
            source: MarkdownSamples.tables
        )
    }

    @ViewBuilder private var media: some View {
        section("Media")
        MarkdownDemo(
            title: "Images",
            note: "Add ! and wrap the alt text in [ ], then the link for the image in parentheses ( ). It may be a URL, a path or a data URI. The width and height of an <img> are kept to.",
            source: MarkdownSamples.images
        )
        MarkdownDemo(title: "Videos", source: MarkdownSamples.videos)
    }

    @ViewBuilder private var lists: some View {
        section("Lists")
        MarkdownDemo(title: "Lists", note: "Organize items into ordered and unordered lists.", source: MarkdownSamples.lists, variant: .chat)
        MarkdownDemo(
            title: "Task lists",
            note: "Preface list items with a hyphen and space followed by [ ]. To mark a task as complete, use [x].",
            source: MarkdownSamples.taskLists
        )
    }

    @ViewBuilder private var code: some View {
        section("Code")
        MarkdownDemo(
            title: "Inline code",
            note: "Call out code within a sentence with single backticks. The text within them will not be formatted.",
            source: MarkdownSamples.inlineCode
        )
        MarkdownDemo(
            title: "Color models",
            note: "A color within backticks shows what it looks like: #RRGGBB, rgb(R,G,B) or hsl(H,S,L).",
            source: MarkdownSamples.colors
        )
        MarkdownDemo(
            title: "Code blocks",
            note: "Name a language after the fence to highlight the code. The header folds a block and copies it.",
            source: MarkdownSamples.codeBlocks
        )
    }

    @ViewBuilder private var diagrams: some View {
        section("Math and Diagrams")
        MarkdownDemo(
            title: "LaTeX Math",
            note: "Use $ around a formula in the text, and $$ around one on a line of its own.",
            source: MarkdownSamples.math
        )
        MarkdownDemo(
            title: "Mermaid diagrams",
            note: "Mermaid is a Markdown-inspired syntax for generating diagrams.",
            source: MarkdownSamples.mermaid
        )
        MarkdownDemo(
            title: "HTML preview",
            note: "Shows a finished html fence as the page it is, without running its scripts. Enable with enableHtmlPreview.",
            source: MarkdownSamples.htmlPreview, enableHtmlPreview: true
        )
    }

    @ViewBuilder private var notes: some View {
        section("Footnotes")
        MarkdownDemo(
            title: "Footnotes",
            note: """
            Refer to a footnote with [^1], and write it anywhere as [^1]: My reference. Footnotes always render at the \
            bottom of the content.
            """,
            source: MarkdownSamples.footnotes
        )
        MarkdownDemo(title: "Footnotes with links", source: MarkdownSamples.customFootnotes)
        section("Alerts")
        MarkdownDemo(
            title: "Alerts",
            note: """
            A quote that opens with [!NOTE], [!TIP], [!IMPORTANT], [!WARNING] or [!CAUTION] stands out. Use one only when \
            it is crucial, and avoid placing alerts one after another. Enable with enableGithubAlert.
            """,
            source: MarkdownSamples.alerts, enableGithubAlert: true
        )
    }

    private func section(_ title: String) -> some View {
        SwiftUI.Text(title).font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
    }
}

/// A document in the sizes its controls give it.
private struct MarkdownDemo: View {
    let title: String
    var note: String?
    let source: String
    var enableHtmlPreview = false
    var enableGithubAlert = false
    @State private var variant: MarkdownVariant
    @State private var fontSize: Double?
    @State private var headerMultiple: Double?
    @State private var lineHeight: Double?
    @State private var marginMultiple: Double?

    init(title: String, note: String? = nil, source: String, variant: MarkdownVariant = .default, enableHtmlPreview: Bool = false,
         enableGithubAlert: Bool = false) {
        self.title = title
        self.note = note
        self.source = source
        self.enableHtmlPreview = enableHtmlPreview
        self.enableGithubAlert = enableGithubAlert
        _variant = State(initialValue: variant)
    }

    var body: some View {
        ExampleBlock(title: title, note: note, code: code) {
            ExampleControl(name: "variant", values: MarkdownVariant.allCases, value: $variant)
            ExampleNumberControl(name: "fontSize", value: $fontSize, min: 12)
            ExampleNumberControl(name: "headerMultiple", value: $headerMultiple, min: 0, step: 0.1)
            ExampleNumberControl(name: "lineHeight", value: $lineHeight, min: 1, step: 0.1)
            ExampleNumberControl(name: "marginMultiple", value: $marginMultiple, min: 0, step: 0.1)
        } content: {
            Markdown(
                source, variant: variant, fontSize: fontSize.map { CGFloat($0) }, headerMultiple: headerMultiple.map { CGFloat($0) },
                marginMultiple: marginMultiple.map { CGFloat($0) }, lineHeight: lineHeight.map { CGFloat($0) },
                enableHtmlPreview: enableHtmlPreview, enableGithubAlert: enableGithubAlert
            )
            .padding(24)
        }
    }

    private var code: String {
        var arguments = ["source"]
        if variant != .default { arguments.append("variant: .\(variant.rawValue)") }
        for (name, value) in [("fontSize", fontSize), ("headerMultiple", headerMultiple), ("marginMultiple", marginMultiple), ("lineHeight", lineHeight)] {
            if let value { arguments.append("\(name): \(value.formatted(.number.grouping(.never)))") }
        }
        if enableHtmlPreview { arguments.append("enableHtmlPreview: true") }
        if enableGithubAlert { arguments.append("enableGithubAlert: true") }
        return MarkdownCode.usage(source: source, arguments: arguments)
    }
}

/// A document written a few letters at a time, as a model's reply arrives.
private struct MarkdownStreamingDemo: View {
    @State private var text = ""
    @State private var isStreaming = false
    @State private var animated = true
    @State private var variant = MarkdownVariant.chat
    @State private var speed: Double? = 200
    @State private var stream: Task<Void, Never>?

    var body: some View {
        ExampleBlock(
            title: "Streaming",
            note: "While animated is on, what is added to the source fades in. Press Start to have the document written.",
            code: MarkdownCode.streaming
        ) {
            ExampleControl(name: "animated", value: $animated)
            ExampleControl(name: "variant", values: MarkdownVariant.allCases, value: $variant)
            ExampleNumberControl(name: "chars/s", value: $speed, min: 10, step: 50)
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                NoraUI.Button(isStreaming ? "Stop" : "Start") { isStreaming ? stop() : start() }
                Markdown(text, variant: variant, animated: animated && isStreaming)
            }
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
        }
        .onDisappear(perform: stop)
    }

    private func start() {
        text = ""
        isStreaming = true
        stream = Task {
            var rest = Substring(MarkdownSamples.full)
            while !rest.isEmpty {
                try? await Task.sleep(for: .milliseconds(50))
                guard !Task.isCancelled else { return }
                let chunk = rest.prefix(max(1, Int((speed ?? 200) / 20)))
                text += chunk
                rest = rest.dropFirst(chunk.count)
            }
            isStreaming = false
        }
    }

    private func stop() {
        stream?.cancel()
        stream = nil
        isStreaming = false
    }
}

private struct MarkdownAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "children", description: "The Markdown source", type: "String", defaultValue: "-"),
                .init(property: "variant", description: "The sizes the document starts from: a page to read, or a message set close", type: "MarkdownVariant", defaultValue: ".default"),
                .init(property: "fontSize", description: "The size of the body text", type: "CGFloat?", defaultValue: "16, chat 14"),
                .init(property: "headerMultiple", description: "How much larger headings are than the body", type: "CGFloat?", defaultValue: "1, chat 0.25"),
                .init(property: "marginMultiple", description: "How much room there is between blocks", type: "CGFloat?", defaultValue: "2, chat 1"),
                .init(property: "lineHeight", description: "The height of a line, in ems", type: "CGFloat?", defaultValue: "1.8, chat 1.6"),
                .init(property: "borderRadius", description: "The corners of tables, images and films", type: "CGFloat", defaultValue: "8"),
                .init(property: "animated", description: "The source is still being written: what is added to it fades in", type: "Bool", defaultValue: "false"),
                .init(property: "enableLatex", description: "Sets $…$ and $$…$$ as formulas", type: "Bool", defaultValue: "true"),
                .init(property: "enableMermaid", description: "Draws mermaid fences as diagrams", type: "Bool", defaultValue: "true"),
                .init(property: "enableHtmlPreview", description: "Shows html fences as the pages they are, without running their scripts", type: "Bool", defaultValue: "false"),
                .init(property: "enableGithubAlert", description: "Draws a quote that opens with [!NOTE] and the like as GitHub does", type: "Bool", defaultValue: "false"),
                .init(property: "showFootnotes", description: "Lists the footnotes under the document", type: "Bool", defaultValue: "true"),
                .init(property: "mediaURL", description: "Finds where the picture, film or sound at an address is, for an app that fetches them itself", type: "((String) async throws -> URL)?", defaultValue: "-"),
            ])
            SwiftUI.Text("A link opens with the openURL action of the environment.")
                .font(.app(size: 13))
                .foregroundStyle(.textSecondary)
        }
    }
}
