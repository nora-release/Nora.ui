import CoreGraphics
import Hugeicons

public enum ToggleGroupSize: String, CaseIterable, Sendable {
    case small
    case middle
}

public enum ToggleGroupVariant: String, CaseIterable, Sendable {
    /// Joined buttons in one border, a hairline between them.
    case outlined
    /// Buttons on their own, close together, for a toolbar.
    case borderless
    /// Pills in a filled track, each with its own card, so several can be on at once.
    case segmented
}

/// One button of a `ToggleGroup`; for text values, a string literal is a value that is its own label.
public struct ToggleGroupOption<Value: Hashable & Sendable>: Sendable {
    public var value: Value
    public var label: String?
    public var icon: Hugeicon?
    public var disabled: Bool
    /// What the button's tooltip says, and its name for assistive apps when it has no label.
    public var title: String?

    public init(value: Value, label: String? = nil, icon: Hugeicon? = nil, disabled: Bool = false, title: String? = nil) {
        self.value = value
        self.label = label
        self.icon = icon
        self.disabled = disabled
        self.title = title
    }
}

extension ToggleGroupOption: ExpressibleByUnicodeScalarLiteral, ExpressibleByExtendedGraphemeClusterLiteral, ExpressibleByStringLiteral
    where Value == String
{
    public init(stringLiteral value: String) {
        self.init(value: value, label: value)
    }
}

enum ToggleGroupLogic {
    /// The values on after a button is pressed. One of several: it alone, and pressing it again
    /// changes nothing. Any number: it turns on or off, the rest keeping the options' order.
    static func pressed<Value: Equatable>(_ value: Value, on: [Value], multiple: Bool, order: [Value]) -> [Value] {
        guard multiple else { return [value] }
        if on.contains(value) { return on.filter { $0 != value } }
        return order.filter { $0 == value || on.contains($0) }
    }
}

/// A button's measures, after LobeHub UI's ToggleGroup.
struct ToggleGroupMetrics {
    let height: CGFloat
    let paddingInline: CGFloat
    let fontSize: CGFloat

    init(size: ToggleGroupSize, variant: ToggleGroupVariant) {
        switch (variant, size) {
        case (.segmented, .middle): (height, paddingInline, fontSize) = (32, 12, 13)
        case (.segmented, .small): (height, paddingInline, fontSize) = (26, 10, 12)
        case (_, .middle): (height, paddingInline, fontSize) = (28, 8, 12)
        case (_, .small): (height, paddingInline, fontSize) = (24, 6, 12)
        }
    }
}
