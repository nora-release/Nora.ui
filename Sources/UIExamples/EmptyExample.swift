import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Empty, laid out as LobeHub UI documents it: the playground, with an icon, an emoji, an action,
/// dashed and for a page, then its parameters.
struct EmptyExample: View {
    private enum Cover: String, CaseIterable { case none, icon, emoji }
    private enum Picture: String, CaseIterable {
        case inbox, package
        var icon: Hugeicon { self == .inbox ? .inbox : .package }
    }

    @State private var title = "Oh no! Nothing here"
    @State private var words = "There is no data to display"
    @State private var cover = Cover.icon
    @State private var picture = Picture.inbox
    @State private var emoji = "📭"
    @State private var imageSize: CGFloat = 48
    @State private var showAction = false
    @State private var type = EmptyType.default
    @State private var variant = EmptyVariant.default
    @State private var clicks = 0

    var body: some View {
        ExamplePage(
            title: "Empty",
            summary: "Says that there is nothing to show, with an icon, emoji or picture, a title, a description and actions, plain or in a dashed frame."
        ) {
            ExampleBlock(title: "Default", code: EmptyCode.playground(
                title: title, description: words,
                cover: cover == .icon ? "icon: .\(picture.rawValue)" : cover == .emoji ? "emoji: \(emoji.debugDescription), imageSize: \(Int(imageSize))" : nil,
                type: type, variant: variant, showAction: showAction
            )) {
                ExampleTextControl(name: "title", value: $title)
                ExampleTextControl(name: "description", value: $words)
                ExampleControl(name: "iconType", values: Cover.allCases, value: $cover)
                ExampleControl(name: "icon", values: Picture.allCases, value: $picture)
                ExampleTextControl(name: "emoji", value: $emoji)
                ExampleControl(name: "imageSize", values: [24, 32, 48, 64, 96, 128], label: { "\(Int($0))" }, value: $imageSize)
                ExampleControl(name: "showAction", value: $showAction)
                ExampleControl(name: "type", values: EmptyType.allCases, value: $type)
                ExampleControl(name: "variant", values: EmptyVariant.allCases, value: $variant)
            } content: {
                Group {
                    if showAction {
                        Empty(title, description: words, icon: icon, emoji: shownEmoji, imageSize: imageSize, type: type, variant: variant) {
                            NoraUI.Button("Create Item", variant: .primary) {}
                        }
                    } else {
                        Empty(title, description: words, icon: icon, emoji: shownEmoji, imageSize: imageSize, type: type, variant: variant)
                    }
                }
                .frame(minHeight: 260)
            }
            ExampleBlock(title: "With Icon", code: EmptyCode.icon) {
                Empty("No Data", description: "There is no data to display", icon: .inbox)
            }
            ExampleBlock(title: "With Emoji", code: EmptyCode.emoji) {
                Empty(description: "You have no messages yet", emoji: "📭")
            }
            ExampleBlock(title: "With Action Button", code: EmptyCode.action) {
                Empty("No Items", description: "Create your first item to get started") {
                    NoraUI.Button("Create Item", variant: .primary) {}
                }
            }
            ExampleBlock(title: "Dashed", note: "onClick makes the frame a button, with a plus unless it has an icon.", code: EmptyCode.dashed) {
                VStack(spacing: 8) {
                    Empty("No skills yet", description: "Drop a .skill file or create one from a template.", variant: .dashed, onClick: { clicks += 1 })
                    if clicks > 0 { NoraUI.Text("Clicked \(clicks)", type: .secondary, fontSize: 12) }
                }
            }
            ExampleBlock(title: "Page", code: EmptyCode.page) {
                Empty(
                    "No files in this project",
                    description: "Upload documents, images or code and they'll be indexed for the agent automatically.",
                    icon: .folderOpen, type: .page
                ) {
                    NoraUI.Button("Upload files", variant: .primary) {}
                    NoraUI.Button("Connect a folder") {}
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                APITable(rows: [
                    .init(property: "title", description: "What there is none of", type: "String?", defaultValue: "-"),
                    .init(property: "description", description: "A line about why, or what to do", type: "String?", defaultValue: "-"),
                    .init(property: "icon", description: "Over the words", type: "Hugeicon?", defaultValue: "-"),
                    .init(property: "iconColor", description: "Faint without one", type: "Color?", defaultValue: "-"),
                    .init(property: "iconSize", description: "32 points without it, 20 in a dashed frame, 36 for a page", type: "CGFloat?", defaultValue: "-"),
                    .init(property: "emoji", description: "In place of the icon", type: "String?", defaultValue: "-"),
                    .init(property: "imageSize", description: "The emoji's size", type: "CGFloat", defaultValue: "48"),
                    .init(property: "type", description: "In the middle of what it stands in, or for a whole page", type: "EmptyType", defaultValue: ".default"),
                    .init(property: "variant", description: "Plain, or in a dashed frame", type: "EmptyVariant", defaultValue: ".default"),
                    .init(property: "align", description: "Where the words stand: the middle without it, the start for a page", type: "HorizontalAlignment?", defaultValue: "-"),
                    .init(property: "actions", description: "Under the words", type: "() -> View", defaultValue: "-"),
                    .init(property: "image", description: "A picture of your own, in place of the icon and the emoji", type: "() -> View", defaultValue: "-"),
                    .init(property: "onClick", description: "Makes a dashed frame a button", type: "(() -> Void)?", defaultValue: "-"),
                ])
            }
        }
    }

    private var icon: Hugeicon? { cover == .icon ? picture.icon : nil }
    private var shownEmoji: String? { cover == .emoji ? emoji : nil }
}
