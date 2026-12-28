import Hugeicons
import SwiftUI
import ThemeKit

/// A toast's tone: its icon and that icon's colour.
public enum ToastType: String, CaseIterable, Sendable {
    case success
    case info
    case warning
    case error
    /// A spinning loader that stays until it is closed.
    case loading
    case `default`

    var icon: Hugeicon {
        switch self {
        case .default, .info: .informationCircle
        case .error: .cancelCircle
        case .loading: .loading03
        case .success: .checkmarkCircle02
        case .warning: .alert02
        }
    }

    var color: Color {
        switch self {
        case .default: .textPrimary
        case .error: .themed { $0.status.error }
        case .info: .hueBlue
        case .loading: .themed { $0.content.primary }
        case .success: .themed { $0.status.success }
        case .warning: .themed { $0.status.warning }
        }
    }
}

/// Where a stack of toasts sits in the window.
public enum ToastPosition: String, CaseIterable, Sendable {
    case top
    case topLeft = "top-left"
    case topRight = "top-right"
    case bottom
    case bottomLeft = "bottom-left"
    case bottomRight = "bottom-right"

    var isTop: Bool {
        self == .top || self == .topLeft || self == .topRight
    }

    var alignment: Alignment {
        switch self {
        case .top: .top
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        case .bottom: .bottom
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        }
    }
}

/// The way a toast may be swiped off.
public enum ToastSwipeDirection: String, CaseIterable, Sendable {
    case left
    case right
    case up
    case down
}

/// How a toast's action button is drawn.
public enum ToastActionVariant: String, CaseIterable, Sendable {
    case primary
    case secondary
    case text
    case danger
    case ghost
}

/// A button at the foot of a toast.
public struct ToastAction {
    public var label: String
    public var variant: ToastActionVariant
    public var onClick: () -> Void

    public init(_ label: String, variant: ToastActionVariant = .primary, onClick: @escaping () -> Void = {}) {
        self.label = label
        self.variant = variant
        self.onClick = onClick
    }
}

/// What a toast shows and how long it stays. A string makes a toast of only a description.
public struct ToastOptions: ExpressibleByStringInterpolation {
    /// The toast's title.
    public var title: String?
    /// The text under the title, or the toast's only line.
    public var description: String?
    /// Its tone.
    public var type: ToastType
    /// How long it stays; `.zero` keeps it until it is closed, nil takes the host's.
    public var duration: Duration?
    /// Whether it has a close button.
    public var closable: Bool
    /// Hides the close button, the toast still swiping off.
    public var hideCloseButton: Bool
    /// The icon in place of the type's.
    public var icon: Hugeicon?
    /// A stable id: showing it again refreshes the toast on screen instead of stacking another.
    public var id: String?
    /// Where it shows, in place of the host's position.
    public var placement: ToastPosition?
    /// Called when it starts to close.
    public var onClose: (() -> Void)?
    /// Called once it has gone.
    public var onRemove: (() -> Void)?
    /// Buttons at its foot.
    public var actions: [ToastAction]

    public init(
        title: String? = nil,
        description: String? = nil,
        type: ToastType = .default,
        duration: Duration? = nil,
        closable: Bool = true,
        hideCloseButton: Bool = false,
        icon: Hugeicon? = nil,
        id: String? = nil,
        placement: ToastPosition? = nil,
        onClose: (() -> Void)? = nil,
        onRemove: (() -> Void)? = nil,
        actions: [ToastAction] = []
    ) {
        self.title = title
        self.description = description
        self.type = type
        self.duration = duration
        self.closable = closable
        self.hideCloseButton = hideCloseButton
        self.icon = icon
        self.id = id
        self.placement = placement
        self.onClose = onClose
        self.onRemove = onRemove
        self.actions = actions
    }

    public init(stringLiteral value: String) {
        self.init(description: value)
    }

    var showsCloseButton: Bool {
        closable && !hideCloseButton
    }

    func with(type: ToastType) -> ToastOptions {
        var options = self
        options.type = type
        return options
    }
}

/// A toast on screen: its id, to close it or change what it says.
@MainActor
public struct ToastInstance {
    public let id: String
    let center: ToastCenter

    /// Closes the toast.
    public func close() {
        center.dismiss(id)
    }

    /// Shows these options in the toast in place of what it said.
    public func update(_ options: ToastOptions) {
        center.update(id, options)
    }
}
