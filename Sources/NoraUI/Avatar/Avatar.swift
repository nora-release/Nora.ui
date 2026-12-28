import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// A person's or an agent's picture, emoji or name, after LobeHub UI's Avatar.
///
/// A string avatar that starts with `/`, `http` or `data:` is an image; one emoji is drawn with
/// the system's emoji font; any other text is a name, which makes a picture of its own, the same
/// each time, or is drawn as text. An image that does not load falls back to `title`.
public struct Avatar<Custom: View>: View {
    private let avatar: String?
    private let title: String?
    private let alt: String?
    private let size: CGFloat
    private let shape: AvatarShape
    private let background: Color?
    private let variant: AvatarVariant
    private let shadow: Bool
    private let bordered: Bool
    private let borderedColor: Color?
    private let loading: Bool
    private let sliceText: Bool
    private let fallbackVariant: AvatarFallbackVariant
    private let fallbackColors: [Color]
    private let emojiScaleWithBackground: Bool
    private let onClick: (() -> Void)?
    private let custom: Custom?
    var groupRing: Color?
    var groupBorder = false
    var countStyle = false

    @State private var imageFailed = false
    @Environment(\.self) private var environment
    @Environment(\.colorScheme) private var colorScheme

    public init(
        _ avatar: String? = nil,
        title: String? = nil,
        alt: String? = nil,
        size: CGFloat = 48,
        shape: AvatarShape = .square,
        background: Color? = nil,
        variant: AvatarVariant = .borderless,
        shadow: Bool = false,
        bordered: Bool = false,
        borderedColor: Color? = nil,
        loading: Bool = false,
        sliceText: Bool = true,
        fallbackVariant: AvatarFallbackVariant = .marble,
        fallbackColors: [Color] = [],
        emojiScaleWithBackground: Bool = true,
        onClick: (() -> Void)? = nil
    ) where Custom == EmptyView {
        self.avatar = avatar
        self.title = title
        self.alt = alt
        self.size = size
        self.shape = shape
        self.background = background
        self.variant = variant
        self.shadow = shadow
        self.bordered = bordered
        self.borderedColor = borderedColor
        self.loading = loading
        self.sliceText = sliceText
        self.fallbackVariant = fallbackVariant
        self.fallbackColors = fallbackColors
        self.emojiScaleWithBackground = emojiScaleWithBackground
        self.onClick = onClick
        custom = nil
    }

    /// An avatar that shows a view of its own, clipped to its shape.
    public init(
        title: String? = nil,
        size: CGFloat = 48,
        shape: AvatarShape = .square,
        variant: AvatarVariant = .borderless,
        shadow: Bool = false,
        bordered: Bool = false,
        borderedColor: Color? = nil,
        loading: Bool = false,
        onClick: (() -> Void)? = nil,
        @ViewBuilder content: () -> Custom
    ) {
        avatar = nil
        self.title = title
        alt = nil
        self.size = size
        self.shape = shape
        background = nil
        self.variant = variant
        self.shadow = shadow
        self.bordered = bordered
        self.borderedColor = borderedColor
        self.loading = loading
        sliceText = true
        fallbackVariant = .text
        fallbackColors = []
        emojiScaleWithBackground = true
        self.onClick = onClick
        custom = content()
    }

    public var body: some View {
        let radius = AvatarMetrics.radius(size: size, shape: shape)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        face(radius: groupBorder ? max(0, radius - 2) : radius)
            .padding(groupBorder ? 2 : 0)
            .background {
                // The border is the ground the face lies on: nothing of the neighbour under it shows
                // through, and no edge of the face shows past it.
                if groupBorder { shape.fill(Color.themed { $0.content.surface }) }
            }
            .overlay {
                if variant == .outlined, !groupBorder {
                    shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
                }
            }
            .background { rings(radius: radius) }
            .shadow(color: shadow ? Color.themed { $0.content.border } : .clear, radius: 1, y: 1)
            .shadow(color: shadow ? Color.themed { $0.label.separator } : .clear, radius: 3, y: 3)
            .contentShape(shape)
            .onTapGesture { onClick?() }
            .onHover { inside in
                guard onClick != nil else { return }
                if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
            }
            .accessibilityLabel(alt ?? title ?? "avatar")
            .onChange(of: avatar) { imageFailed = false }
    }

