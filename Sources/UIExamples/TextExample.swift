import SwiftUI
import ThemeKit
import NoraUI

/// Text, laid out as LobeHub UI documents it: its types, headings, formatting and ellipsis, the
/// shimmer, then its parameters.
struct TextExample: View {
    @State private var type = TextTypeChoice.none
    @State private var element = TextElement.div
    @State private var strong = false
    @State private var italic = false
    @State private var underline = false
    @State private var delete = false
    @State private var mark = false
    @State private var code = false
    @State private var shiny = false

    var body: some View {
        ExamplePage(
            title: "Text",
            summary: "Typography with semantic types, formatting options, and single- or multi-line ellipsis with a tooltip."
        ) {
            ExampleBlock(title: "Default", code: TextCode.default(
                type: type.value, element: element, strong: strong, italic: italic, underline: underline,
                delete: delete, mark: mark, code: code, shiny: shiny
            )) {
                ExampleControl(name: "type", values: TextTypeChoice.allCases, label: \.label, value: $type)
                ExampleControl(name: "as", values: TextElement.allCases, value: $element)
                ExampleControl(name: "strong", value: $strong)
                ExampleControl(name: "italic", value: $italic)
                ExampleControl(name: "underline", value: $underline)
                ExampleControl(name: "delete", value: $delete)
                ExampleControl(name: "mark", value: $mark)
                ExampleControl(name: "code", value: $code)
                ExampleControl(name: "shiny", value: $shiny)
            } content: {
                NoraUI.Text(
                    "The quick brown fox jumps over the lazy dog",
                    as: element, type: type.value, strong: strong, italic: italic, underline: underline,
                    delete: delete, mark: mark, code: code, shiny: shiny
                )
                .frame(maxWidth: .infinity, minHeight: 100)
            }
            ExampleBlock(title: "Basic", note: "Types, colors, headings, formatting combinations, and ellipsis modes.", code: TextCode.basic) {
                Flexbox(gap: 24, padding: 16) {
                    Flexbox(gap: 8) {
                        NoraUI.Text("Default text")
                        NoraUI.Text("Secondary text", type: .secondary)
                        NoraUI.Text("Success text", type: .success)
                        NoraUI.Text("Warning text", type: .warning)
                        NoraUI.Text("Danger text", type: .danger)
                        NoraUI.Text("Info text", type: .info)
                        NoraUI.Text("Disabled text", disabled: true)
                    }
                    Flexbox(gap: 8) {
                        NoraUI.Text("Heading 1", as: .h1)
                        NoraUI.Text("Heading 2", as: .h2)
                        NoraUI.Text("Heading 3", as: .h3)
                        NoraUI.Text("Heading 4", as: .h4)
                        NoraUI.Text("Heading 5", as: .h5)
                        NoraUI.Text("Paragraph", as: .p)
                    }
                    Flexbox(align: .start, gap: 8) {
                        NoraUI.Text("Bold text", strong: true)
                        NoraUI.Text("Italic text", italic: true)
                        NoraUI.Text("Underlined text", underline: true)
                        NoraUI.Text("Deleted text", delete: true)
                        NoraUI.Text("Marked text", mark: true)
                        NoraUI.Text("Code text", code: true)
                        NoraUI.Text("Thinking in progress", shiny: true)
                        NoraUI.Text("Thinking slowly", shiny: true, shinyDuration: 3)
                        NoraUI.Text("Combined formatting", underline: true, delete: true, mark: true)
                    }
                    NoraUI.Text(Self.longText, ellipsis: true)
                        .frame(width: 240, alignment: .leading)
                    NoraUI.Text(Self.longText, ellipsis: TextEllipsis(rows: 2, tooltip: TextTooltip(stringLiteral: Self.longText)))
                        .frame(width: 280, alignment: .leading)
                }
            }
            ExampleBlock(
                title: "Shiny",
                note: "The shimmer sweeps the text while the icons beside it keep their own colour.",
                code: TextCode.shiny
            ) {
                Flexbox(gap: 12, padding: 16) {
                    NoraUI.Text("Plain shiny text", shiny: true)
                    NoraUI.Text("Resting at the secondary text color", shiny: true, shinyRestColor: .textSecondary)
                    NoraUI.Text(shiny: true) {
                        HStack(spacing: 6) {
                            SwiftUI.Text("Bash:")
                            ShinyChip()
                            Icon(.tick02, size: 14, color: Color.themed { $0.status.success })
                        }
                    }
                }
            }
            TextAPIs()
        }
    }

