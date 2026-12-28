import Hugeicons
import SwiftUI

public enum SegmentedSize: String, CaseIterable, Sendable {
    case small
    case middle
    case large

    var height: CGFloat {
        switch self {
        case .small: 26
        case .middle: 32
        case .large: 36
        }
    }

    var paddingInline: CGFloat {
        switch self {
        case .small: 10
        case .middle: 12
        case .large: 16
        }
    }

    var fontSize: CGFloat {
        switch self {
        case .small: 12
        case .middle: 13
        case .large: 14
        }
    }
}

public enum SegmentedVariant: String, CaseIterable, Sendable {
    /// A filled track with a raised card that slides between the options.
    case filled
    /// A bordered track with a tinted card.
    case outlined
}

/// One choice of a `Segmented`; for text values, a string literal is a value that is its own label.
public struct SegmentedOption<Value: Hashable & Sendable>: Sendable {
    public var value: Value
    public var label: String?
    public var icon: Hugeicon?
    public var disabled: Bool
    /// What the option's tooltip says.
    public var title: String?

    public init(value: Value, label: String? = nil, icon: Hugeicon? = nil, disabled: Bool = false, title: String? = nil) {
        self.value = value
        self.label = label
        self.icon = icon
        self.disabled = disabled
        self.title = title
    }
}

extension SegmentedOption: ExpressibleByUnicodeScalarLiteral, ExpressibleByExtendedGraphemeClusterLiteral, ExpressibleByStringLiteral
    where Value == String
{
    public init(stringLiteral value: String) {
        self.init(value: value, label: value)
    }
}

/// Measures of your own for a segmented control's parts; what is nil keeps its size's measure.
/// The indicator follows the options.
public struct SegmentedStyles: Hashable, Sendable {
    /// Between the track's edge and the options, its border included.
    public var rootPadding: CGFloat?
    public var rootRadius: CGFloat?
    public var itemHeight: CGFloat?
    public var itemPaddingInline: CGFloat?
    public var itemFontSize: CGFloat?
    /// The options' and the indicator's corners.
    public var itemRadius: CGFloat?

    public init(
        rootPadding: CGFloat? = nil,
        rootRadius: CGFloat? = nil,
        itemHeight: CGFloat? = nil,
        itemPaddingInline: CGFloat? = nil,
        itemFontSize: CGFloat? = nil,
        itemRadius: CGFloat? = nil
    ) {
        self.rootPadding = rootPadding
        self.rootRadius = rootRadius
        self.itemHeight = itemHeight
        self.itemPaddingInline = itemPaddingInline
        self.itemFontSize = itemFontSize
        self.itemRadius = itemRadius
    }
}

/// An item as its root sees it: what it stands for, and whether it can be chosen.
struct SegmentedEntry: Equatable {
    var value: AnyHashable
    var disabled: Bool
}

enum SegmentedLogic {
    /// The choosable value `step` from the current one, wrapping round; from none, the first or last.
    static func step(from current: AnyHashable?, by step: Int, in entries: [SegmentedEntry]) -> AnyHashable? {
        ButtonGroupLogic.step(from: current, by: step, in: entries.filter { !$0.disabled }.map(\.value))
    }
}
