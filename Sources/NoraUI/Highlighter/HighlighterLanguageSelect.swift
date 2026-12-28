import CodeKit
import SwiftUI
import ThemeKit

/// LobeHub UI's LangSelect: a searchable select of Plaintext and every language Shiki knows, each
/// with its file icon.
struct HighlighterLanguageSelect: View {
    @Binding var language: String

    static let options: SelectOptions<String> = {
        let plaintext = SelectOption(value: HighlighterLanguage.plaintext, title: "Plaintext,plaintext,*.text,*.txt") {
            HighlighterLanguageLabel(name: "Plaintext", filename: "*.txt")
        }
        let languages = CodeLanguage.languages.map { item in
            SelectOption(
                value: item.id,
                title: ([item.name, item.id] + (item.aliases ?? []).map { "*.\($0)" }).joined(separator: ",")
            ) {
                HighlighterLanguageLabel(name: item.name, filename: "*.\(item.aliases?.first ?? item.id)")
            }
        }
        return ([plaintext] + languages).map { .option($0) }
    }()

    /// The option a language is chosen as: its id, found by an alias too, or Plaintext.
    static func optionValue(_ language: String) -> String {
        CodeLanguage.matching(language)?.id ?? HighlighterLanguage.plaintext
    }

    var body: some View {
        Select(
            options: Self.options,
            value: Binding { Self.optionValue(language) } set: { if let new = $0 { language = new } },
            size: .small,
            variant: .borderless,
            showSearch: true,
            labelRender: { option in
                AnyView(HighlighterLanguageLabel(
                    name: HighlighterLanguage.displayName(option.value),
                    filename: HighlighterLanguage.filename(option.value)
                ))
            }
        )
    }
}

/// A language's file icon and name.
private struct HighlighterLanguageLabel: View {
    let name: String
    let filename: String

    var body: some View {
        HStack(spacing: 4) {
            FileTypeIcon(filename: filename, size: 18)
            SwiftUI.Text(name)
                .font(.app(size: 13))
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }
}
