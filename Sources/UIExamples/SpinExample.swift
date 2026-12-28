import SwiftUI
import ThemeKit
import NoraUI

/// Spin, laid out as LobeHub UI documents it: the basic demo, then the parameters and when to use
/// which indicator.
struct SpinExample: View {
    var body: some View {
        ExamplePage(title: "Spin", summary: "Lightweight loading indicator with size presets, a determinate progress ring, a network variant for AI work, and a cover over content.") {
            ExampleBlock(title: "Basic", code: SpinCode.basic) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 16) {
                        Spin(size: .small)
                        Spin(size: .middle)
                        Spin(size: .large)
                    }
                    HStack(spacing: 16) {
                        Spin(size: .middle, percent: 30)
                        Spin(size: .large, percent: 72)
                    }
                    HStack(spacing: 16) {
                        Spin(size: .small, variant: .network)
                        Spin(size: .middle, variant: .network)
                        Spin(size: .large, variant: .network)
                    }
                    HStack(spacing: 16) {
                        Spin(label: "Running a command") { Icon(.computerTerminal01, size: 11) }
                        Spin(size: .large, label: "Reading a file") { Icon(.file01, size: 17) }
                    }
                    Spin(tip: "Loading…") {
                        SwiftUI.Text("content").font(.app(size: 14))
                            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                    }
                    .padding(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(Color.themed { $0.label.separator }, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    )
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            SpinAPIs()
        }
    }
}

/// Spin's parameters and LobeHub UI's notes on them.
private struct SpinAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "size", description: "The glyph's side: .small 14, .middle 20, .large 32, or any number", type: "SpinSize", defaultValue: ".middle"),
                .init(property: "percent", description: "Draws a progress ring filled this far, 0 to 100", type: "Double?", defaultValue: "-"),
                .init(property: "variant", description: "The loader, or the network for a model or agent", type: "SpinVariant", defaultValue: ".default"),
                .init(property: "spinning", description: "Shows the glyph; off, only the content shows", type: "Bool", defaultValue: "true"),
                .init(property: "tip", description: "A line under the glyph, over content", type: "String?", defaultValue: "-"),
                .init(property: "indicator", description: "A glyph of your own", type: "() -> some View", defaultValue: "-"),
                .init(property: "around", description: "A small mark of what is being done, which the loader turns round", type: "() -> some View", defaultValue: "-"),
                .init(property: "label", description: "What VoiceOver says of a loader round a mark", type: "String", defaultValue: "\"Loading\""),
                .init(property: "content", description: "What the glyph covers while it spins", type: "() -> some View", defaultValue: "-"),
            ])
            heading("Determinate progress")
            note("Pass percent (0–100) with the default variant to draw a progress ring in place of the spinning loader.")
            heading("Network variant")
            note("variant: .network draws a layered network: nodes pulse, and particles flow between layers. It stays still when Reduce Motion is on. Use it only while the person waits on a model or agent; plain network requests use the default variant.")
            heading("Which indicator to use")
            APITable(rows: [
                .init(property: "A button or icon action", description: "Button(loading:) / ActionIcon(loading:)", type: "follows the button", defaultValue: "-"),
                .init(property: "Background sync beside a title or list item", description: "Spin", type: ".small", defaultValue: "-"),
                .init(property: "A model or agent (reasoning, tool call, task step)", description: "Spin(variant: .network)", type: ".small inline, .middle in a card", defaultValue: "-"),
                .init(property: "A panel whose layout is unknown", description: "Spin(variant: .network), centred", type: ".large", defaultValue: "-"),
                .init(property: "Existing content being replaced", description: "Spin around the content", type: ".middle", defaultValue: "-"),
            ])
            heading("Covering content")
            note("Given content, Spin covers it with a tinted layer, the glyph and the tip while spinning is true; spinning: false shows only the content.")
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
