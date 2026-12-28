import Observation
import SwiftUI

/// A row of the popup's list.
enum SelectRow<Value: Hashable & Sendable>: Identifiable {
    case groupLabel(String, isFirst: Bool)
    case option(SelectOption<Value>, index: Int)

    /// An option's row is known by its value, so the list can scroll to a value.
    var id: AnyHashable {
        switch self {
        case let .groupLabel(label, _): AnyHashable("group:\(label)")
        case let .option(option, _): AnyHashable(option.value)
        }
    }

    var height: CGFloat {
        switch self {
        case let .groupLabel(_, isFirst): isFirst ? SelectMetrics.firstGroupLabelHeight : SelectMetrics.groupLabelHeight
        case .option: SelectMetrics.optionHeight
        }
    }
}

enum SelectMetrics {
    static let optionHeight: CGFloat = 32
    static let groupLabelHeight: CGFloat = 26
    static let firstGroupLabelHeight: CGFloat = 22
    static let popupPadding: CGFloat = 4
    static let searchHeight: CGFloat = 37
    static let emptyHeight: CGFloat = 32
    static let gap: CGFloat = 4
}

/// Typed tags: the text before the last separator, split at every separator, and what follows it.
enum SelectTags {
    static func split(_ text: String, separators: [String]) -> (tags: [String], rest: String)? {
        let ends = separators.compactMap { text.range(of: $0, options: .backwards) }
        guard let last = ends.max(by: { $0.lowerBound < $1.lowerBound }) else { return nil }
        var tags = [String(text[..<last.lowerBound])]
        for separator in separators {
            tags = tags.flatMap { $0.components(separatedBy: separator) }
        }
        tags = tags.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return (tags, String(text[last.upperBound...]))
    }
}

/// What the trigger and its popup share while a select is used: whether it is open, the search,
/// the highlighted option, and what choosing one does.
@MainActor @Observable
final class SelectModel<Value: Hashable & Sendable> {
    var isOpen = false
    var search = ""
    var highlighted: Value?
    /// The option the arrow keys moved to, which the list scrolls to; the pointer moves only `highlighted`.
    var keyboardTarget: Value?
    var selected: [Value] = []

    var options: SelectOptions<Value> = []
    var filter: SelectFilterOption<Value> = .on
    var indicator = SelectIndicatorVariant.check
    var searchInPopup = false
    var isMultiple = false
    /// Typed text becomes a tag: Return with nothing typed, or nothing matched, is left to the field.
    var isTags = false
    var optionRender: ((SelectOption<Value>, SelectOptionRenderInfo) -> AnyView)?

    @ObservationIgnored var choose: (Value) -> Void = { _ in }
    @ObservationIgnored var searchChanged: (String) -> Void = { _ in }

    /// The rows the popup lists for the current search: groups keep only the options it keeps,
    /// and a group left with none is gone.
    var rows: [SelectRow<Value>] {
        var rows: [SelectRow<Value>] = []
        var index = 0
        var isFirst = true
        for item in options {
            switch item {
            case let .option(option):
                guard filter.keeps(option, for: search) else { continue }
                rows.append(.option(option, index: index))
                index += 1
            case let .group(group):
                let kept = group.options.filter { filter.keeps($0, for: search) }
                guard !kept.isEmpty else { continue }
                rows.append(.groupLabel(group.label, isFirst: isFirst))
                for option in kept {
                    var option = option
                    option.disabled = option.disabled || group.disabled
                    rows.append(.option(option, index: index))
                    index += 1
                }
            }
            isFirst = false
        }
        return rows
    }

    var choosable: [Value] {
        rows.compactMap { row in
            guard case let .option(option, _) = row, !option.disabled else { return nil }
            return option.value
        }
    }

    func isSelected(_ value: Value) -> Bool {
        selected.contains(value)
    }

    /// Highlights the selected option, else the first that can be chosen.
    func resetHighlight() {
        let choosable = choosable
        highlighted = selected.first { choosable.contains($0) } ?? choosable.first
    }

    func moveHighlight(by step: Int) {
        let choosable = choosable
        guard !choosable.isEmpty else { return }
        guard let highlighted, let index = choosable.firstIndex(of: highlighted) else {
            self.highlighted = step > 0 ? choosable.first : choosable.last
            keyboardTarget = self.highlighted
            return
        }
        self.highlighted = choosable[(index + step + choosable.count) % choosable.count]
        keyboardTarget = self.highlighted
    }

    /// Where the row of `value` starts in the list, and how tall the list is in all.
    func offset(of value: Value?) -> (row: CGFloat, total: CGFloat) {
        var y = SelectMetrics.popupPadding + (searchInPopup ? SelectMetrics.gap : 0)
        var found: CGFloat?
        let rows = rows
        for row in rows {
            if case let .option(option, _) = row, option.value == value { found = y }
            y += row.height
        }
        if rows.isEmpty { y += SelectMetrics.emptyHeight }
        return (found ?? SelectMetrics.popupPadding, y + SelectMetrics.popupPadding)
    }
}
