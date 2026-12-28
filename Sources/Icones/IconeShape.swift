import SwiftUI

/// An icone as a SwiftUI shape, scaled to fit and centred in its frame. Stroke a line icone with
/// `noraIconStroke`; fill a solid one (`…Fill`) with `fill`.
public struct IconeShape: Shape {
    public let icone: Icone

    public init(_ icone: Icone) {
        self.icone = icone
    }

    public nonisolated func path(in rect: CGRect) -> Path {
        icone.path(in: rect)
    }
}

extension Icone {
    /// This icone's outline, scaled to fit and centred in `rect`.
    public nonisolated func path(in rect: CGRect) -> Path {
        SVGPath.combinedPath(paths, in: rect)
    }
}

extension Shape {
    /// The stroke Nora's line icons share: round caps and joins, 1.5 pt at 24 pt.
    public func noraIconStroke(_ style: some ShapeStyle = .primary, lineWidth: CGFloat = 1.5) -> some View {
        stroke(style, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
    }
}
