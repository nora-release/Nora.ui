import SwiftUI
import ThemeKit

/// The squares behind a colour that is seen through.
struct ColorChecker: View {
    var cell: CGFloat = 4

    var body: some View {
        Canvas { context, size in
            var squares = Path()
            for row in 0 ..< Int((size.height / cell).rounded(.up)) {
                for column in stride(from: row % 2, to: Int((size.width / cell).rounded(.up)), by: 2) {
                    squares.addRect(CGRect(x: CGFloat(column) * cell, y: CGFloat(row) * cell, width: cell, height: cell))
                }
            }
            context.fill(squares, with: .color(Color.themed { $0.content.controlHover }))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A piece of a colour over the squares, struck through when there is none.
struct ColorSwatch<S: InsettableShape>: View {
    let hex: String
    let shape: S

    var body: some View {
        ZStack {
            ColorChecker()
            if hex.isEmpty {
                Rectangle()
                    .fill(Color.themed { $0.status.error })
                    .frame(width: 1.5)
                    .padding(.vertical, -8)
                    .rotationEffect(.degrees(45))
            } else {
                HSVA(hex: hex).color
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1))
        .accessibilityHidden(true)
    }
}

/// The round handle on the colour area and the sliders, filled with the colour it is at.
struct ColorThumb: View {
    let color: Color
    var ringed = false

    static let size: CGFloat = 14

    var body: some View {
        Circle()
            .fill(color)
            .background(Circle().fill(Color.inkWhite))
            .overlay(Circle().strokeBorder(Color.inkWhite, lineWidth: 2))
            .overlay(Circle().inset(by: -1).strokeBorder(Color.inkBlack.opacity(0.18), lineWidth: 1))
            .overlay {
                Circle().inset(by: -3).strokeBorder(Color.themed { $0.content.primary }, lineWidth: 2).opacity(ringed ? 1 : 0)
            }
            .frame(width: Self.size, height: Self.size)
            .shadow(color: Color.inkBlack.opacity(0.3), radius: 2, y: 1)
    }
}