    static let longText = "This is a very long text that will be truncated with ellipsis when it exceeds the container width. This is a very long text that will be truncated with ellipsis when it exceeds the container width."
}

enum TextTypeChoice: CaseIterable, Hashable, Sendable {
    case none, secondary, success, warning, danger, info

    var value: TextType? {
        switch self {
        case .none: nil
        case .secondary: .secondary
        case .success: .success
        case .warning: .warning
        case .danger: .danger
        case .info: .info
        }
    }

    var label: String { value?.rawValue ?? "-" }
}

/// The command chip the Shiny demo shows its shimmer passing over.
private struct ShinyChip: View {
    var body: some View {
        HStack(spacing: 6) {
            Icon(.commandLine, size: 14)
            SwiftUI.Text("Read round-3 actionable review feedback")
        }
        .font(.app(size: 12, design: .monospaced))
        .padding(.vertical, 2)
        .padding(.horizontal, 10)
        .background(Capsule().fill(Color.themed { $0.content.controlBackground }))
    }
}

/// Text's parameters, as LobeHub UI's documentation lists them.
private struct TextAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("Text").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                SwiftUI.Text("Takes a string, or views whose text it styles alike.").font(.app(size: 12)).foregroundStyle(.textTertiary)
                APITable(rows: Self.rows)
            }
        }
    }

    static let rows: [APITable.Row] = [
        .init(property: "align", description: "Text alignment; the text then takes the whole width", type: "TextAlignment?", defaultValue: "-"),
        .init(property: "as", description: "Heading variants h1–h5 and p apply matching typographic styles", type: "TextElement", defaultValue: ".div"),
        .init(property: "code", description: "Monospace code font", type: "Bool", defaultValue: "false"),
        .init(property: "color", description: "Custom text color", type: "Color?", defaultValue: "-"),
        .init(property: "delete", description: "Strikethrough text", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Disabled text color", type: "Bool", defaultValue: "false"),
        .init(property: "ellipsis", description: "true for one line; rows for more; tooltip shows the whole on hover, tooltipWhenOverflow only when cut off", type: "TextEllipsis", defaultValue: "false"),
        .init(property: "fontSize", description: "Font size", type: "CGFloat?", defaultValue: "-"),
        .init(property: "italic", description: "Italic text", type: "Bool", defaultValue: "false"),
        .init(property: "lineClamp", description: "Clamp lines. Ignored when ellipsis is given", type: "Int?", defaultValue: "-"),
        .init(property: "lineHeight", description: "Line height, as a multiple of the font size", type: "CGFloat?", defaultValue: "-"),
        .init(property: "mark", description: "Highlighted text", type: "Bool", defaultValue: "false"),
        .init(property: "noWrap", description: "Keep it on one line", type: "Bool", defaultValue: "false"),
        .init(property: "shiny", description: "Looping shimmer sweep for loading or streaming text; still when the system asks for less motion", type: "Bool", defaultValue: "false"),
        .init(property: "shinyDuration", description: "Sweep cycle length in seconds", type: "Double", defaultValue: "1.5"),
        .init(property: "shinyRestColor", description: "The color between sweeps, for a label that keeps the weight of the text around it; LobeHub UI's --shiny-rest-color", type: "Color?", defaultValue: "dimmed color"),
        .init(property: "strong", description: "Bold text", type: "Bool", defaultValue: "false"),
        .init(property: "textTransform", description: "Text transform", type: "TextTransform?", defaultValue: "-"),
        .init(property: "type", description: "Semantic text color", type: "TextType?", defaultValue: "-"),
        .init(property: "underline", description: "Underlined text", type: "Bool", defaultValue: "false"),
        .init(property: "weight", description: "Font weight", type: "TextWeight?", defaultValue: "-"),
    ]
}
