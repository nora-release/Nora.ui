import SwiftUI

public enum CheckboxShape: String, CaseIterable, Sendable {
    case square, circle
}

/// One choice of a `CheckboxGroup`.
public struct CheckboxGroupOption: Identifiable, Hashable, Sendable {
    public var value: String
    public var label: String
    /// A second, muted line under the label.
    public var description: String?
    public var disabled: Bool

    public var id: String { value }

    public init(value: String, label: String? = nil, description: String? = nil, disabled: Bool = false) {
        self.value = value
        self.label = label ?? value
        self.description = description
        self.disabled = disabled
    }
}

extension CheckboxGroupOption: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.init(value: value)
    }
}

/// A checkbox's box and mark sizes, after LobeHub UI's Checkbox.
enum CheckboxMetrics {
    static let size: CGFloat = 16

    nonisolated static func radius(size: CGFloat, shape: CheckboxShape) -> CGFloat {
        if shape == .circle { return size / 2 }
        return size == Self.size ? 4 : max(4, (size / 4).rounded())
    }

    /// The tick or minus is drawn at three quarters of the box, two thirds in a circle.
    nonisolated static func mark(size: CGFloat, shape: CheckboxShape) -> CGFloat {
        size * (shape == .circle ? 0.66 : 0.75)
    }

    /// The gap to the label: 8, or half a custom size, rounded down.
    nonisolated static func gap(size: CGFloat) -> CGFloat {
        size == Self.size ? 8 : (size / 2).rounded(.down)
    }

    /// The group's selection after `value` is turned on or off, kept in the options' order.
    nonisolated static func toggled(_ selection: [String], value: String, on: Bool, order: [String]) -> [String] {
        var set = Set(selection)
        if on { set.insert(value) } else { set.remove(value) }
        let ordered = order.filter(set.contains)
        let others = selection.filter { set.contains($0) && !order.contains($0) }
        return ordered + others
    }
}
