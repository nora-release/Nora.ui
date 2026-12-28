import CoreGraphics

/// The sizes a Markdown document is set in, as LobeHub UI's Typography names them.
public struct MarkdownTypography: Hashable, Sendable {
    /// What marks an item of an unordered list.
    public enum ListMarker: Hashable, Sendable {
        case dash
        /// A disc, then a circle and a square in the lists inside it.
        case disc
    }

    /// The size of the body text, which the rest is measured by.
    public var fontSize: CGFloat
    /// How much larger headings are than the body: 1 sets the first level at two and a half times it.
    public var headerMultiple: CGFloat
    /// The height of a line, in ems.
    public var lineHeight: CGFloat
    /// How much room there is between blocks; 1 leaves half an em around a paragraph.
    public var marginMultiple: CGFloat
    public var listMarker: ListMarker

    public init(fontSize: CGFloat, headerMultiple: CGFloat, lineHeight: CGFloat, marginMultiple: CGFloat, listMarker: ListMarker) {
        self.fontSize = max(1, fontSize)
        self.headerMultiple = max(0, headerMultiple)
        self.lineHeight = max(1, lineHeight)
        self.marginMultiple = max(0, marginMultiple)
        self.listMarker = listMarker
    }

    /// A page to read.
    public static let document = Self(fontSize: 16, headerMultiple: 1, lineHeight: 1.8, marginMultiple: 2, listMarker: .dash)
    /// A message in a conversation, set closer.
    public static let chat = Self.chat(fontSize: 14)

    public static func chat(fontSize: CGFloat) -> Self {
        Self(fontSize: fontSize, headerMultiple: 0.25, lineHeight: 1.6, marginMultiple: 1, listMarker: .disc)
    }

    func headingScale(level: Int) -> CGFloat {
        let steps: [CGFloat] = [1.5, 1, 0.5, 0.25, 0, 0]
        return 1 + steps[min(max(level, 1), steps.count) - 1] * headerMultiple
    }
}
