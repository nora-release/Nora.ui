import AppKit
import Hugeicons
import SwiftUI

// After LobeHub UI's CopyButton (MIT, see LICENSE): an ActionIcon that copies
// its content to the clipboard and shows a check for two seconds, with ActionIcon's props.

/// An ActionIcon that copies text to the clipboard, then shows a check for two seconds.
public struct CopyButton: View {
    /// How long the check shows once the content is copied.
    static let copiedDuration: Duration = .seconds(2)

    let content: () -> String
    let icon: Hugeicon
    let title: String
    let variant: ActionIconVariant
    let size: ActionIconSize
    let active: Bool
    let disabled: Bool
    let glass: Bool
    let shadow: Bool
    let color: Color?
    let tooltipPlacement: TooltipPlacement?
    let onClick: (() -> Void)?

    @State private var copied = false
    @State private var reset: Task<Void, Never>?

    /// - Parameters:
    ///   - content: The text copied, read when the button is clicked.
    ///   - icon: The icon shown until the content is copied.
    ///   - title: The tooltip.
    ///   - glass: Draws the button on frosted glass.
    ///   - onClick: Called after the content is copied.
    ///   The rest are ActionIcon's.
    public init(
        content: @escaping () -> String,
        icon: Hugeicon = .copy01,
        title: String = "Copy",
        variant: ActionIconVariant = .borderless,
        size: ActionIconSize = .middle,
        active: Bool = false,
        disabled: Bool = false,
        glass: Bool = true,
        shadow: Bool = false,
        color: Color? = nil,
        tooltipPlacement: TooltipPlacement? = nil,
        onClick: (() -> Void)? = nil
    ) {
        self.content = content
        self.icon = icon
        self.title = title
        self.variant = variant
        self.size = size
        self.active = active
        self.disabled = disabled
        self.glass = glass
        self.shadow = shadow
        self.color = color
        self.tooltipPlacement = tooltipPlacement
        self.onClick = onClick
    }

    /// A CopyButton that copies `content`.
    public init(
        content: String,
        icon: Hugeicon = .copy01,
        title: String = "Copy",
        variant: ActionIconVariant = .borderless,
        size: ActionIconSize = .middle,
        active: Bool = false,
        disabled: Bool = false,
        glass: Bool = true,
        shadow: Bool = false,
        color: Color? = nil,
        tooltipPlacement: TooltipPlacement? = nil,
        onClick: (() -> Void)? = nil
    ) {
        self.init(
            content: { content }, icon: icon, title: title, variant: variant, size: size, active: active,
            disabled: disabled, glass: glass, shadow: shadow, color: color, tooltipPlacement: tooltipPlacement,
            onClick: onClick
        )
    }

    public var body: some View {
        ActionIcon(
            icon: copied ? .tick02 : icon,
            title: title,
            variant: variant,
            size: size,
            active: active || copied,
            disabled: disabled,
            glass: glass,
            shadow: shadow,
            color: color,
            tooltipPlacement: tooltipPlacement,
            action: copy
        )
        .onDisappear { reset?.cancel() }
    }

    private func copy() {
        Self.write(content())
        copied = true
        reset?.cancel()
        reset = Task { @MainActor in
            try? await Task.sleep(for: Self.copiedDuration)
            guard !Task.isCancelled else { return }
            copied = false
        }
        onClick?()
    }

    static func write(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
