import SwiftUI
import ThemeKit

/// A shape's fill that goes from the opaque surface colour to a translucent tint and back.
///
/// Animating one fill from an opaque colour to a translucent one mixes colour and alpha apart, so
/// halfway it is a half-opaque grey far from either end, which reads as a flash. Two layers that
/// fade past each other stay between the two.
///
/// `Color.clear` is black at no opacity, so a highlight that comes and goes flashes the same way
/// against an opaque tint: animate the tint's own `opacity` between 0 and 1 instead.
struct CrossfadeFill<S: Shape>: View {
    let shape: S
    let tint: Color
    let showsTint: Bool

    var body: some View {
        ZStack {
            shape.fill(Color.themed { $0.content.surface }).opacity(showsTint ? 0 : 1)
            shape.fill(tint).opacity(showsTint ? 1 : 0)
        }
    }
}
