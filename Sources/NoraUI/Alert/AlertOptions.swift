import Hugeicons
import SwiftUI
import ThemeKit

/// An Alert's semantic tone. It colours only the icon and a faint wash; the text stays neutral.
public enum AlertType: String, CaseIterable, Sendable {
    case success
    case info
    case warning
    case error
    /// A neutral notice.
    case secondary

    /// LobeHub UI's `--lobe-alert-accent`.
    var accent: Color {
        switch self {
        case .success: .themed { $0.status.success }
        case .info: .hueBlue
        case .warning: .themed { $0.status.warning }
        case .error: .themed { $0.status.error }
        case .secondary: .textSecondary
        }
    }

    /// How much of the accent the soft surface mixes into the container colour.
    var washOpacity: Double {
        self == .secondary ? 0.04 : 0.05
    }

    /// How much of the accent the soft surface's hairline takes.
    var borderOpacity: Double {
        self == .secondary ? 0.12 : 0.14
    }

    var icon: Hugeicon {
        switch self {
        case .success: .checkmarkCircle02
        case .info: .informationCircle
        case .warning, .secondary: .alert02
        case .error: .cancelCircle
        }
    }
}

/// How an Alert's surface is drawn.
public enum AlertVariant: String, CaseIterable, Sendable {
    /// A faint wash of the tone, under a hairline of it.
    case soft
    /// A neutral hairline, no wash.
    case outlined
    /// No surface: the icon and text alone.
    case plain
    /// A neutral wash that fades to the right, the icon in a tile, room for an action.
    case callout
}

/// LobeHub UI's action config: a small button with a label.
public struct AlertAction: View {
    let label: String
    let disabled: Bool
    let onClick: () -> Void

    public init(_ label: String, disabled: Bool = false, onClick: @escaping () -> Void = {}) {
        self.label = label
        self.disabled = disabled
        self.onClick = onClick
    }

    public var body: some View {
        Button(size: .small, disabled: disabled, action: onClick) {
            SwiftUI.Text(label)
        }
    }
}
