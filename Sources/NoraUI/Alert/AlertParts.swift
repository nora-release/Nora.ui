import Hugeicons
import SwiftUI
import ThemeKit

/// An Alert's close button: a 32-point square whose icon darkens on hover over a faint fill.
struct AlertCloseButton: View {
    let icon: Hugeicon?
    let action: () -> Void

    @State private var hovered = false
    @State private var pressed = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(icon ?? .cancel01, size: 14, color: hovered ? .textPrimary : .textTertiary)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.themed { $0.content.controlBackground }.opacity(hovered ? 1 : 0))
                )
                .contentShape(Rectangle())
                .scaleEffect(pressed ? 0.96 : 1)
        }
        .buttonStyle(AlertPressStyle(pressed: $pressed))
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.16), value: hovered)
        .accessibilityLabel("Close alert")
    }
}

/// Reports whether the button is held, so the close button shrinks a little while pressed.
private struct AlertPressStyle: ButtonStyle {
    @Binding var pressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, new in pressed = new }
    }
}

/// The disclosure that folds an Alert's diagnostic detail: a hairline, a chevron and its label,
/// then the detail on the faintest fill.
struct AlertDetail<Content: View>: View {
    let label: String
    let plain: Bool
    let banner: Bool
    @Binding var expanded: Bool
    @ViewBuilder let content: Content

    @State private var hovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if expanded {
                content
                    .font(.app(size: 12))
                    .foregroundStyle(.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.themed { $0.content.controlBackground }.opacity(0.5))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    .padding(.horizontal, plain ? 0 : 12)
                    .padding(.bottom, 12)
            }
        }
    }

    private var header: some View {
        SwiftUI.Button { expanded.toggle() } label: {
            HStack(spacing: 6) {
                Icon(.arrowRight01, size: 14, color: .textTertiary)
                    .animation(.easeOut(duration: 0.16)) { $0.rotationEffect(.degrees(expanded ? 90 : 0)) }
                SwiftUI.Text(label)
                    .font(.app(size: 12, weight: .medium))
                    .foregroundStyle(hovered ? .textPrimary : .textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            .padding(.horizontal, plain ? 0 : 14)
            .background(Color.themed { $0.content.controlBackground }.opacity(hovered && !plain ? 0.5 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .overlay(alignment: .top) {
            Rectangle().fill(Color.themed { $0.content.border }).frame(height: 1)
        }
        .padding(.top, plain ? 6 : 0)
        .animation(.easeOut(duration: 0.16), value: hovered)
    }
}
