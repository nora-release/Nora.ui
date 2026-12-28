import Foundation

/// A language Shiki highlights: its id, display name, aliases, usual file extension and the
/// file type icon that stands for it, if one does.
public struct CodeLanguage: Decodable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let aliases: [String]?
    public let `extension`: String
    public let icon: CatppuccinIconName?

    public static let languages: [CodeLanguage] = {
        guard let url = Bundle.module.url(forResource: "languages", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let languages = try? JSONDecoder().decode([CodeLanguage].self, from: data)
        else { return [] }
        return languages
    }()

    /// The language `input` names by its id or an alias, case ignored.
    public static func matching(_ input: String?) -> CodeLanguage? {
        guard let input, !input.isEmpty else { return nil }
        let normalized = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return languages.first { $0.id == normalized || $0.aliases?.contains(normalized) == true }
    }
}