    /// What it shows on its fill, cut to its shape; in a group, inside the border.
    private func face(radius: CGFloat) -> some View {
        ZStack {
            fill
            content
            if loading {
                Color.inkBlack.opacity(0.45)
                Icon(.loading03, size: .points(size * 0.5), color: .inkWhite, spin: true)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    /// The width of what it shows: all of it, less a group's border.
    private var side: CGFloat { groupBorder ? max(0, size - 4) : size }

    // MARK: - What it shows

    private var showsImage: Bool {
        guard let avatar else { return false }
        return AvatarMetrics.isImage(avatar) && !imageFailed
    }

    private var emoji: String? {
        guard let avatar, !AvatarMetrics.isImage(avatar), AvatarMetrics.isEmoji(avatar) else { return nil }
        return avatar.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The name the text or initials come from: an image's title, else the string itself.
    private var name: String? {
        if let avatar, !AvatarMetrics.isImage(avatar) { return avatar }
        return title
    }

    private var initialsName: String? {
        guard fallbackVariant == .initials, custom == nil, emoji == nil, !showsImage else { return nil }
        return name ?? title ?? alt ?? ""
    }

    /// The name a picture is made from, when it shows one.
    private var pictureName: String? {
        guard fallbackVariant.isPicture, !countStyle, custom == nil, emoji == nil, !showsImage else { return nil }
        return AvatarSeed.name(title: title, alt: alt, avatar: avatar)
    }

    @ViewBuilder
    private var content: some View {
        if let custom {
            custom
        } else if showsImage, let avatar {
            AvatarImageView(source: avatar, size: side) { imageFailed = true }
        } else if let emoji {
            let side = AvatarMetrics.emojiSize(
                size: size,
                hasBackground: background != nil,
                scaleWithBackground: emojiScaleWithBackground
            )
            SwiftUI.Text(emoji).font(.system(size: side * 0.8))
        } else if let pictureName {
            AvatarPatternView(name: pictureName, variant: fallbackVariant, colors: fallbackColors)
        } else {
            SwiftUI.Text(label)
                .font(.app(size: countStyle ? size * 0.4 : size * 0.5, weight: .bold))
                .foregroundStyle(textColor)
                .lineLimit(1)
                .fixedSize()
                .frame(width: size, height: size)
        }
    }

    private var label: String {
        if let initialsName { return AvatarMetrics.initials(initialsName) }
        return AvatarMetrics.text(name ?? title, slice: sliceText && !countStyle)
    }

    // MARK: - Colours

    private var fill: Color {
        if countStyle { return .textPrimary }
        if let background { return background }
        if let initialsName {
            let tone = AvatarMetrics.initialsPalette(initialsName).tone ?? .hueBlue
            return tone.opacity(colorScheme == .dark ? 0.24 : 0.16)
        }
        if custom == nil, emoji == nil, !showsImage { return Color.themed { $0.content.border } }
        switch variant {
        case .borderless: return .clear
        case .filled: return Color.themed { $0.content.controlBackground }
        case .outlined: return Color.themed { $0.content.surface }
        }
    }

    private var textColor: Color {
        if countStyle { return Color.themed { $0.content.layoutBackground } }
        if let initialsName, background == nil {
            return AvatarMetrics.initialsPalette(initialsName).tone ?? .hueBlue
        }
        return TagReadable.text(on: background ?? Color.themed { $0.content.border }, in: environment)
    }

    @ViewBuilder
    private func rings(radius: CGFloat) -> some View {
        if bordered {
            RoundedRectangle(cornerRadius: radius + 4, style: .continuous)
                .fill(borderedColor ?? .textTertiary)
                .padding(-4)
            RoundedRectangle(cornerRadius: radius + 2, style: .continuous)
                .fill(Color.themed { $0.content.layoutBackground })
                .padding(-2)
        } else if let groupRing {
            RoundedRectangle(cornerRadius: radius + 2, style: .continuous)
                .fill(groupRing)
                .padding(-2)
        }
    }
}

/// An avatar's picture from a web address, a file path or a data URI; it reports a failure so the
/// avatar can fall back to its title.
private struct AvatarImageView: View {
    let source: String
    let size: CGFloat
    let onFailure: () -> Void

    var body: some View {
        if source.hasPrefix("http") {
            AsyncImage(url: URL(string: source)) { phase in
                switch phase {
                case let .success(image):
                    image.resizable().scaledToFill()
                case .failure:
                    Color.clear.onAppear(perform: onFailure)
                default:
                    Color.clear
                }
            }
            .frame(width: size, height: size)
        } else if let image = localImage {
            SwiftUI.Image(nsImage: image).resizable().scaledToFill().frame(width: size, height: size)
        } else {
            Color.clear.onAppear(perform: onFailure)
        }
    }

    private var localImage: NSImage? {
        if source.hasPrefix("data:") {
            guard let comma = source.firstIndex(of: ","),
                  let data = Data(base64Encoded: String(source[source.index(after: comma)...]))
            else { return nil }
            return NSImage(data: data)
        }
        return NSImage(contentsOfFile: source)
    }
}
