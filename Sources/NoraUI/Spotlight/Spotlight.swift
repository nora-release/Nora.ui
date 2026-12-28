import SwiftUI
import ThemeKit

// After LobeHub UI's Spotlight (MIT, see LICENSE).

extension View {
    /// Lights a circle under the pointer while it is over the view, as LobeHub UI's Spotlight does.
    /// - Parameters:
    ///   - isOn: Whether there is a light.
    ///   - size: How far it reaches from the pointer.
    ///   - cornerRadius: The corners of the view it stays within.
    public func spotlight(_ isOn: Bool = true, size: CGFloat = 64, cornerRadius: CGFloat = 8) -> some View {
        modifier(Spotlight(isOn: isOn, size: size, cornerRadius: cornerRadius))
    }
}

private struct Spotlight: ViewModifier {
    let isOn: Bool
    let size: CGFloat
    let cornerRadius: CGFloat

    @State private var pointer = SpotlightPointer()

    func body(content: Content) -> some View {
        content
            .overlay {
                if isOn { SpotlightGlow(pointer: pointer, size: size, cornerRadius: cornerRadius) }
            }
            .onContinuousHover { phase in
                guard isOn else { return }
                switch phase {
                case let .active(location):
                    pointer.location = location
                    if !pointer.isInside { pointer.isInside = true }
                case .ended:
                    pointer.isInside = false
                }
            }
    }
}

/// Where the pointer is, apart from the view it lights, which is not drawn again as it moves.
@MainActor
@Observable
final class SpotlightPointer {
    var location = CGPoint.zero
    var isInside = false
}

struct SpotlightGlow: View {
    let pointer: SpotlightPointer
    let size: CGFloat
    let cornerRadius: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(RadialGradient(
                    colors: colors,
                    center: UnitPoint(
                        x: pointer.location.x / max(proxy.size.width, 1), y: pointer.location.y / max(proxy.size.height, 1)
                    ),
                    startRadius: 0, endRadius: max(size, 1)
                ))
        }
        .opacity(pointer.isInside ? 0.1 : 0)
        .animation(.easeOut(duration: 0.2), value: pointer.isInside)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Light in the text's colour on a dark surface; on a light one, a shade everywhere else.
    private var colors: [Color] {
        colorScheme == .dark ? [.textPrimary, .textPrimary.opacity(0)] : [.inkWhite, .textQuaternary]
    }
}
