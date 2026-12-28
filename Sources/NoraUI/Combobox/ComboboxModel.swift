import Observation
import SwiftUI

/// One choice of a combobox; a string literal is both its value and its label.
public struct ComboboxOption: Identifiable, ExpressibleByStringLiteral {
    public var value: String
    /// What it says, and what the search matches besides its value.
    public var label: String
    /// More text the search matches, such as a country code.
    public var keywords: String?
    public var disabled: Bool
    var content: AnyView?

    public var id: String { value }

    public init(_ value: String, label: String? = nil, keywords: String? = nil, disabled: Bool = false) {
        self.value = value
        self.label = label ?? value
        self.keywords = keywords
        self.disabled = disabled
    }

    /// A choice drawn with a view of its own; `label` is what the search matches.
    public init(
        _ value: String, label: String, keywords: String? = nil, disabled: Bool = false, @ViewBuilder content: () -> some View
    ) {
        self.init(value, label: label, keywords: keywords, disabled: disabled)
        self.content = AnyView(content())
    }

    public init(stringLiteral value: String) {
        self.init(value)
    }

    /// What it says and whether it can be picked, to tell when the choices change.
    var text: [String] { [value, label, keywords ?? "", disabled ? "disabled" : ""] }

    func matches(_ needle: String) -> Bool {
        [label, value, keywords ?? ""].contains { Self.fold($0).contains(needle) }
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }
}

/// Words of your own for a combobox.
public struct ComboboxTexts: Hashable, Sendable {
    /// The search field's placeholder.
    public var search: String
    /// Shown when nothing matches the search.
    public var empty: String

    public init(search: String = "Search", empty: String = "No match found") {
        self.search = search
        self.empty = empty
    }
}

/// What the trigger and its popup share: the choices, the search and the choice the keys are on.
@MainActor
@Observable
final class ComboboxModel {
    var options: [ComboboxOption] = []
    var texts = ComboboxTexts()
    var current: String?
    var width: CGFloat = 0
    var active: String?
    /// The choice the arrow keys moved to, which the list scrolls to; the pointer moves only `active`.
    var keyboardTarget: String?
    var query = "" {
        didSet { if query != oldValue { activateFirst() } }
    }

    @ObservationIgnored private var pointer = CGPoint.zero
    @ObservationIgnored var pick: (ComboboxOption) -> Void = { _ in }

    /// The choices that hold what was typed.
    var visible: [ComboboxOption] {
        let needle = ComboboxOption.fold(query.trimmingCharacters(in: .whitespaces))
        return needle.isEmpty ? options : options.filter { $0.matches(needle) }
    }

    /// The first choice is the one Return picks, whenever the list opens or is searched.
    func activateFirst() {
        active = visible.first { !$0.disabled }?.value
        keyboardTarget = active
    }

    func move(by step: Int) {
        let values = visible.filter { !$0.disabled }.map(\.value)
        guard !values.isEmpty else { return }
        let index = active.flatMap(values.firstIndex).map { ($0 + step + values.count) % values.count }
        active = values[index ?? (step > 0 ? 0 : values.count - 1)]
        keyboardTarget = active
    }

    /// The keys start from the first choice, wherever the pointer rests as the list opens.
    func open(at pointer: CGPoint) {
        self.pointer = pointer
        query = ""
        activateFirst()
    }

    /// The pointer is on a choice. Only moving it there counts, not the list scrolling under it.
    func pointed(at option: ComboboxOption, pointer: CGPoint) {
        guard pointer != self.pointer else { return }
        self.pointer = pointer
        if !option.disabled, active != option.value { active = option.value }
    }

    /// The most room the card takes, whatever is searched for.
    var room: CGSize {
        let list = max(ComboboxMetrics.listHeight(rows: options.count), ComboboxMetrics.empty)
        return CGSize(width: width, height: list + ComboboxMetrics.search + ComboboxMetrics.padding * 3)
    }

    func pickActive() {
        guard let option = visible.first(where: { $0.value == active }), !option.disabled else { return }
        pick(option)
    }

    /// Takes a key pressed while the list is open, and says whether it was the list's.
    func handleKey(_ code: UInt16) -> Bool {
        switch code {
        case 125: move(by: 1)
        case 126: move(by: -1)
        case 36, 76: pickActive()
        default: return false
        }
        return true
    }
}
