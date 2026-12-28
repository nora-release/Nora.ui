import CodeKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Progress (MIT, see LICENSE): a line, segmented, inset or
// circular indicator in its status's colour with the percent beside it. Like LobeHub UI, antd's
// steps, square caps, trail colour and gradients are left out.

/// Progress as a line with a label and caption, segments, an inset meter, or a ring.
public struct Progress: View {
    let percent: Double
    let type: ProgressType
    let variant: ProgressVariant
    let status: ProgressStatus
    let size: ProgressSize
    let label: String?
    let caption: String?
    let segments: Int
    let showInfo: Bool
    let showStatusIcon: Bool
    let strokeColor: Color?
    let strokeWidth: CGFloat?
    let format: ((Double) -> String)?

    /// - Parameters:
    ///   - percent: Progress from 0 to 100; values outside are clamped.
    ///   - type: A bar (`line`) or a ring (`circle`).
    ///   - variant: The shape of a line: line, segments or inset.
    ///   - status: The colour: normal, active (which shimmers), success or exception.
    ///   - size: Preset size, or points: the track height of a line, the diameter of a circle.
    ///   - label: Text above the bar, or beside the ring.
    ///   - caption: A muted line under the bar, or under the label beside the ring.
    ///   - segments: The number of cells of the segments variant.
    ///   - showInfo: Shows the percent, or what `format` makes of it.
    ///   - showStatusIcon: Shows a check on success and a cross on exception in place of the percent.
    ///   - strokeColor: The bar's colour in place of the status's.
    ///   - strokeWidth: A ring's thickness; set, the ring reaches the edge of its size.
    ///   - format: Makes the info text from the clamped percent.
    public init(
        percent: Double,
        type: ProgressType = .line,
        variant: ProgressVariant = .line,
        status: ProgressStatus = .normal,
        size: ProgressSize = .middle,
        label: String? = nil,
        caption: String? = nil,
        segments: Int = 20,
        showInfo: Bool = true,
        showStatusIcon: Bool = true,
        strokeColor: Color? = nil,
        strokeWidth: CGFloat? = nil,
        format: ((Double) -> String)? = nil
    ) {
        self.percent = ProgressMath.clamp(percent)
        self.type = type
        self.variant = variant
        self.status = status
        self.size = size
        self.label = label
        self.caption = caption
        self.segments = max(1, segments)
        self.showInfo = showInfo
        self.showStatusIcon = showStatusIcon
        self.strokeColor = strokeColor
        self.strokeWidth = strokeWidth
        self.format = format
    }

    /// LobeHub UI's colorFillTertiary, under the bar.
    static var track: Color {
        .themed { $0.content.controlBackground }
    }

    var fill: Color {
        strokeColor ?? status.color
    }

    var infoText: String {
        format?(percent) ?? ProgressMath.defaultFormat(percent)
    }

    public var body: some View {
        Group {
            switch (type, variant) {
            case (.circle, _): circle
            case (.line, .segments): row { segmentsTrack }
            case (.line, .inset): row { insetTrack }
            case (.line, .line): line
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label ?? "Progress")
        .accessibilityValue(infoText)
    }

    /// The check, the cross, or the text.
    @ViewBuilder private func info(fontSize: CGFloat, code: Bool, color: Color) -> some View {
        if showStatusIcon, status == .success {
            Icon(.tick02, size: 14, color: strokeColor ?? status.color)
        } else if showStatusIcon, status == .exception {
            Icon(.cancel01, size: 14, color: strokeColor ?? status.color)
        } else {
            SwiftUI.Text(infoText)
                .font(code ? Font(CodeFont.code(ofSize: fontSize)) : .app(size: fontSize))
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(color)
        }
    }

    // MARK: - Line

    private var line: some View {
        VStack(alignment: .leading, spacing: 6) {
            if label != nil || showInfo {
                HStack(spacing: 12) {
                    SwiftUI.Text(label ?? "")
                        .font(.app(size: 12))
                        .foregroundStyle(.textSecondary)
                    Spacer(minLength: 0)
                    if showInfo { info(fontSize: 12, code: true, color: .textPrimary) }
                }
                .frame(height: 20)
            }
            GeometryReader { proxy in
                Capsule()
                    .fill(fill)
                    .overlay { if status == .active { ProgressShimmer() } }
                    .clipShape(Capsule())
                    .frame(width: proxy.size.width * percent / 100)
            }
            .frame(height: size.lineHeight)
            .background(Capsule().fill(Self.track))
            .clipShape(Capsule())
            .animation(.easeInOut(duration: 0.3), value: percent)
            if let caption {
                SwiftUI.Text(caption)
                    .font(.app(size: 12))
                    .foregroundStyle(.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Segments and inset

    private func row(@ViewBuilder track: () -> some View) -> some View {
        HStack(spacing: 10) {
            track()
                .frame(height: size.blockHeight)
                .frame(maxWidth: .infinity)
            if showInfo {
                info(fontSize: 12, code: true, color: .textSecondary)
                    .frame(minWidth: 26, alignment: .trailing)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var segmentsTrack: some View {
        let filled = ProgressMath.filledSegments(segments, percent: percent)
        return HStack(spacing: 2) {
            ForEach(0 ..< segments, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(index < filled ? fill : Self.track)
            }
        }
    }

    private var insetTrack: some View {
        GeometryReader { proxy in
            let gap: CGFloat = 3
            let minimum = size.blockHeight
            let width = percent == 100 ? proxy.size.width : max(minimum, (proxy.size.width - gap) * percent / 100)
            HStack(spacing: gap) {
                if percent > 0 {
                    Capsule()
                        .fill(fill)
                        .overlay { if status == .active { ProgressShimmer() } }
                        .clipShape(Capsule())
                        .frame(width: width)
                }
                if percent < 100 {
                    Capsule().fill(Color.themed { $0.content.controlHover })
                }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: percent)
    }

    // MARK: - Circle

    private var circle: some View {
        let diameter = size.diameter
        let stroke = strokeWidth ?? size.defaultStroke
        let radius = ProgressMath.ringRadius(diameter: diameter, stroke: stroke, strokeGiven: strokeWidth != nil)
        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Self.track, lineWidth: stroke)
                    .frame(width: radius * 2, height: radius * 2)
                Circle()
                    .trim(from: 0, to: percent / 100)
                    .stroke(fill, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: radius * 2, height: radius * 2)
                    .animation(.easeInOut(duration: 0.3), value: percent)
                if showInfo, let fontSize = size.circleInfoFontSize {
                    info(fontSize: fontSize, code: false, color: .textPrimary)
                }
            }
            .frame(width: diameter, height: diameter)
            if label != nil || caption != nil {
                VStack(alignment: .leading, spacing: 2) {
                    if let label {
                        SwiftUI.Text(label).font(.app(size: 14)).foregroundStyle(.textPrimary)
                    }
                    if let caption {
                        SwiftUI.Text(caption).font(.app(size: 12)).foregroundStyle(.textTertiary)
                    }
                }
            }
        }
        .fixedSize()
    }
}

/// The active bar's shimmer: an 80-point band of white sweeping from before the bar's start to
/// 200 points in, every 1.2 seconds.
private struct ProgressShimmer: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var swept = false

    var body: some View {
        if !reduceMotion {
            LinearGradient(colors: [.clear, Color.inkWhite.opacity(0.35), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: 80)
                .offset(x: swept ? 200 : -80)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .onAppear {
                    withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) { swept = true }
                }
        }
    }
}
