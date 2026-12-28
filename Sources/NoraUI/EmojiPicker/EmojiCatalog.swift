import Foundation

/// An emoji, or a picture that stands among them.
public struct Emoji: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let keywords: [String]
    /// What choosing it gives: the emoji itself, or the picture's address.
    public let value: String
    public let isPicture: Bool

    /// A picture of your own, by its web address, path or data URI.
    public init(id: String, name: String, keywords: [String] = [], src: String) {
        self.init(id: id, name: name, keywords: keywords, value: src, isPicture: true)
    }

    init(id: String, name: String, keywords: [String], value: String, isPicture: Bool) {
        self.id = id
        self.name = name
        self.keywords = keywords
        self.value = value
        self.isPicture = isPicture
    }
}

/// A set of emoji under one heading.
public struct EmojiCategory: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let emojis: [Emoji]
    let keywords: [String]

    public init(id: String, name: String, emojis: [Emoji]) {
        self.init(id: id, name: name, keywords: [], emojis: emojis)
    }

    init(id: String, name: String, keywords: [String], emojis: [Emoji]) {
        self.id = id
        self.name = name
        self.keywords = keywords
        self.emojis = emojis
    }
}

/// Every emoji by category, and how they are searched, from Emoji Mart's data: `Emoji.json` is
/// @emoji-mart/data 1.2.1, set 15 (MIT, see LICENSE), less its skin tones, with
/// Chinese words for the common ones.
public struct EmojiCatalog: Sendable {
    public static let shared = EmojiCatalog(categories: load())

    public let categories: [EmojiCategory]
    private let words: [Entry]
    private let byID: [String: Emoji]

    /// An emoji's words in the order they count, each with how far in it stands.
    private struct Entry {
        let emoji: Emoji
        let words: [(text: String, position: Int)]
    }

    init(categories: [EmojiCategory]) {
        self.categories = categories
        words = categories.flatMap(\.emojis).map { emoji in
            var position = 0
            let texts = Self.split(emoji.id) + Self.split(emoji.name) + emoji.keywords.map { $0.lowercased() } + [emoji.value]
            return Entry(emoji: emoji, words: texts.map { text in
                defer { position += text.count + 1 }
                return (text, position)
            })
        }
        byID = Dictionary(categories.flatMap(\.emojis).map { ($0.id, $0) }) { first, _ in first }
    }

    @MainActor private static var last: (custom: [EmojiCategory], catalog: EmojiCatalog)?

    /// Every emoji with sets of your own before them, kept for the next time a view asks.
    @MainActor static func with(_ custom: [EmojiCategory]) -> EmojiCatalog {
        if custom.isEmpty { return shared }
        if let last, last.custom == custom { return last.catalog }
        let catalog = EmojiCatalog(categories: custom + shared.categories)
        last = (custom, catalog)
        return catalog
    }

    public subscript(id: String) -> Emoji? { byID[id] }

    /// The emoji with a word that starts with each word of `query`, the closest first; a
    /// category's own name gives all of it.
    public func search(_ query: String, limit: Int = 90) -> [Emoji] {
        let query = query.lowercased().folding(options: .diacriticInsensitive, locale: nil).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        if let category = categories.first(where: { $0.name.lowercased() == query || $0.keywords.contains(query) }) {
            return category.emojis
        }
        var found = words.map { (entry: $0, score: 0) }
        for word in Set(query.split { $0.isWhitespace || $0 == "," || $0 == "|" || $0 == "-" || $0 == "_" }.map(String.init)) {
            found = found.compactMap { entry, _ in
                if entry.emoji.id == word { return (entry, 0) }
                let match = entry.words.first { $0.text.hasPrefix(word) || Self.bare($0.text) == Self.bare(word) }
                return match.map { (entry, $0.position + 1) }
            }
        }
        return found
            .sorted { ($0.score, $0.entry.emoji.id) < ($1.score, $1.entry.emoji.id) }
            .prefix(limit).map(\.entry.emoji)
    }

    /// An emoji typed by hand may lack the mark that has it drawn in colour.
    private static func bare(_ text: String) -> String {
        text.unicodeScalars.contains("\u{FE0F}") ? String(text.unicodeScalars.filter { $0 != "\u{FE0F}" }) : text
    }

    private static func split(_ text: String) -> [String] {
        text.lowercased().split { $0 == "-" || $0 == "_" || $0.isWhitespace }.map(String.init)
    }

    private static func load() -> [EmojiCategory] {
        struct Category: Decodable {
            let id: String
            let name: String
            let keywords: String
            let emojis: [[String]]
        }
        guard let url = Bundle.module.url(forResource: "Emoji", withExtension: "json"),
              let categories = try? JSONDecoder().decode([Category].self, from: Data(contentsOf: url))
        else {
            assertionFailure("Emoji.json is missing from UI's resources")
            return []
        }
        return categories.map { category in
            EmojiCategory(id: category.id, name: category.name, keywords: words(category.keywords), emojis: category.emojis.map {
                Emoji(id: $0[0], name: $0[2], keywords: words($0[3]), value: $0[1], isPicture: false)
            })
        }
    }

    private static func words(_ text: String) -> [String] {
        text.split(separator: " ").map(String.init)
    }
}

/// Which emoji are chosen most, kept from one time to the next, as Emoji Mart keeps them.
struct EmojiFrequency {
    static let key = "EmojiPicker.frequently"
    static let lastKey = "EmojiPicker.last"
    /// What stands there before anything was chosen.
    static let starters = ["+1", "grinning", "kissing_heart", "heart_eyes", "laughing", "stuck_out_tongue_winking_eye", "sweat_smile", "joy", "scream"]
    static let limit = EmojiMetrics.perLine * 4

    let defaults: UserDefaults

    func add(_ id: String) {
        var counts = counts
        counts[id, default: 0] += 1
        defaults.set(counts, forKey: Self.key)
        defaults.set(id, forKey: Self.lastKey)
    }

    /// The most chosen first; the one chosen last keeps a place though others were chosen more.
    func ids() -> [String] {
        let counts = counts
        var ids = counts.sorted { ($1.value, $0.key) < ($0.value, $1.key) }.map(\.key)
        guard ids.count > Self.limit else { return ids }
        ids = Array(ids.prefix(Self.limit))
        if let last = defaults.string(forKey: Self.lastKey), counts[last] != nil, !ids.contains(last) { ids[ids.count - 1] = last }
        return ids
    }

    private var counts: [String: Int] {
        if let counts = defaults.dictionary(forKey: Self.key) as? [String: Int], !counts.isEmpty { return counts }
        return Dictionary(uniqueKeysWithValues: Self.starters.enumerated().map { ($1, Self.starters.count - $0) })
    }
}
