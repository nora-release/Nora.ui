import CoreText
import SwiftUI
import ThemeKit

// After LobeHub UI's Badge (MIT, see LICENSE): a status dot with its text, or
// a count pill or dot anchored to the top-right corner of what it wraps. LobeHub UI leaves out
// antd's Ribbon, title and colour presets, and so does this.

/// A status dot with its text, or a count pill or dot on the corner of its content.
public struct Badge<Content: View>: View {
    let content: Content?
    let status: BadgeStatus?
    let text: String?
    let count: BadgeCount?
    let dot: Bool
    let overflowCount: Int
    let showZero: Bool
    let size: BadgeSize
    let color: Color?
    let textColor: Color?
    let offset: CGSize

    /// A count pill or dot anchored to the top-right corner of `content`.
    ///
    /// - Parameters:
    ///   - count: A number (hidden at 0 unless `showZero`, capped at `overflowCount` with a `+`) or text.
    ///   - dot: Shows a small dot in place of the count.
    ///   - overflowCount: The largest number shown before it is capped.
    ///   - showZero: Shows the pill when the count is 0.
    ///   - size: The pill's height: default 18 points, small 14, mini 12 for an icon, growing away from it.
    ///   - color: The pill's colour in place of the error red.
    ///   - textColor: The label's colour in place of white, for a pill white cannot be read on.
    ///   - offset: Nudges the pill by this many points.
    public init(
        count: BadgeCount? = nil,
        dot: Bool = false,
        overflowCount: Int = 99,
        showZero: Bool = false,
        size: BadgeSize = .default,
        color: Color? = nil,
        textColor: Color? = nil,
        offset: CGSize = .zero,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        status = nil
        text = nil
        self.count = count
        self.dot = dot
        self.overflowCount = overflowCount
        self.showZero = showZero
        self.size = size
        self.color = color
        self.textColor = textColor
        self.offset = offset
    }

    /// The pill's label, nil for a dot, or no pill at all.
    var pill: String?? {
        if dot { return .some(nil) }
        guard let label = count?.label(overflowCount: overflowCount, showZero: showZero) else { return nil }
        return .some(label)
    }

    var isStatus: Bool {
        content == nil && (status != nil || text != nil)
    }

    public var body: some View {
        if isStatus {
            BadgeStatusView(status: status ?? .default, text: text, color: color)
        } else if let content {
            content.overlay(alignment: .topTrailing) {
                // SwiftUI drops the guides of a view inside an `if`, so they are the stack's.
                ZStack {
                    if let pill {
                        BadgePill(label: pill, size: size, color: color, textColor: textColor)
                    }
                }
                .alignmentGuide(.top) { $0.height / 2 }
                .alignmentGuide(.trailing) { size == .mini ? $0.height / 2 : $0.width / 2 }
                .offset(offset)
            }
        } else if let pill {
            BadgePill(label: pill, size: size, color: color, textColor: textColor)
                .offset(offset)
        }
    }
}

extension Badge where Content == EmptyView {
    /// A status dot with its text.
    ///
    /// - Parameters:
    ///   - status: The dot's colour: success, processing (which pulses), default, error or warning.
    ///   - text: The label beside the dot.
    ///   - color: The dot's colour in place of the status's.
    public init(status: BadgeStatus? = nil, text: String? = nil, color: Color? = nil) {
        content = nil
        self.status = status
        self.text = text
        count = nil
        dot = false
        overflowCount = 99
        showZero = false
        size = .default
        self.color = color
        textColor = nil
        offset = .zero
    }

    /// A count pill or dot on its own, inline.
    public init(
        count: BadgeCount? = nil,
        dot: Bool = false,
        overflowCount: Int = 99,
        showZero: Bool = false,
        size: BadgeSize = .default,
        color: Color? = nil,
        textColor: Color? = nil,
        offset: CGSize = .zero
    ) {
        content = nil
        status = nil
        text = nil
        self.count = count
        self.dot = dot
        self.overflowCount = overflowCount
        self.showZero = showZero
        self.size = size
        self.color = color
        self.textColor = textColor
        self.offset = offset
    }
}

/// The pill: tabular figures in the code font, white on red unless told otherwise, ringed in the container colour; a dot
/// when it has no label.
struct BadgePill: View {
    let label: String?
    let size: BadgeSize
    let color: Color?
    var textColor: Color?

    var body: some View {
        if let label {
            SwiftUI.Text(label)
                .font(Font(size.font))
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(.clear)
                .padding(.horizontal, size.padding)
                .frame(minWidth: size.height, minHeight: size.height, maxHeight: size.height)
                // The corner of a small icon offers less room than the label takes.
                .fixedSize()
                .overlay { CenteredLabel(label: label, font: size.font, color: textColor ?? .inkWhite) }
                .background(Capsule().fill(color ?? Color.themed { $0.status.error }))
                .background(Capsule().inset(by: -1.5).fill(Color.themed { $0.content.surface }))
        } else {
            Circle()
                .fill(color ?? Color.themed { $0.status.error })
                .frame(width: 8, height: 8)
        }
    }
}

/// Draws a label with the middle of its ink in the middle of the view. Laid-out text takes whole
/// pixels, which can leave it half a point off, and a pill this small shows it.
private struct CenteredLabel: View {
    let label: String
    let font: NSFont
    let color: Color

    var body: some View {
        Canvas { context, size in
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: label, attributes: [
                .font: font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): color.resolve(in: context.environment).cgColor,
            ]))
            let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
            context.withCGContext { context in
                // Between pixels when the middle is there.
                context.setAllowsFontSubpixelPositioning(true)
                context.setShouldSubpixelPositionFonts(true)
                context.setAllowsFontSubpixelQuantization(false)
                context.setShouldSubpixelQuantizeFonts(false)
                context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
                context.textPosition = CGPoint(x: size.width / 2 - ink.midX, y: (size.height + font.capHeight) / 2)
                CTLineDraw(line, context)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// A 6-point dot in the status's colour with the text beside it; processing sends a ring out from
/// the dot every 1.2 seconds.
struct BadgeStatusView: View {
    let status: BadgeStatus
    let text: String?
    let color: Color?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color ?? status.color)
                .frame(width: 6, height: 6)
                .overlay {
                    if status == .processing, !reduceMotion {
                        BadgePulse(color: color ?? status.color)
                    }
                }
            if let text {
                SwiftUI.Text(text)
                    .font(.app(size: 14))
                    .foregroundStyle(.textPrimary)
            }
        }
    }
}

/// A ring that grows to 2.4 times the dot and fades, again and again.
private struct BadgePulse: View {
    let color: Color

    var body: some View {
        PhaseAnimator([false, true]) { grown in
            Circle()
                .strokeBorder(color, lineWidth: 1)
                .padding(-1)
                .scaleEffect(grown ? 2.4 : 1)
                .opacity(grown ? 0 : 1)
        } animation: { grown in
            grown ? .easeOut(duration: 1.2) : nil
        }
    }
}
