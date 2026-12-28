import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Empty (MIT, see LICENSE).

public enum EmptyType: String, CaseIterable, Sendable {
    /// The picture over the words, in the middle.
    case `default`
    /// A larger one for a whole page, the picture beside the words.
    case page
}

public enum EmptyVariant: String, CaseIterable, Sendable {
    case `default`
    /// In a dashed frame, which can be a button.
    case dashed
}

/// Says that there is nothing to show, with a picture, a title, a line of explanation and what to
/// do about it.
public struct Empty<Actions: View, Cover: View>: View {
    private let title: String?
    private let description: String?
    private let icon: Hugeicon?
    private let iconColor: Color?
    private let iconSize: CGFloat?
    private let emoji: String?
    private let imageSize: CGFloat
    private let type: EmptyType
    private let variant: EmptyVariant
    private let align: HorizontalAlignment?
    private let actions: Actions
    private let image: Cover
    private let onClick: (() -> Void)?

    @State private var isHovered = false

    /// - Parameters:
    ///   - icon: Over the words. A dashed one that can be clicked has a plus without it.
    ///   - iconSize: 32 points without it, 20 in a dashed frame, 36 for a page.
    ///   - emoji: In place of the icon.
    ///   - imageSize: The emoji's size.
    ///   - align: Where the words stand: the middle without it, the start for a page.
    ///   - actions: Under the words, such as a primary button.
    ///   - image: A picture of your own, in place of the icon and the emoji.
    ///   - onClick: Makes a dashed frame a button.
    public init(
        _ title: String? = nil,
        description: String? = nil,
        icon: Hugeicon? = nil,
        iconColor: Color? = nil,
        iconSize: CGFloat? = nil,
        emoji: String? = nil,
        imageSize: CGFloat = 48,
        type: EmptyType = .default,
        variant: EmptyVariant = .default,
        align: HorizontalAlignment? = nil,
        @ViewBuilder actions: () -> Actions = { EmptyView() },
        @ViewBuilder image: () -> Cover = { EmptyView() },
        onClick: (() -> Void)? = nil
    ) {
        self.title = title
        self.description = description
        self.icon = icon
        self.iconColor = iconColor
        self.iconSize = iconSize
        self.emoji = emoji
        self.imageSize = imageSize
        self.type = type
        self.variant = variant
        self.align = align
        self.actions = actions()
        self.image = image()
        self.onClick = onClick
    }

    public var body: some View {
        if type == .page {
            page
        } else if isDashed, let onClick {
            SwiftUI.Button(action: onClick) { framed.contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .onHover { inside in
                    isHovered = inside
                    if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                }
        } else {
            framed
        }
    }

    private var isDashed: Bool { variant == .dashed }
    private var alignment: HorizontalAlignment { align ?? (type == .page ? .leading : .center) }
    private var textAlignment: TextAlignment {
        switch alignment {
        case .center: .center
        case .trailing: .trailing
        default: .leading
        }
    }

    private var page: some View {
        HStack(alignment: alignment == .center ? .center : .top, spacing: 20) {
            cover
            VStack(alignment: .leading, spacing: 0) {
                if let title {
                    text(title, size: 18, weight: .semibold, color: .textPrimary).padding(.bottom, 4)
                }
                if let description { text(description, size: 13, color: .textTertiary).frame(maxWidth: 420, alignment: .leading) }
                if hasActions { HStack(spacing: 8) { actions }.padding(.top, 14) }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var framed: some View {
        let stack = VStack(alignment: alignment, spacing: 4) {
            cover
            if let title {
                text(title, size: 14, weight: .medium, color: .textPrimary).padding(.top, isDashed ? 6 : 8)
            }
            if let description { text(description, size: 13, color: .textTertiary).frame(maxWidth: 270, alignment: Alignment(horizontal: alignment, vertical: .center)) }
            if hasActions { HStack(spacing: 8) { actions }.padding(.top, 8) }
        }
        .padding(.vertical, isDashed ? 24 : 16)
        .padding(.horizontal, isDashed ? 16 : 8)
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
        if isDashed { stack.background { frame } } else { stack }
    }

    private var frame: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let dash = StrokeStyle(lineWidth: 1, dash: [4, 3])
        return ZStack {
            shape.fill(Color.themed { $0.content.controlBackground }).opacity(isHovered ? 0.5 : 0)
            shape.strokeBorder(Color.themed { $0.content.border }, style: dash).opacity(isHovered ? 0 : 1)
            shape.strokeBorder(.textTertiary, style: dash).opacity(isHovered ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.15), value: isHovered)
    }

    private var hasActions: Bool { Actions.self != EmptyView.self }

    @ViewBuilder private var cover: some View {
        if Cover.self != EmptyView.self {
            image
        } else if let emoji {
            SwiftUI.Text(verbatim: emoji).font(.system(size: imageSize * 0.84)).frame(width: imageSize, height: imageSize)
                .accessibilityHidden(true)
        } else if let icon = icon ?? (isDashed && type == .default && onClick != nil ? .plusSign : nil) {
            let side = iconSize ?? (type == .page ? 36 : isDashed ? 20 : 32)
            Icon(
                icon, size: type == .page ? .custom(size: side, strokeWidth: 1) : .points(side),
                color: iconColor ?? (isDashed && type == .default ? .textTertiary : .textQuaternary)
            )
            .accessibilityHidden(true)
        }
    }

    private func text(_ words: String, size: CGFloat, weight: Font.Weight? = nil, color: Color) -> some View {
        SwiftUI.Text(verbatim: words)
            .font(.app(size: size, weight: weight))
            .foregroundStyle(color)
            .multilineTextAlignment(textAlignment)
            .fixedSize(horizontal: false, vertical: true)
    }
}
