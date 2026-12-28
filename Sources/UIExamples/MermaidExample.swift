import SwiftUI
import ThemeKit
import NoraUI

/// Mermaid, laid out as LobeHub UI documents it: the default, full featured, custom actions, a
/// diagram as it streams in, one of each kind of diagram, then the parameters.
struct MermaidExample: View {
    var body: some View {
        ExamplePage(
            title: "Mermaid",
            summary: """
            Mermaid renders Mermaid diagrams: flowcharts, sequence diagrams, class diagrams, and more, with customizable \
            styling and interactive features. Click a diagram to zoom and pan it in a window of its own.
            """
        ) {
            MermaidDemo(title: "Default", fullFeatured: false)
            MermaidDemo(title: "Full Featured", fullFeatured: true)
            ExampleBlock(title: "Actions Render", code: MermaidCode.actionsRender) { MermaidActionsRenderDemo() }
            MermaidStreamingDemo()
            SwiftUI.Text("Diagram Syntax").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            ForEach(MermaidSamples.kinds, id: \.title) { kind in
                ExampleBlock(title: kind.title, code: MermaidCode.diagram(kind.source)) { Mermaid(kind.source) }
            }
            MermaidAPIs()
        }
    }
}

private struct MermaidDemo: View {
    let title: String
    let fullFeatured: Bool
    @State private var source = MermaidSamples.basic
    @State private var copyable = true
    @State private var shadow = false
    @State private var showLanguage = true
    @State private var variant = HighlighterVariant.filled

    var body: some View {
        ExampleBlock(
            title: title,
            note: fullFeatured ? nil : "A diagram takes the current theme's colours, as code does; switch the theme in the sidebar to see another.",
            code: MermaidCode.usage(copyable: copyable, shadow: shadow, showLanguage: showLanguage, variant: variant, fullFeatured: fullFeatured)
        ) {
            ExampleTextControl(name: "children", value: $source)
            ExampleControl(name: "copyable", value: $copyable)
            ExampleControl(name: "shadow", value: $shadow)
            ExampleControl(name: "showLanguage", value: $showLanguage)
            ExampleControl(name: "variant", values: HighlighterVariant.allCases, value: $variant)
        } content: {
            Mermaid(source, copyable: copyable, showLanguage: showLanguage, variant: variant, shadow: shadow, fullFeatured: fullFeatured)
        }
    }
}

private struct MermaidActionsRenderDemo: View {
    @State private var alert: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Mermaid(MermaidSamples.basic, fullFeatured: true) { context in
                context.originalNode
                ActionIcon(icon: .alertCircle, size: context.actionIconSize) { alert = "\(context.content.count) characters" }
            }
            ExampleCode("onClick: \(alert ?? "-")")
        }
    }
}

private struct MermaidStreamingDemo: View {
    @State private var length = 0
    @State private var run = 0

    private static let total = MermaidSamples.streaming.map(\.count).max() ?? 0
    private var isStreaming: Bool { length < Self.total }

    var body: some View {
        ExampleBlock(
            title: "Streaming",
            note: """
            While a diagram is still streaming, chunks that are not valid syntax yet keep the last rendered diagram on \
            screen; errors are only reported once streaming ends.
            """,
            code: MermaidCode.streaming
        ) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    NoraUI.Button("Restart streaming", variant: .primary) { run += 1 }
                    SwiftUI.Text(isStreaming ? "Streaming \(length) / \(Self.total)" : "Done")
                        .font(.app(size: 14))
                        .monospacedDigit()
                        .foregroundStyle(.textSecondary)
                }
                ForEach(MermaidSamples.streaming, id: \.self) { source in
                    Mermaid(String(source.prefix(length)), animated: length < source.count, fullFeatured: true)
                }
            }
        }
        .task(id: run) {
            length = 0
            while isStreaming {
                try? await Task.sleep(for: .milliseconds(40))
                guard !Task.isCancelled else { return }
                length = min(length + 3, Self.total)
            }
        }
    }
}

private struct MermaidAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Mermaid").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "children", description: "The diagram's Mermaid source; leading and trailing whitespace is trimmed", type: "String", defaultValue: "-"),
                .init(property: "animated", description: "The source is still being written: what is not a diagram yet leaves the last one drawn on screen", type: "Bool", defaultValue: "false"),
                .init(property: "copyable", description: "Shows a button that copies the source", type: "Bool", defaultValue: "true"),
                .init(property: "showLanguage", description: "Shows \"Mermaid\": a tag on hover, or the header's title when full featured", type: "Bool", defaultValue: "true"),
                .init(property: "variant", description: "filled, outlined or borderless", type: "HighlighterVariant", defaultValue: ".filled"),
                .init(property: "shadow", description: "Lifts the container with a shadow", type: "Bool", defaultValue: "false"),
                .init(property: "actionIconSize", description: "The size of the actions' icons; full featured, .small", type: "ActionIconSize?", defaultValue: "28 × 16"),
                .init(property: "fullFeatured", description: "Puts the diagram under a header with its actions and a fold toggle", type: "Bool", defaultValue: "false"),
                .init(property: "defaultExpand", description: "Full featured: whether the diagram starts unfolded", type: "Bool", defaultValue: "true"),
                .init(property: "fileName", description: "The title in place of \"Mermaid\"", type: "String?", defaultValue: "-"),
                .init(property: "actionsRender", description: "Builds the actions from the copy button (originalNode) and the source", type: "(HighlighterActionsContext) -> some View", defaultValue: "-"),
                .init(property: "bodyRender", description: "Builds the body from the diagram (originalNode) and the source", type: "(MermaidBodyContext) -> some View", defaultValue: "-"),
            ])
            SwiftUI.Text("SyntaxMermaid").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "children", description: "The diagram's Mermaid source", type: "String", defaultValue: "-"),
                .init(property: "animated", description: "The source is still being written", type: "Bool", defaultValue: "false"),
                .init(property: "variant", description: "A padded variant puts 16 points around the diagram", type: "HighlighterVariant", defaultValue: ".borderless"),
            ])
        }
    }
}
