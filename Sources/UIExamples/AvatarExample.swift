import SwiftUI
import ThemeKit
import NoraUI

/// Avatar, laid out as LobeHub UI documents it: the default and emoji demos, the playground, the
/// fallbacks, images, rings and loading, the groups, then the parameters.
struct AvatarExample: View {
    @State private var fallbackVariant = AvatarFallbackVariant.marble
    @State private var shape = AvatarShape.circle
    @State private var size: CGFloat = 64
    @State private var title = "Nora"
    @State private var following: String?

    var body: some View {
        ExamplePage(
            title: "Avatar",
            summary: "Avatar and AvatarGroup with emoji, image, generated and text fallbacks, and loading overlay support."
        ) {
            ExampleBlock(title: "Default", code: AvatarCode.basic) {
                HStack(spacing: 16) {
                    Avatar("Nora", size: 48)
                    Avatar("Chat", size: 48, shape: .circle)
                    Avatar(title: "Ada Lovelace", size: 40)
                    Avatar("Tiny", size: 20)
                    Avatar("Full Text", size: 64, shape: .circle, variant: .outlined, shadow: true)
                    Avatar("AI", size: 40, background: .hueBlue, fallbackVariant: .text)
                    Avatar("Nora", size: 48, shape: .circle, fallbackVariant: .text)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Emoji", code: AvatarCode.emoji) {
                HStack(spacing: 16) {
                    Avatar("😀", size: 48)
                    Avatar("🎉", size: 48)
                    Avatar("🚀", size: 64, background: Color.hueRed.opacity(0.15))
                    Avatar("🔥", size: 32, shape: .circle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Playground", code: AvatarCode.playground(
                fallbackVariant: fallbackVariant, shape: shape, size: size, title: title
            )) {
                ExampleControl(name: "fallbackVariant", values: AvatarFallbackVariant.allCases, value: $fallbackVariant)
                ExampleControl(name: "shape", values: AvatarShape.allCases, value: $shape)
                ExampleControl(name: "size", values: [16, 24, 32, 48, 64, 96, 128], label: { "\(Int($0))" }, value: $size)
                ExampleTextControl(name: "title", value: $title)
            } content: {
                Avatar(title: title, size: size, shape: shape, fallbackVariant: fallbackVariant)
                    .frame(maxWidth: .infinity, minHeight: 140)
            }
            ExampleBlock(
                title: "Generated Fallback",
                note: "With no image, emoji or custom view (a name, only a title, or an image that did not load), the avatar draws a boring-avatars picture made from title, then alt, then the avatar string, so the same name always has the same one. fallbackVariant picks its style; text draws the text in capitals instead, cut to two characters unless sliceText is off, and initials the first letters of the first and last word on a tint the name picks, unless background is set. The colours are the same in light and dark; fallbackColors sets others.",
                code: AvatarCode.fallback
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(AvatarFallbackVariant.allCases, id: \.self) { variant in
                        HStack(spacing: 16) {
                            NoraUI.Text(variant.rawValue, type: .secondary)
                                .frame(width: 64, alignment: .leading)
                            ForEach(Self.names, id: \.self) { name in
                                Avatar(title: name, size: 40, shape: .circle, fallbackVariant: variant)
                            }
                            ForEach(Self.names.prefix(2), id: \.self) { name in
                                Avatar(title: name, size: 40, fallbackVariant: variant)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Image with Fallback", code: AvatarCode.image) {
                HStack(spacing: 16) {
                    Avatar(Self.favicon, size: 48, shape: .circle)
                    Avatar("/this-image-does-not-exist.png", title: "LB", size: 48)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Bordered and Loading", code: AvatarCode.bordered) {
                HStack(spacing: 16) {
                    Avatar("B1", size: 48, bordered: true)
                    Avatar("B2", size: 48, shape: .circle, bordered: true, borderedColor: .hueBlue)
                    Avatar("B3", size: 48, bordered: true, loading: true)
                }
                .padding(4)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Group", code: AvatarCode.group) {
                AvatarGroup(items: Self.groupItems, max: 3, size: 44, shape: .circle)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(
                title: "Group with Rings",
                note: "Give an item a ringColor to draw a 2-point ring outside its separator border, for example the live cursor colour of a collaborator.",
                code: AvatarCode.ring
            ) {
                AvatarGroup(items: Self.ringItems, max: 3, size: 32, shape: .circle)
                    .padding(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(
                title: "Interactive Group",
                note: "With onClick, every item is a button, named by its label, which is also its tooltip. pressed announces the active item; disabled ignores clicks. A badge sits at the bottom trailing corner of the avatar, outside its clipping, and lifts the item above its neighbours. The +N count lists the people it hides, by title first and then label.",
                code: AvatarCode.interactive
            ) {
                AvatarGroup(items: interactiveItems, max: 4, size: 32, shape: .circle) { _, key in
                    following = following == key ? nil : key
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            AvatarAPIs()
        }
    }

    static let names = ["Nora", "Ada Lovelace", "Grace Hopper", "Design System"]
    static let favicon = "https://picsum.photos/id/1025/96/96"

    static let groupItems = ["Lo", "Ch", "Ai", "Ag", "Ui"].map { AvatarGroupItem(key: $0.lowercased(), avatar: $0) }

    static let ringItems: [AvatarGroupItem] = [
        AvatarGroupItem(key: "lin", avatar: "Lin Wei", title: "Lin Wei", ringColor: .hueBlue),
        AvatarGroupItem(key: "sora", avatar: "Sora Tanaka", title: "Sora Tanaka", ringColor: .hueOrange),
        AvatarGroupItem(key: "maya", avatar: "Maya Chen", title: "Maya Chen", ringColor: .hueGreen),
        AvatarGroupItem(key: "alex", avatar: "Alex Rivera", title: "Alex Rivera", ringColor: .hueMagenta),
        AvatarGroupItem(key: "jun", avatar: "Jun Kim", title: "Jun Kim"),
    ]

    private static let people: [(key: String, name: String, color: Color, version: String?)] = [
        ("lin", "Lin Wei", .hueBlue, nil),
        ("sora", "Sora Tanaka", .hueOrange, "1.2"),
        ("maya", "Maya Chen", .hueGreen, nil),
        ("alex", "Alex Rivera", .hueMagenta, nil),
        ("jun", "Jun Kim", .huePurple, nil),
    ]

    private var interactiveItems: [AvatarGroupItem] {
        Self.people.map { person in
            let label = if let version = person.version {
                "\(person.name) is on v\(version)"
            } else if following == person.key {
                "Stop following \(person.name)"
            } else {
                "Follow \(person.name)"
            }
            return AvatarGroupItem(
                key: person.key,
                avatar: person.name,
                title: person.name,
                ringColor: person.color,
                label: label,
                pressed: following == person.key,
                disabled: person.version != nil,
                badge: person.version.map { AnyView(VersionBadge(version: $0)) }
            )
        }
    }
}

/// The small version label LobeHub UI's interactive group demo hangs on an avatar.
private struct VersionBadge: View {
    let version: String

    var body: some View {
        SwiftUI.Text("v\(version)")
            .font(.app(size: 9, weight: .semibold))
            .foregroundStyle(.textPrimary)
            .padding(.horizontal, 3)
            .frame(height: 14)
            .background(RoundedRectangle(cornerRadius: 4).fill(Color.themed { $0.content.surface }))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.themed { $0.content.border }, lineWidth: 1))
    }
}

/// Avatar's and AvatarGroup's parameters, as LobeHub UI's documentation lists them.
private struct AvatarAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Avatar").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "avatar", description: "Image path or URL, emoji, or text", type: "String?", defaultValue: "-"),
                .init(property: "content", description: "A view of its own, clipped to the shape", type: "() -> some View", defaultValue: "-"),
                .init(property: "title", description: "What the fallback is made from; also the accessible name", type: "String?", defaultValue: "-"),
                .init(property: "alt", description: "Accessible name of the image", type: "String?", defaultValue: "\"avatar\""),
                .init(property: "size", description: "Width and height in points; drives the type size", type: "CGFloat", defaultValue: "48"),
                .init(property: "shape", description: "Avatar shape", type: "AvatarShape", defaultValue: ".square"),
                .init(property: "background", description: "Background colour, ignored for images and custom views", type: "Color?", defaultValue: "-"),
                .init(property: "variant", description: "Visual variant", type: "AvatarVariant", defaultValue: ".borderless"),
                .init(property: "shadow", description: "Apply the lobe shadow style", type: "Bool", defaultValue: "false"),
                .init(property: "bordered", description: "Show the outer ring", type: "Bool", defaultValue: "false"),
                .init(property: "borderedColor", description: "Custom colour for the outer ring", type: "Color?", defaultValue: "-"),
                .init(property: "loading", description: "Show a full-size spinning overlay", type: "Bool", defaultValue: "false"),
                .init(property: "sliceText", description: "Cut text to its first two characters", type: "Bool", defaultValue: "true"),
                .init(property: "fallbackVariant", description: "How a name is drawn with no image, emoji or custom view", type: "AvatarFallbackVariant", defaultValue: ".marble"),
                .init(property: "fallbackColors", description: "The colours of the generated fallback", type: "[Color]", defaultValue: "built-in palette"),
                .init(property: "emojiScaleWithBackground", description: "Scale the emoji down when a background is present", type: "Bool", defaultValue: "true"),
                .init(property: "onClick", description: "Makes the avatar clickable", type: "(() -> Void)?", defaultValue: "-"),
            ])
            note("Text is drawn at half the size and emoji at about 70%. The corner radius is half the size for circle; for square it is 33% below 24 points and size / 6 (at least 2) otherwise. With no background and text content, the background falls back to the border colour with ink that reads on it.")
            SwiftUI.Text("AvatarGroup").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
                .padding(.top, 8)
            note("Also takes the shared look of Avatar (size, shape, variant, bordered, shadow, background, fallbackVariant, fallbackColors). Items may override fallbackVariant.")
            APITable(rows: [
                .init(property: "items", description: "Avatars, each with a key; an item may set ringColor, label, pressed, disabled and badge", type: "[AvatarGroupItem]", defaultValue: "-"),
                .init(property: "max", description: "Show at most max avatars and a +N count", type: "Int?", defaultValue: "-"),
                .init(property: "label", description: "Muted text after the stack, e.g. \"9 reviewers on this PR\"", type: "String?", defaultValue: "-"),
                .init(property: "gap", description: "Overlap between avatars in points", type: "CGFloat?", defaultValue: "-size / 4"),
                .init(property: "zIndexReverse", description: "Reverse the stacking order", type: "Bool", defaultValue: "false"),
                .init(property: "onClick", description: "Called with the clicked item and its key; makes every item that is not disabled a button", type: "((AvatarGroupItem, String) -> Void)?", defaultValue: "-"),
            ])
        }
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text)
            .font(.app(size: 12)).foregroundStyle(.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
