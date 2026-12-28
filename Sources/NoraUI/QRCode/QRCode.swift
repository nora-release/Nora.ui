import SwiftUI
import ThemeKit

// After LobeHub UI's QRCode (MIT, see LICENSE).

public enum QRCodeStatus: String, CaseIterable, Sendable {
    case active
    /// Covered by a spinner.
    case loading
    /// Covered by "Expired", with a Refresh button when there is something to do for it.
    case expired
}

/// A QR code, dark on white in every theme so that phones can read it, with an icon in its middle
/// if it has one.
public struct QRCode<Icon: View>: View {
    private let value: String
    private let size: CGFloat
    private let errorLevel: QRCodeErrorLevel
    private let color: Color
    private let background: Color
    private let bordered: Bool
    private let status: QRCodeStatus
    private let onRefresh: (() -> Void)?
    private let icon: Icon

    /// - Parameters:
    ///   - value: What the code says; one too long for a code leaves it blank.
    ///   - size: The code's side, without the 16 points around it.
    ///   - errorLevel: How much of it can be lost; with an icon it is the highest.
    ///   - color: Of the dark squares.
    ///   - background: Of the rest. Keep the two far apart, the dark one dark.
    ///   - bordered: Draws a line around it.
    ///   - icon: In the middle, cut to a circle 22 % of the code across.
    ///   - onRefresh: Gives an expired code a Refresh button.
    public init(
        _ value: String,
        size: CGFloat = 160,
        errorLevel: QRCodeErrorLevel = .medium,
        color: Color = .inkBlack,
        background: Color = .inkWhite,
        bordered: Bool = true,
        status: QRCodeStatus = .active,
        @ViewBuilder icon: () -> Icon = { EmptyView() },
        // After the icon: before it, it would take an icon written as a trailing closure.
        onRefresh: (() -> Void)? = nil
    ) {
        self.value = value
        self.size = size
        self.errorLevel = errorLevel
        self.color = color
        self.background = background
        self.bordered = bordered
        self.status = status
        self.onRefresh = onRefresh
        self.icon = icon()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        QRCodeSquares(value: value, level: errorLevel, hole: hasIcon ? QRCodeMetrics.iconRatio : nil)
            .equatable()
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .accessibilityElement()
            .accessibilityLabel(value)
            .accessibilityAddTraits(.isImage)
            .overlay { if hasIcon { middle } }
            .padding(16)
            .background(shape.fill(background))
            .overlay { if status != .active { cover.clipShape(shape) } }
            .overlay {
                if bordered { shape.strokeBorder(Color.separatorLine, lineWidth: 1).allowsHitTesting(false) }
            }
    }

    private var hasIcon: Bool { Icon.self != EmptyView.self }

    private var middle: some View {
        let side = size * QRCodeMetrics.iconRatio
        return icon
            .frame(width: side, height: side)
            .clipShape(Circle())
            .background(Circle().fill(background).padding(-4))
    }

    private var cover: some View {
        VStack(spacing: 12) {
            if status == .loading {
                Spin { NoraUI.Icon(.loading03, size: .middle, color: .inkBlack.opacity(0.6), spin: true) }
            } else {
                SwiftUI.Text("Expired").font(.app(size: 17, weight: .semibold)).foregroundStyle(.inkBlack)
                if let onRefresh { refresh(onRefresh) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.inkWhite.opacity(0.95))
        .contentShape(Rectangle())
    }

    private func refresh(_ action: @escaping () -> Void) -> some View {
        SwiftUI.Button(action: action) {
            HStack(spacing: 6) {
                NoraUI.Icon(.refresh, size: .small, color: .inkWhite)
                SwiftUI.Text("Refresh").font(.app(size: 13, weight: .medium)).foregroundStyle(.inkWhite)
            }
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(Capsule().fill(.inkBlack))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { if $0 { NSCursor.pointingHand.push() } else { NSCursor.pop() } }
    }
}

enum QRCodeMetrics {
    /// How much of the code's side its icon takes.
    static let iconRatio: CGFloat = 0.22
}

/// The dark squares. Equatable, so that a code is worked out again only for another value.
private struct QRCodeSquares: View, Equatable {
    let value: String
    let level: QRCodeErrorLevel
    /// How much of the side the middle leaves out.
    let hole: CGFloat?

    var body: some View {
        if let matrix {
            QRCodeShape(
                bars: matrix.bars(hole: hole.map { QRCodeMatrix.hole(matrix.count, ratio: $0) } ?? 0), count: matrix.count
            )
            // Smoothed edges leave hairlines between squares that touch.
            .fill(style: FillStyle(antialiased: false))
        } else {
            Color.clear
        }
    }

    private var matrix: QRCodeMatrix? {
        // A long value may fit a code only at the level asked for.
        hole.flatMap { _ in QRCodeMatrix(value, level: .high) } ?? QRCodeMatrix(value, level: level)
    }
}

private struct QRCodeShape: Shape {
    let bars: [CGRect]
    let count: Int

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height) / CGFloat(count)
        return Path { path in
            path.addRects(bars, transform: CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: side, y: side))
        }
    }
}
