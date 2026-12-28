import SwiftUI
import ThemeKit

/// Lets a checkbox's box or a radio's dot be reached with the Tab key, when the system lets
/// controls be: Space presses it, and a ring marks it while it has the keyboard.
struct ChoiceKeys: ViewModifier {
    let cornerRadius: CGFloat
    let disabled: Bool
    let press: () -> Void

    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius + 2, style: .continuous)
                    .strokeBorder(Color.themed { $0.content.primary }.opacity(focused ? 0.4 : 0), lineWidth: 2)
                    .padding(-3)
            }
            .focusable(!disabled, interactions: .activate)
            .focused($focused)
            .focusEffectDisabled()
            .onKeyPress(.space) {
                press()
                return .handled
            }
    }
}

/// A choice's name, with a muted line under it when it has one.
struct ChoiceLabel: View {
    let title: String
    let description: String?

    var body: some View {
        if let description {
            VStack(alignment: .leading, spacing: 0) {
                SwiftUI.Text(title)
                SwiftUI.Text(description)
                    .font(.app(size: 12.25))
                    .foregroundStyle(.textTertiary)
                    .lineSpacing(2)
            }
        } else {
            SwiftUI.Text(title)
        }
    }
}
