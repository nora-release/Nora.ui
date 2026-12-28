import SwiftUI
import ThemeKit

/// A tag's colour, as LobeHub UI's `color`: a preset hue, a status colour, or any colour.
public enum TagColor: Hashable, Sendable {
    case red, volcano, orange, gold, yellow, lime, green, cyan, blue, geekblue, purple, magenta, gray
    case success, warning, error, info, processing
    /// Any colour, as LobeHub UI's hex strings: drawn as it is, not as a tint.
    case custom(Color)

    /// The thirteen preset hues, in LobeHub UI's order.
    public static let presets: [TagColor] = [
        .red, .volcano, .orange, .gold, .yellow, .lime, .green, .cyan, .blue, .geekblue, .purple, .magenta, .gray,
    ]

    /// The status colours.
    public static let system: [TagColor] = [.success, .warning, .error, .info, .processing]

    /// The name LobeHub UI gives it; empty for a custom colour.
    public var name: String {
        switch self {
        case .red: "red"
        case .volcano: "volcano"
        case .orange: "orange"
        case .gold: "gold"
        case .yellow: "yellow"
        case .lime: "lime"
        case .green: "green"
        case .cyan: "cyan"
        case .blue: "blue"
        case .geekblue: "geekblue"
        case .purple: "purple"
        case .magenta: "magenta"
        case .gray: "gray"
        case .success: "success"
        case .warning: "warning"
        case .error: "error"
        case .info: "info"
        case .processing: "processing"
        case .custom: ""
        }
    }

    /// The theme's colour for a preset or status; nil for a custom colour.
    var tone: Color? {
        switch self {
        case .red: .hueRed
        case .volcano: .hueVolcano
        case .orange: .hueOrange
        case .gold: .hueGold
        case .yellow: .hueYellow
        case .lime: .hueLime
        case .green: .hueGreen
        case .cyan: .hueCyan
        case .blue: .hueBlue
        case .geekblue: .hueGeekblue
        case .purple: .huePurple
        case .magenta: .hueMagenta
        case .gray: .hueGray
        case .success: .themed { $0.status.success }
        case .warning: .themed { $0.status.warning }
        case .error: .themed { $0.status.error }
        case .info, .processing: .hueBlue
        case .custom: nil
        }
    }
}

public enum TagVariant: String, CaseIterable, Sendable {
    /// A tinted background.
    case filled
    /// A coloured border.
    case outlined
    /// The text alone.
    case borderless
    /// The colour itself, under text that reads on it.
    case solid
}

public enum TagSize: String, CaseIterable, Sendable {
    case small, middle, large

    var height: CGFloat {
        switch self {
        case .small: 20
        case .middle: 22
        case .large: 28
        }
    }

    var radius: CGFloat {
        self == .large ? 6 : 3
    }

    func paddingInline(_ shape: TagShape) -> CGFloat {
        switch (self, shape) {
        case (.small, .normal): 4
        case (.middle, .normal): 8
        case (.large, .normal): 12
        case (.small, .round): 8
        case (.middle, .round): 10
        case (.large, .round): 14
        }
    }
}

public enum TagShape: String, CaseIterable, Sendable {
    case normal, round
}

/// Which text reads on a solid colour, as LobeHub UI's `safeReadableColor`: dark text on a colour
/// whose OKLab lightness is above 0.62, light text otherwise.
enum TagReadable {
    /// Ink that reads on `color` as the environment resolves it.
    static func text(on color: Color, in environment: EnvironmentValues) -> Color {
        let resolved = color.resolve(in: environment)
        let dark = wantsDarkText(
            linearRed: Double(resolved.linearRed),
            green: Double(resolved.linearGreen),
            blue: Double(resolved.linearBlue)
        )
        return dark ? .inkBlack : .inkWhite
    }

    nonisolated static func wantsDarkText(linearRed red: Double, green: Double, blue: Double) -> Bool {
        let long = cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue)
        let medium = cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue)
        let short = cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue)
        let lightness = 0.2104542553 * long + 0.7936177850 * medium - 0.0040720468 * short
        return lightness > 0.62
    }
}
