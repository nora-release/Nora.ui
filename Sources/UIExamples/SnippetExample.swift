import SwiftUI
import ThemeKit
import NoraUI

/// Snippet, laid out as LobeHub UI documents it: the default, then its parameters.
struct SnippetExample: View {
    @State private var code = "swift package resolve"
    @State private var prefix = "$"
    @State private var language = "sh"
    @State private var variant = HighlighterVariant.filled
    @State private var copyable = true
    @State private var shadow = false
    @State private var spotlight = false

    var body: some View {
        ExamplePage(
            title: "Snippet",
            summary: "One line of highlighted code, such as a command, with a symbol before it and a button that copies it."
        ) {
            ExampleBlock(
                title: "Default",
                note: "The prefix is shown and not copied. Code too long for its row scrolls sideways.",
                code: SnippetCode.playground(
                    code: code, prefix: prefix, language: language, variant: variant,
                    copyable: copyable, shadow: shadow, spotlight: spotlight
                )
            ) {
                ExampleTextControl(name: "code", value: $code)
                ExampleTextControl(name: "prefix", value: $prefix)
                ExampleTextControl(name: "language", value: $language)
                ExampleControl(name: "variant", values: HighlighterVariant.allCases, value: $variant)
                ExampleControl(name: "copyable", value: $copyable)
                ExampleControl(name: "shadow", value: $shadow)
                ExampleControl(name: "spotlight", value: $spotlight)
            } content: {
                Snippet(
                    code, prefix: prefix, language: language, copyable: copyable, variant: variant,
                    shadow: shadow, spotlight: spotlight
                )
                .frame(maxWidth: .infinity, minHeight: 180)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                APITable(rows: [
                    .init(property: "code", description: "The code; the space around it is trimmed", type: "String", defaultValue: "-"),
                    .init(property: "prefix", description: "Shown before the code and not copied, such as a prompt's $", type: "String?", defaultValue: "-"),
                    .init(property: "language", description: "Its language by id or alias", type: "String", defaultValue: "\"tsx\""),
                    .init(property: "copyable", description: "Shows a copy button", type: "Bool", defaultValue: "true"),
                    .init(property: "variant", description: "filled, outlined or borderless", type: "HighlighterVariant", defaultValue: ".filled"),
                    .init(property: "shadow", description: "Lifts it with a shadow", type: "Bool", defaultValue: "false"),
                    .init(property: "spotlight", description: "Lights it under the pointer", type: "Bool", defaultValue: "false"),
                ])
            }
        }
    }
}
