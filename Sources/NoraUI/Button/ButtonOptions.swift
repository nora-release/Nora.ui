import Foundation

/// How a button looks. The names follow shadcn/ui, as LobeHub UI's do; `outline` is the default.
public enum ButtonVariant: String, CaseIterable, Sendable {
    /// Filled with the primary colour: the one main action.
    case primary
    /// A neutral fill.
    case secondary
    /// A container surface with a border.
    case outline
    /// `outline` with a dashed border.
    case dashed
    /// No fill or border at rest; a hover wash marks the hit area.
    case ghost
    /// Text only, with no surface or inline padding in any state, so it lines up with copy.
    case text
    /// Text in the link colour.
    case link
    /// Filled with the error colour, for an action that cannot be undone.
    case destructive
}

public enum ButtonShape: String, CaseIterable, Sendable {
    case `default`
    case circle
    case round
}

public enum ButtonSize: String, CaseIterable, Sendable {
    case small
    case middle
    case large
}

public enum ButtonIconPosition: String, CaseIterable, Sendable {
    case start
    case end
}

/// What decides a button's look: its variant, and whether it is red.
struct ButtonAppearance: Equatable {
    let variant: ButtonVariant
    let danger: Bool

    init(variant: ButtonVariant, danger: Bool) {
        self.variant = variant
        self.danger = danger || variant == .destructive
    }

    /// Filled with a solid colour, the primary or the error one.
    var isSolid: Bool {
        variant == .primary || variant == .destructive
    }

    /// Drawn without the size's inline padding, so the label lines up with copy.
    var isFlush: Bool {
        variant == .text || variant == .link
    }
}

extension ButtonSize {
    var height: CGFloat {
        switch self {
        case .small: 24
        case .middle: 32
        case .large: 40
        }
    }

    var paddingInline: CGFloat {
        switch self {
        case .small: 8
        case .middle: 14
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

    var cornerRadius: CGFloat {
        switch self {
        case .small, .middle: 6
        case .large: 8
        }
    }
}
