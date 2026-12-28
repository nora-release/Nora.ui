import SwiftUI
import ThemeKit

/// Which way a `Divider` runs, as LobeHub UI's `DividerOrientation`.
public enum DividerOrientation: String, CaseIterable, Sendable {
    case horizontal
    case vertical
}

/// A thin line between content, as LobeHub UI's Divider: across its whole width, or upright and as
/// tall as a line of text, solid or dashed, with an optional label in its middle. It has no
/// margin of its own: pad it where room is wanted.
public struct Divider<Label: View>: View {
    private let orientation: DividerOrientation
    private let dashed: Bool
    private let label: Label?

    public init(orientation: DividerOrientation = .horizontal, dashed: Bool = false) where Label == EmptyView {
        self.orientation = orientation
        self.dashed = dashed
        label = nil
    }

    /// A horizontal line with `label` in its middle.
    public init(dashed: Bool = false, @ViewBuilder label: () -> Label) {
        orientation = .horizontal
        self.dashed = dashed
        self.label = label()
    }

    public var body: some View {
        if let label {
            HStack(spacing: DividerMetrics.labelGap) {
                line
                label
                    .font(.app(size: 12))
                    .foregroundStyle(.textSecondary)
                    .fixedSize()
                line
            }
        } else {
            line
        }
    }

    private var line: some View {
        DividerLine(vertical: orientation == .vertical)
            .stroke(Color.themed { $0.content.border }, style: StrokeStyle(lineWidth: 1, dash: dashed ? [4, 3] : []))
            .frame(
                width: orientation == .vertical ? 1 : nil,
                height: orientation == .vertical ? DividerMetrics.verticalHeight : 1
            )
            .frame(maxWidth: orientation == .horizontal ? .infinity : nil)
    }
}

enum DividerMetrics {
    static let labelGap: CGFloat = 12
    /// One `em` of the 14pt body text it sits beside.
    static let verticalHeight: CGFloat = 14
}

/// A line through the middle of its frame, so a dash pattern follows it.
private struct DividerLine: Shape {
    let vertical: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if vertical {
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
        return path
    }
}
