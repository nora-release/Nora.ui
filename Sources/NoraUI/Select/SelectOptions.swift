import SwiftUI

public enum SelectSize: String, CaseIterable, Sendable {
    case small
    case middle
    case large
}

/// How the trigger is drawn. Left out, it is `filled` in dark mode and `outlined` in light mode.
public enum SelectVariant: String, CaseIterable, Sendable {
    case borderless
    case filled
    case outlined
}

/// Where the popup opens: under the trigger, or with the selected option over the trigger.
public enum SelectBehaviorVariant: String, CaseIterable, Sendable {
    case `default`
    case itemAligned = "item-aligned"
}

/// How the popup marks the selected options.
public enum SelectIndicatorVariant: String, CaseIterable, Sendable {
    /// A check after each selected option.
    case check
    /// Selected options in bold, with no check.
    case bold
}

/// Several values at once: chosen from the options, or also typed in as tags.
public enum SelectMode: String, CaseIterable, Sendable {
    case multiple
    case tags
}

/// The popup's width: the trigger's (`true`), its options' (`false`), or a width in points.
public enum SelectPopupWidth: Equatable, Sendable, ExpressibleByBooleanLiteral, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    case matchSelect
    case fitOptions
    case fixed(CGFloat)

    public init(booleanLiteral value: Bool) {
        self = value ? .matchSelect : .fitOptions
    }

    public init(integerLiteral value: Int) {
        self = .fixed(CGFloat(value))
    }

    public init(floatLiteral value: Double) {
        self = .fixed(CGFloat(value))
    }
}

/// Which options a search keeps: every one whose text contains it (`true`), all of them
/// (`false`, when `onSearch` filters elsewhere), or those a function keeps.
public enum SelectFilterOption<Value: Hashable & Sendable>: ExpressibleByBooleanLiteral {
    case on
    case off
    case custom((String, SelectOption<Value>) -> Bool)

    public init(booleanLiteral value: Bool) {
        self = value ? .on : .off
    }

    func keeps(_ option: SelectOption<Value>, for search: String) -> Bool {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return true }
        switch self {
        case .on: return option.searchText.localizedCaseInsensitiveContains(query)
        case .off: return true
        case let .custom(keep): return keep(query, option)
        }
    }
}

/// One option: its value, the text it shows and is searched by, and whether it can be chosen.
public struct SelectOption<Value: Hashable & Sendable>: Identifiable {
    public var value: Value
    public var label: String
    /// Text for an option drawn with a view of its own: what the trigger shows and search reads.
    public var title: String?
    public var disabled: Bool
    var content: AnyView?

    public var id: Value { value }

    var searchText: String { title ?? label }

    public init(_ label: String, value: Value, title: String? = nil, disabled: Bool = false) {
        self.label = label
        self.value = value
        self.title = title
        self.disabled = disabled
        content = nil
    }

    /// An option drawn with its own view; `title` is the text the trigger shows and search reads.
    public init(value: Value, title: String, disabled: Bool = false, @ViewBuilder label: () -> some View) {
        self.label = title
        self.value = value
        self.title = title
        self.disabled = disabled
        content = AnyView(label())
    }
}

/// Options under a heading. A disabled group disables every option in it.
public struct SelectOptionGroup<Value: Hashable & Sendable> {
    public var label: String
    public var disabled: Bool
    public var options: [SelectOption<Value>]

    public init(_ label: String, disabled: Bool = false, options: [SelectOption<Value>]) {
        self.label = label
        self.disabled = disabled
        self.options = options
    }
}

/// An entry of `options`: an option, or a group of them.
public enum SelectOptionsItem<Value: Hashable & Sendable> {
    case option(SelectOption<Value>)
    case group(SelectOptionGroup<Value>)

    public static func option(_ label: String, value: Value, disabled: Bool = false) -> Self {
        .option(SelectOption(label, value: value, disabled: disabled))
    }

    public static func group(_ label: String, disabled: Bool = false, _ options: [SelectOption<Value>]) -> Self {
        .group(SelectOptionGroup(label, disabled: disabled, options: options))
    }
}

public typealias SelectOptions<Value: Hashable & Sendable> = [SelectOptionsItem<Value>]

/// What `optionRender` is told besides the option.
public struct SelectOptionRenderInfo: Sendable {
    public var index: Int
}

extension Array {
    /// Every option, groups opened, each disabled when its group is.
    func flattenedOptions<Value>() -> [SelectOption<Value>] where Element == SelectOptionsItem<Value> {
        flatMap { item -> [SelectOption<Value>] in
            switch item {
            case let .option(option):
                return [option]
            case let .group(group):
                return group.options.map { option in
                    var option = option
                    option.disabled = option.disabled || group.disabled
                    return option
                }
            }
        }
    }
}
