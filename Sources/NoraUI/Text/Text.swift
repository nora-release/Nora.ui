import SwiftUI
import ThemeKit

/// What a `Text` is drawn as, as the element LobeHub UI's Text renders: a heading takes its size
/// and weight.
public enum TextElement: String, CaseIterable, Sendable {
    case div
    case p
    case h1
    case h2
    case h3
    case h4
    case h5
}

/// The meaning a `Text`'s colour gives it, as LobeHub UI's Text `type`.
public enum TextType: String, CaseIterable, Sendable {
    case secondary
    case success
    case warning
    case danger
    case info
}

/// How a `Text`'s weight is set, as LobeHub UI's `weight`.
public enum TextWeight: Sendable {
    case bold
    case bolder
    case value(Font.Weight)
}

/// How a `Text`'s letters are cased, as CSS's `text-transform`.
public enum TextTransform: String, CaseIterable, Sendable {
    case uppercase
    case lowercase
    case capitalize
}

/// What the tooltip of a cut-off `Text` says: `true` for its own words, or words of its own.
public struct TextTooltip: Sendable, ExpressibleByBooleanLiteral, ExpressibleByStringLiteral {
    let shows: Bool
    let title: String?

    public init(booleanLiteral value: Bool) {
        shows = value
        title = nil
    }

    public init(stringLiteral value: String) {
        shows = true
        title = value
    }
}

/// How a `Text` that does not fit is cut off with an ellipsis, as LobeHub UI's `ellipsis`: `true`
/// keeps one line, `rows` that many, and `tooltip` shows the whole on hover, only when it is cut
/// off with `tooltipWhenOverflow`.
public struct TextEllipsis: Sendable, ExpressibleByBooleanLiteral {
    public var isOn: Bool
    public var rows: Int
    public var tooltip: TextTooltip
    public var tooltipWhenOverflow: Bool

    public init(rows: Int = 1, tooltip: TextTooltip = false, tooltipWhenOverflow: Bool = false) {
        isOn = true
        self.rows = rows
        self.tooltip = tooltip
        self.tooltipWhenOverflow = tooltipWhenOverflow
    }

    public init(booleanLiteral value: Bool) {
        isOn = value
        rows = 1
        tooltip = false
        tooltipWhenOverflow = false
    }
}

/// Text in the theme's typography, as LobeHub UI's Text: a heading or paragraph with `as`, a
/// colour by its `type`, bold, italic, underlined, struck out, marked or set as code, cut off with
/// an ellipsis after a number of lines, and a shimmer sweeping it while work goes on. It takes a
/// string, or views whose text it styles alike.
public struct Text<Content: View>: View {
    private let content: Content
    private let words: String?
    private var style: TextStyle

    public init(
        _ words: String,
        as element: TextElement = .div,
        type: TextType? = nil,
        color: Color? = nil,
        fontSize: CGFloat? = nil,
        weight: TextWeight? = nil,
        strong: Bool = false,
        italic: Bool = false,
        underline: Bool = false,
        delete: Bool = false,
        mark: Bool = false,
        code: Bool = false,
        disabled: Bool = false,
        align: TextAlignment? = nil,
        ellipsis: TextEllipsis = false,
        lineClamp: Int? = nil,
        lineHeight: CGFloat? = nil,
        noWrap: Bool = false,
        textTransform: TextTransform? = nil,
        shiny: Bool = false,
        shinyDuration: Double = 1.5,
        shinyRestColor: Color? = nil
    ) where Content == SwiftUI.Text {
        content = SwiftUI.Text(verbatim: TextStyle.transform(words, textTransform))
        self.words = words
        style = TextStyle(
            element: element, type: type, color: color, fontSize: fontSize, weight: weight,
            strong: strong, italic: italic, underline: underline, delete: delete, mark: mark,
            code: code, disabled: disabled, align: align, ellipsis: ellipsis, lineClamp: lineClamp,
            lineHeight: lineHeight, noWrap: noWrap, textTransform: textTransform, shiny: shiny,
            shinyDuration: shinyDuration, shinyRestColor: shinyRestColor
        )
    }

