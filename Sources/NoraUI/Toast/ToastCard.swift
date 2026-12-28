import Hugeicons
import SwiftUI
import ThemeKit

/// One toast: its icon, title and close button, description and actions, on the elevated surface.
struct ToastCard: View {
    let options: ToastOptions
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Icon(options.icon ?? options.type.icon, size: 18, color: options.type.color, spin: options.type == .loading)
                .frame(height: 21)
            VStack(alignment: .leading, spacing: 0) {
                if let title = options.title {
                    titleRow(title, font: .app(size: 14, weight: .medium), color: .textPrimary)
                    if let description = options.description {
                        text(description, color: .textSecondary)
                            .padding(.top, 4)
                    }
                } else if let description = options.description {
                    titleRow(description, font: .app(size: 13), color: .textPrimary)
                }
                if !options.actions.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(options.actions.indices, id: \.self) { index in
                            ToastActionButton(action: options.actions[index])
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, 8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.themed { $0.window.toastBackground })
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1)
        )
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.12), radius: 12, y: 6)
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.04), radius: 2, y: 1)
    }

    private func titleRow(_ string: String, font: Font, color: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            SwiftUI.Text(string)
                .font(font)
                .foregroundStyle(color)
                .lineSpacing(font == .app(size: 13) ? 6 : 7)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if options.showsCloseButton {
                ToastCloseButton(action: onClose)
            }
        }
    }

    private func text(_ string: String, color: Color) -> some View {
        SwiftUI.Text(string)
            .font(.app(size: 13))
            .foregroundStyle(color)
            .lineSpacing(6)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The 20-point close button in a toast's first row.
private struct ToastCloseButton: View {
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(.cancel01, size: 14, color: hovered ? .textPrimary : .textSecondary)
                .frame(width: 20, height: 20)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }.opacity(hovered ? 1 : 0))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.2), value: hovered)
        .accessibilityLabel("Close")
    }
}

/// A toast's action: 28 points tall, its label 12 points, coloured by its variant.
private struct ToastActionButton: View {
    let action: ToastAction

    var body: some View {
        SwiftUI.Button(action.label, action: action.onClick)
            .buttonStyle(ToastActionStyle(variant: action.variant))
    }
}

private struct ToastActionStyle: ButtonStyle {
    let variant: ToastActionVariant

    func makeBody(configuration: Configuration) -> some View {
        ToastActionBody(variant: variant, label: configuration.label, pressed: configuration.isPressed)
    }
}

private struct ToastActionBody<Label: View>: View {
    let variant: ToastActionVariant
    let label: Label
    let pressed: Bool
    @State private var hovered = false

    private enum State { case rest, hover, press }

    private var state: State {
        pressed ? .press : hovered ? .hover : .rest
    }

    var body: some View {
        let colors = colors
        label
            .font(.app(size: 12, weight: .medium))
            .lineLimit(1)
            .foregroundStyle(colors.ink)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(colors.fill))
            .overlay {
                if let border = colors.border {
                    RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(border, lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
            .onHover { hovered = $0 }
            .animation(.easeOut(duration: 0.2), value: state)
    }

    private func pick<T>(_ rest: T, _ hover: T, _ press: T) -> T {
        switch state {
        case .rest: rest
        case .hover: hover
        case .press: press
        }
    }

    private var colors: (fill: Color, ink: Color, border: Color?) {
        let primary = Color.themed { $0.content.primary }
        let primaryActive = Color.themed { $0.content.primaryActive }
        switch variant {
        case .primary:
            return (pick(primary, .themed { $0.content.primaryHover }, primaryActive), .themed { $0.content.primaryText }, nil)
        case .secondary:
            return (pick(.themed { $0.content.controlHover }, .themed { $0.content.controlBackground }, .themed { $0.content.controlActive }), .textPrimary, nil)
        case .text:
            return (pick(.themed { $0.content.controlBackground }.opacity(0), .themed { $0.content.controlBackground }, .themed { $0.content.controlHover }), primary, nil)
        case .danger:
            let error = Color.themed { $0.status.error }
            return (pick(error, error.opacity(0.88), .themed { $0.status.errorActive }), .themed { $0.window.background }, nil)
        case .ghost:
            return (.clear, pick(.textPrimary, primary, primaryActive), pick(.themed { $0.content.border }, primary, primaryActive))
        }
    }
}
