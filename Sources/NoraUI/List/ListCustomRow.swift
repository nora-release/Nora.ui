import SwiftUI
import ThemeKit

/// A row of a dense list, such as a panel's files, whose content is your own. It lights up as a
/// `ListRow` does, while the pointer is on it or a menu opened from it is up, and its actions
/// take their place after the content only then, or always with VoiceOver or Switch Control on.
public struct ListCustomRow<Content: View, Actions: View>: View {
    private let active: Bool
    private let indent: CGFloat
    private let height: CGFloat
    private let onClick: (() -> Void)?
    private let content: (Bool) -> Content
    private let actions: Actions

    @State private var isHovered = false
    @State private var popupIsOpen = false
    @State private var actionsWidth: CGFloat = 0
    @FocusState private var actionsFocused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.contextMenuIsOpen) private var contextMenuIsOpen
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled

    /// - Parameters:
    ///   - active: Whether the row is the one chosen.
    ///   - indent: How far the content is set in, for a row under another.
    ///   - height: The row's height.
    ///   - onClick: What choosing the row does; without it the row is not a button.
    ///   - content: What the row shows, told whether its actions show, so they may take the
    ///     place of a fact at its end.
    ///   - actions: Buttons after the content, which never choose the row.
    public init(
        active: Bool = false,
        indent: CGFloat = 0,
        height: CGFloat = 28,
        onClick: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Bool) -> Content,
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) {
        self.active = active
        self.indent = indent
        self.height = height
        self.onClick = onClick
        self.content = content
        self.actions = actions()
    }

    public var body: some View {
        HStack(spacing: 0) {
            if let onClick {
                SwiftUI.Button(action: onClick) { label }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(active ? .isSelected : [])
            } else {
                label
            }
            if showsActions {
                Color.clear.frame(width: max(0, actionsWidth), height: 1)
            }
        }
        .frame(height: height)
        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(fill))
        .overlay(alignment: .trailing) { actionButtons }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .onPreferenceChange(PopupIsOpen.self) { isOpen in
            MainActor.assumeIsolated { popupIsOpen = isOpen }
        }
        .animation(.easeOut(duration: 0.12), value: isLit)
    }

    @ViewBuilder private var actionButtons: some View {
        if Actions.self != EmptyView.self {
            HStack(spacing: 2) { actions }
                .focused($actionsFocused)
                .padding(.trailing, 4)
                .fixedSize()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { actionsWidth = $0 }
                .opacity(showsActions ? 1 : 0)
                .allowsHitTesting(showsActions)
                // Unseen ones are still there for what reads the screen, which has no pointer.
                .accessibilityHidden(false)
        }
    }

    private var label: some View {
        HStack(spacing: 8) { content(showsActions) }
            .padding(.leading, 8 + indent)
            .padding(.trailing, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
    }

    private var isLit: Bool { isEnabled && (isHovered || popupIsOpen || contextMenuIsOpen) }

    private var showsActions: Bool {
        guard Actions.self != EmptyView.self, isEnabled else { return false }
        return isHovered || popupIsOpen || actionsFocused || voiceOverEnabled || switchControlEnabled
    }

    private var fill: Color {
        if active { return Color.themed { $0.content.controlHover } }
        return Color.themed { $0.content.controlBackground }.opacity(isLit ? 1 : 0)
    }
}