    /// Styles the text of `content`, which may hold icons and other views beside it.
    public init(
        as element: TextElement = .div,
        type: TextType? = nil,
        color: Color? = nil,
        fontSize: CGFloat? = nil,
        weight: TextWeight? = nil,
        strong: Bool = false,
        italic: Bool = false,
        underline: Bool = false,
        delete: Bool = false,
        mark: Bool = false,
        code: Bool = false,
        disabled: Bool = false,
        align: TextAlignment? = nil,
        ellipsis: TextEllipsis = false,
        lineClamp: Int? = nil,
        lineHeight: CGFloat? = nil,
        noWrap: Bool = false,
        textTransform: TextTransform? = nil,
        shiny: Bool = false,
        shinyDuration: Double = 1.5,
        shinyRestColor: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        words = nil
        style = TextStyle(
            element: element, type: type, color: color, fontSize: fontSize, weight: weight,
            strong: strong, italic: italic, underline: underline, delete: delete, mark: mark,
            code: code, disabled: disabled, align: align, ellipsis: ellipsis, lineClamp: lineClamp,
            lineHeight: lineHeight, noWrap: noWrap, textTransform: textTransform, shiny: shiny,
            shinyDuration: shinyDuration, shinyRestColor: shinyRestColor
        )
    }

    public var body: some View {
        TextBody(content: content, words: words, style: style)
    }
}

/// Everything a `Text` was asked to look like, and what it comes to.
struct TextStyle {
    var element: TextElement
    var type: TextType?
    var color: Color?
    var fontSize: CGFloat?
    var weight: TextWeight?
    var strong: Bool
    var italic: Bool
    var underline: Bool
    var delete: Bool
    var mark: Bool
    var code: Bool
    var disabled: Bool
    var align: TextAlignment?
    var ellipsis: TextEllipsis
    var lineClamp: Int?
    var lineHeight: CGFloat?
    var noWrap: Bool
    var textTransform: TextTransform?
    var shiny: Bool
    var shinyDuration: Double
    var shinyRestColor: Color?

    /// The body text's size, LobeHub UI's `fontSize` token.
    static let baseSize: CGFloat = 14

    /// The size a heading scales the body text by, and the line height headings keep.
    var headingScale: CGFloat? {
        switch element {
        case .h1: 2.5
        case .h2: 2
        case .h3: 1.5
        case .h4: 1.25
        case .h5: 1
        case .div, .p: nil
        }
    }

    var size: CGFloat { fontSize ?? Self.baseSize * (headingScale ?? 1) }

    var fontWeight: Font.Weight? {
        switch weight {
        case .bold: return .bold
        case .bolder: return .heavy
        case let .value(value): return value
        case nil: return strong || headingScale != nil ? .bold : nil
        }
    }

    var font: Font {
        .app(size: size, weight: fontWeight, design: code ? .monospaced : nil)
    }

    var foreground: Color {
        if mark { return .inkBlack }
        if disabled { return Color.themed { $0.content.disabledText } }
        if let color { return color }
        return switch type {
        case .secondary: .textSecondary
        case .success: Color.themed { $0.status.success }
        case .warning: Color.themed { $0.status.warning }
        case .danger: Color.themed { $0.status.error }
        case .info: Color.themed { $0.hue.blue }
        case nil: .textPrimary
        }
    }

    /// How many lines it keeps, if it is cut off.
    var lineLimit: Int? {
        if ellipsis.isOn { return max(ellipsis.rows, 1) }
        if let lineClamp { return lineClamp }
        return noWrap ? 1 : nil
    }

    /// The room between lines a CSS line height leaves, beyond the font's own.
    var lineSpacing: CGFloat {
        let height = lineHeight ?? (headingScale != nil ? 1.25 : nil)
        guard let height else { return 0 }
        return max((height - 1.2) * size, 0)
    }

    static func transform(_ words: String, _ transform: TextTransform?) -> String {
        switch transform {
        case .uppercase: words.uppercased()
        case .lowercase: words.lowercased()
        case .capitalize: words.capitalized
        case nil: words
        }
    }

    var textCase: SwiftUI.Text.Case? {
        switch textTransform {
        case .uppercase: .uppercase
        case .lowercase: .lowercase
        case .capitalize, nil: nil
        }
    }
}

private struct TextBody<Content: View>: View {
    let content: Content
    let words: String?
    let style: TextStyle

