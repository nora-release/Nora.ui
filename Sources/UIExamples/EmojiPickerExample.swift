import SwiftUI
import ThemeKit
import NoraUI

/// EmojiPicker, laid out as LobeHub UI documents it: the default, uploading, sets and tabs of your
/// own, and the open state kept outside, then the panel on its own and the parameters.
struct EmojiPickerExample: View {
    @State private var uploading = false
    @State private var custom = EmojiPickerExample.logo
    @State private var isOpen = false
    @State private var chosen = "-"

    private static let logo = "https://picsum.photos/id/1025/256/256"

    var body: some View {
        ExamplePage(
            title: "EmojiPicker",
            summary: "Choose an emoji as an avatar, or upload and crop a picture. Takes emoji sets and tabs of your own."
        ) {
            ExampleBlock(title: "Default", code: EmojiPickerCode.basic) {
                EmojiPicker().frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Upload", code: EmojiPickerCode.upload) {
                EmojiPicker(allowUpload: true, allowDelete: true, loading: uploading, onUpload: { _ in
                    uploading = true
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        uploading = false
                    }
                })
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Custom Emoji", code: EmojiPickerCode.customEmoji) {
                EmojiPicker(value: $custom, customEmojis: [
                    EmojiCategory(id: "team", name: "Team", emojis: [
                        Emoji(id: "logo", name: "Team Logo", keywords: ["team", "logo"], src: Self.logo),
                    ]),
                ])
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Custom Tabs", code: EmojiPickerCode.customTabs) {
                EmojiPicker(customTabs: [
                    EmojiPickerTab(id: "custom", label: "Custom", icon: .sun03) { change, _ in
                        NoraUI.Button("Custom Tab") { change(Self.logo) }
                    },
                ])
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Controlled", code: EmojiPickerCode.controlled) {
                VStack(spacing: 16) {
                    EmojiPicker(open: $isOpen)
                    NoraUI.Button("Open Emoji Picker") { isOpen = true }
                }
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Panel", note: "EmojiPickerPanel is the emoji on their own, for a card of yours.",
                code: EmojiPickerCode.panel
            ) {
                VStack(spacing: 12) {
                    EmojiPickerPanel { chosen = "\($0.value) \($0.name)" }
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
                        }
                    ExampleCode("onSelect: \(chosen)")
                }
                .frame(maxWidth: .infinity)
            }
            EmojiPickerAPIs()
        }
    }
}

private struct EmojiPickerAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("EmojiPicker")
            APITable(rows: [
                .init(property: "value", description: "The avatar, kept by you", type: "Binding<String>?", defaultValue: "-"),
                .init(property: "defaultAvatar", description: "What it starts at, and what Delete goes back to", type: "String", defaultValue: "\"🤖\""),
                .init(property: "allowEmoji", description: "The emoji tab; without another tab it shows all the same", type: "Bool", defaultValue: "true"),
                .init(property: "allowUpload", description: "A tab to take a picture and crop it", type: "Bool", defaultValue: "false"),
                .init(property: "allowDelete", description: "A button that goes back to defaultAvatar", type: "Bool", defaultValue: "false"),
                .init(property: "customEmojis", description: "Sets of your own, before the others", type: "[EmojiCategory]", defaultValue: "[]"),
                .init(property: "customTabs", description: "Tabs of your own", type: "[EmojiPickerTab]", defaultValue: "[]"),
                .init(property: "compressSize", description: "The side of an uploaded picture", type: "CGFloat", defaultValue: "256"),
                .init(property: "texts", description: "The picker's words", type: "EmojiPickerTexts", defaultValue: "-"),
                .init(property: "size, shape, title, background", description: "As the Avatar's; the crop follows the shape", type: "-", defaultValue: "48, .square"),
                .init(property: "loading", description: "A spinner over the avatar; the card stays shut", type: "Bool", defaultValue: "false"),
                .init(property: "open", description: "Whether the card is up, kept by you", type: "Binding<Bool>?", defaultValue: "-"),
                .init(property: "defaultOpen", description: "Whether the card starts up", type: "Bool", defaultValue: "false"),
                .init(property: "placement", description: "Where the card goes", type: "Placement", defaultValue: ".bottom"),
                .init(property: "onChange", description: "Given each avatar chosen: an emoji, a picture's address or a data URI", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "onUpload", description: "Given a cropped picture, as a PNG", type: "(Data) -> Void", defaultValue: "-"),
                .init(property: "onDelete", description: "Called once Delete is used", type: "() -> Void", defaultValue: "-"),
                .init(property: "onOpenChange", description: "Told as the card comes up and goes", type: "(Bool) -> Void", defaultValue: "-"),
                .init(property: "label", description: "What opens the card in place of the avatar", type: "(String) -> some View", defaultValue: "-"),
            ])
            heading("EmojiPickerTab")
            APITable(rows: [
                .init(property: "id", description: "Tells it from the other tabs", type: "String", defaultValue: "-"),
                .init(property: "label, icon", description: "Its icon, and the name shown over it", type: "String, Hugeicon", defaultValue: "-"),
                .init(property: "placement", description: "A start tab comes first and is the one the picker opens on", type: ".start | .end", defaultValue: ".end"),
                .init(property: "renderValue", description: "Draws a value this tab made in the trigger; nil for any other", type: "(String, CGFloat) -> AnyView?", defaultValue: "-"),
                .init(property: "content", description: "Its page, given what sets the avatar and the avatar as it is", type: "(EmojiPickerChange, String) -> some View", defaultValue: "-"),
            ])
            heading("EmojiPickerPanel")
            APITable(rows: [
                .init(property: "customEmojis", description: "Sets of your own, before the others", type: "[EmojiCategory]", defaultValue: "[]"),
                .init(property: "navPosition", description: "Where the categories' tabs are", type: ".top | .bottom", defaultValue: ".top"),
                .init(property: "autoFocus", description: "Puts the keyboard in the search field as it comes up", type: "Bool", defaultValue: "false"),
                .init(property: "defaults", description: "Where the emoji chosen most are kept", type: "UserDefaults", defaultValue: ".standard"),
                .init(property: "onSelect", description: "Given the one chosen", type: "(Emoji) -> Void", defaultValue: "-"),
            ])
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
