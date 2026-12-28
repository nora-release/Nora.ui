import Foundation
import Observation

/// One suggestion: the text it puts in the field, what the list shows, and whether it can be picked.
public struct AutoCompleteOption: Hashable, Sendable, ExpressibleByStringLiteral {
    public var value: String
    public var label: String?
    public var disabled: Bool

    public init(_ value: String, label: String? = nil, disabled: Bool = false) {
        self.value = value
        self.label = label
        self.disabled = disabled
    }

    public init(stringLiteral value: String) {
        self.init(value)
    }

    var title: String { label ?? value }
}

/// What the field and its popup share: the typed text, the suggestions that match it, and which
/// one the arrow keys are on.
@MainActor @Observable
final class AutoCompleteModel {
    var options: [AutoCompleteOption] = []
    var query = ""
    var highlighted: Int?
    var emptyText: String?
    var pick: (AutoCompleteOption) -> Void = { _ in }

    /// The suggestions whose value or label holds the typed text, ignoring case and accents, as
    /// Base UI's Autocomplete filters; all of them while nothing is typed.
    var matches: [AutoCompleteOption] {
        Self.filter(options, by: query)
    }

    /// Whether the popup has anything to show: a match, or the empty text.
    var hasContent: Bool {
        !matches.isEmpty || emptyText != nil
    }

    static func filter(_ options: [AutoCompleteOption], by query: String) -> [AutoCompleteOption] {
        let typed = query.trimmingCharacters(in: .whitespaces)
        guard !typed.isEmpty else { return options }
        let fold: (String) -> String = { $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }
        let needle = fold(typed)
        return options.filter { fold($0.value).contains(needle) || fold($0.title).contains(needle) }
    }

    /// Moves to the next match that can be picked, wrapping round; from nothing, to the first or last.
    func move(by step: Int) {
        let list = matches
        let enabled = list.indices.filter { !list[$0].disabled }
        guard !enabled.isEmpty else {
            highlighted = nil
            return
        }
        guard let current = highlighted, let at = enabled.firstIndex(of: current) else {
            highlighted = step > 0 ? enabled.first : enabled.last
            return
        }
        highlighted = enabled[(at + step + enabled.count) % enabled.count]
    }

    /// Picks the highlighted match; false when none is.
    func pickHighlighted() -> Bool {
        let list = matches
        guard let index = highlighted, list.indices.contains(index), !list[index].disabled else { return false }
        pick(list[index])
        return true
    }

    /// The popup's height for what it shows now.
    var popupHeight: CGFloat {
        let rows = matches.isEmpty ? 1 : matches.count
        return min(CGFloat(rows) * AutoCompleteMetrics.row + AutoCompleteMetrics.padding * 2, AutoCompleteMetrics.maxHeight)
    }
}

enum AutoCompleteMetrics {
    static let row: CGFloat = 32
    static let padding: CGFloat = 4
    static let gap: CGFloat = 4
    static let maxHeight: CGFloat = 320
}