    @State private var cutOff = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        shining
            .background {
                if style.mark {
                    Rectangle().fill(.hueYellow)
                }
            }
            .modifier(TextOverflowWatch(isOn: watchesOverflow, lineLimit: style.lineLimit, cutOff: $cutOff) { styled(style.foreground) })
            .modifier(TextBlockAlignment(align: style.align))
            .modifier(TextEllipsisTooltip(title: tooltipTitle))
    }

    /// The text dimmed to rest with a light sweeping across it, as LobeHub UI's `shiny`; still,
    /// in its own colour, when the system asks for less motion.
    @ViewBuilder private var shining: some View {
        if style.shiny, !reduceMotion {
            styled(style.shinyRestColor ?? style.foreground.opacity(0.28))
                .overlay {
                    TextShine(color: style.foreground, duration: style.shinyDuration)
                        .mask { styled(.black) }
                        .allowsHitTesting(false)
                }
        } else {
            styled(style.foreground)
        }
    }

    private func styled(_ color: Color) -> some View {
        content
            .font(style.font)
            .foregroundStyle(color)
            .bold(style.fontWeight == .bold && style.weight == nil)
            .italic(style.italic)
            .underline(style.underline)
            .strikethrough(style.delete)
            .textCase(style.textCase)
            .lineLimit(style.lineLimit)
            .truncationMode(.tail)
            .lineSpacing(style.lineSpacing)
            .multilineTextAlignment(style.align ?? .leading)
            .fixedSize(horizontal: style.noWrap && !style.ellipsis.isOn, vertical: false)
    }

    private var watchesOverflow: Bool {
        style.ellipsis.isOn && style.ellipsis.tooltip.shows && style.ellipsis.tooltipWhenOverflow
    }

    private var tooltipTitle: String? {
        guard style.ellipsis.isOn, style.ellipsis.tooltip.shows else { return nil }
        if style.ellipsis.tooltipWhenOverflow, !cutOff { return nil }
        return style.ellipsis.tooltip.title ?? words
    }
}

/// Takes the whole width with an alignment, as a block of text aligned in CSS does.
private struct TextBlockAlignment: ViewModifier {
    let align: TextAlignment?

    func body(content: Content) -> some View {
        if let align {
            let alignment: Alignment = switch align {
            case .leading: .leading
            case .center: .center
            case .trailing: .trailing
            }
            content.frame(maxWidth: .infinity, alignment: alignment)
        } else {
            content
        }
    }
}

private struct TextEllipsisTooltip: ViewModifier {
    let title: String?

    func body(content: Content) -> some View {
        if let title {
            content.tooltip(title)
        } else {
            content
        }
    }
}

/// Tells whether the text is cut off, by measuring it again without its line limit.
private struct TextOverflowWatch<Full: View>: ViewModifier {
    let isOn: Bool
    let lineLimit: Int?
    @Binding var cutOff: Bool
    @ViewBuilder let full: () -> Full

    @State private var shown: CGSize = .zero
    @State private var whole: CGSize = .zero

    func body(content: Content) -> some View {
        if isOn {
            content
                .onGeometryChange(for: CGSize.self, of: \.size) { shown = $0; update() }
                .background {
                    full()
                        .lineLimit(nil)
                        .fixedSize(horizontal: lineLimit == 1, vertical: true)
                        .frame(width: lineLimit == 1 ? nil : shown.width)
                        .hidden()
                        .onGeometryChange(for: CGSize.self, of: \.size) { whole = $0; update() }
                }
        } else {
            content
        }
    }

    private func update() {
        let over = lineLimit == 1 ? whole.width > shown.width + 0.5 : whole.height > shown.height + 0.5
        if over != cutOff { cutOff = over }
    }
}

/// The band of light that sweeps across shining text, once every `duration` seconds.
private struct TextShine: View {
    let color: Color
    let duration: Double

    var body: some View {
        TimelineView(.animation) { context in
            let cycle = max(duration, 0.1)
            let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle) / cycle
            GeometryReader { proxy in
                let width = proxy.size.width
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.25),
                        .init(color: color, location: 0.5),
                        .init(color: .clear, location: 0.75),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: width * 2)
                .offset(x: width - phase * width * 2)
            }
        }
    }
}
