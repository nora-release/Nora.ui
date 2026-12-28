import CoreGraphics

/// How a `RadioGroup` draws each choice, after LobeHub UI's optionVariant.
public enum RadioOptionVariant: String, CaseIterable, Sendable {
    /// A plain dot and label.
    case list
    /// A bordered pill round the dot and label.
    case pills
    /// A bordered card, with room for a description under the label.
    case cards
}

/// One choice of a `RadioGroup`; a string literal is a value that is its own label.
public struct RadioGroupOption: Identifiable, Hashable, Sendable, ExpressibleByStringLiteral {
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

    public init(stringLiteral value: String) {
        self.init(value: value)
    }
}

/// A radio's dot and spacing, after LobeHub UI's Radio.
enum RadioMetrics {
    static let size: CGFloat = 16

    /// The inner dot: 6 at the default size, three eighths of any other.
    nonisolated static func indicator(size: CGFloat) -> CGFloat {
        size == Self.size ? 6 : (size * 0.375).rounded()
    }

    /// Between the dot and its label: 8, half of a size of your own.
    nonisolated static func gap(size: CGFloat) -> CGFloat {
        size == Self.size ? 8 : (size / 2).rounded(.down)
    }

    /// Between choices: 12 in a list, 8 between pills or cards.
    nonisolated static func groupGap(_ variant: RadioOptionVariant) -> CGFloat {
        variant == .list ? 12 : 8
    }
}
