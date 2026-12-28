import Hugeicons
import SwiftUI
import ThemeKit
import UniformTypeIdentifiers

// After LobeHub UI's EmojiPicker (MIT, see LICENSE). Its `allowModelAvatar`
// draws from @lobehub/icons, which Nora does not carry; `customEmojis` takes such a set. Its class
// names, styles and `locale` belong to the web.

/// What the picker says, where it is not an emoji's name.
public struct EmojiPickerTexts: Sendable {
    public var emoji = "Emoji"
    public var upload = "Upload"
    public var delete = "Delete"
    public var draggerDesc = "Click or Drag image to this area to upload"
    public var fileTypeError = "You can only upload image file!"
    public var uploadBtn = "Crop and Upload"

    public init() {}
}

/// Sets the avatar and closes the picker, unless it is told to stay.
public struct EmojiPickerChange {
    let set: @MainActor (String, Bool) -> Void

    @MainActor public func callAsFunction(_ avatar: String, keepOpen: Bool = false) {
        set(avatar, keepOpen)
    }
}

/// A tab of your own in the picker.
public struct EmojiPickerTab: Identifiable {
    public enum Placement: String, CaseIterable, Sendable {
        /// Before the picker's own, and the one it opens on.
        case start
        case end
    }

    public let id: String
    let label: String
    let icon: Hugeicon
    let placement: Placement
    let content: (EmojiPickerChange, String) -> AnyView
    let renderValue: (String, CGFloat) -> AnyView?

    /// - Parameters:
    ///   - id: Tells it from the other tabs.
    ///   - label: Its name, shown over its icon.
    ///   - icon: What it shows.
    ///   - placement: Before the picker's own tabs, or after them.
    ///   - renderValue: Draws a value this tab made in the trigger, for one that is not an emoji or
    ///     an image; nil for any other. The picker opens on the tab whose value it holds.
    ///   - content: The tab's page, given what sets the avatar and the avatar as it is.
    public init(
        id: String,
        label: String,
        icon: Hugeicon,
        placement: Placement = .end,
        renderValue: @escaping (String, CGFloat) -> AnyView? = { _, _ in nil },
        @ViewBuilder content: @escaping (EmojiPickerChange, String) -> some View
    ) {
        self.id = id
        self.label = label
        self.icon = icon
        self.placement = placement
        self.renderValue = renderValue
        self.content = { AnyView(content($0, $1)) }
    }
}

/// An avatar that opens a card to choose another: an emoji, a picture of your own, or what a tab of
/// your own offers.
public struct EmojiPicker<Label: View>: View {
    private let value: Binding<String>?
    private let settings: EmojiPickerSettings
    private let size: CGFloat
    private let shape: AvatarShape
    private let title: String?
    private let background: Color?
    private let loading: Bool
    private let open: Binding<Bool>?
    private let defaultOpen: Bool
    private let placement: PopoverPlacement
    private let onChange: ((String) -> Void)?
    private let onOpenChange: ((Bool) -> Void)?
    private let label: ((String) -> Label)?

    @State private var own: String
    @State private var ownOpen: Bool
    @State private var isHovered = false

    /// - Parameters:
    ///   - value: The avatar, kept by you; else it starts at `defaultAvatar`.
    ///   - defaultAvatar: What it starts at, and what Delete goes back to.
    ///   - allowEmoji: The emoji tab. Without another tab it shows all the same.
    ///   - allowUpload: A tab to take a picture and crop it.
    ///   - allowDelete: A button that goes back to `defaultAvatar`.
    ///   - customEmojis: Sets of your own, before the others.
    ///   - customTabs: Tabs of your own.
    ///   - compressSize: The side of an uploaded picture.
    ///   - texts: The picker's words.
    ///   - size: The avatar's side.
    ///   - shape: The avatar's shape, which the crop follows.
    ///   - title: The avatar's name.
    ///   - background: The avatar's fill.
    ///   - loading: Turns a spinner over the avatar and keeps the card shut.
    ///   - open: Whether the card is up, kept by you.
    ///   - defaultOpen: Whether it starts up.
    ///   - placement: Where the card goes.
    ///   - onChange: Given each avatar chosen: an emoji, a picture's address or a data URI.
    ///   - onUpload: Given a cropped picture, as a PNG.
    ///   - onDelete: Called once Delete is used.
    ///   - onOpenChange: Told as the card comes up and goes.
    ///   - label: What opens the card in place of the avatar, given the avatar as it is.
    public init(
        value: Binding<String>? = nil,
        defaultAvatar: String = "🤖",
        allowEmoji: Bool = true,
        allowUpload: Bool = false,
        allowDelete: Bool = false,
        customEmojis: [EmojiCategory] = [],
        customTabs: [EmojiPickerTab] = [],
        compressSize: CGFloat = 256,
        texts: EmojiPickerTexts = EmojiPickerTexts(),
        size: CGFloat = 48,
        shape: AvatarShape = .square,
        title: String? = nil,
        background: Color? = nil,
        loading: Bool = false,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        placement: PopoverPlacement = .bottom,
        onChange: ((String) -> Void)? = nil,
        onUpload: ((Data) -> Void)? = nil,
        onDelete: (() -> Void)? = nil,
        onOpenChange: ((Bool) -> Void)? = nil,
        @ViewBuilder label: @escaping (String) -> Label
    ) {
        self.init(
            value: value, settings: EmojiPickerSettings(
                defaultAvatar: defaultAvatar, allowEmoji: allowEmoji, allowUpload: allowUpload, allowDelete: allowDelete,
                customEmojis: customEmojis, customTabs: customTabs, compressSize: compressSize, shape: shape, texts: texts,
                onUpload: onUpload, onDelete: onDelete
            ),
            size: size, title: title, background: background, loading: loading, open: open, defaultOpen: defaultOpen,
            placement: placement, onChange: onChange, onOpenChange: onOpenChange, label: label
        )
    }

    fileprivate init(
        value: Binding<String>?, settings: EmojiPickerSettings, size: CGFloat, title: String?, background: Color?,
        loading: Bool, open: Binding<Bool>?, defaultOpen: Bool, placement: PopoverPlacement,
        onChange: ((String) -> Void)?, onOpenChange: ((Bool) -> Void)?, label: ((String) -> Label)?
    ) {
        self.value = value
        self.settings = settings
        self.size = size
        shape = settings.shape
        self.title = title
        self.background = background
        self.loading = loading
        self.open = open
        self.defaultOpen = defaultOpen
        self.placement = placement
        self.onChange = onChange
        self.onOpenChange = onOpenChange
        self.label = label
        _own = State(initialValue: settings.defaultAvatar)
        _ownOpen = State(initialValue: defaultOpen)
    }

    public var body: some View {
        Popover(
            trigger: .click, placement: placement, open: open ?? $ownOpen, defaultOpen: defaultOpen, disabled: loading,
            padding: 0, onOpenChange: onOpenChange
        ) {
            EmojiPickerCard(avatar: avatar, settings: settings) { set($0) }
        } label: {
            if let label { label(avatar) } else { trigger }
        }
    }

    private var avatar: String { value?.wrappedValue ?? own }

    private func set(_ avatar: String) {
        if let value { value.wrappedValue = avatar } else { own = avatar }
        onChange?(avatar)
    }

    private var trigger: some View {
        let shape = RoundedRectangle(cornerRadius: AvatarMetrics.radius(size: size, shape: shape), style: .continuous)
        return Group {
            if let drawn = settings.customTabs.lazy.compactMap({ $0.renderValue(avatar, size) }).first {
                Avatar(title: title, size: size, shape: self.shape, loading: loading) { drawn }
            } else {
                Avatar(avatar, title: title, size: size, shape: self.shape, background: background, loading: loading)
            }
        }
        .background { shape.fill(Color.themed { $0.content.controlHover }).opacity(isHovered && !loading ? 1 : 0) }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { inside in
            isHovered = inside
            if inside { (loading ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

public extension EmojiPicker where Label == EmptyView {
    /// A picker opened from the avatar itself.
    init(
        value: Binding<String>? = nil,
        defaultAvatar: String = "🤖",
        allowEmoji: Bool = true,
        allowUpload: Bool = false,
        allowDelete: Bool = false,
        customEmojis: [EmojiCategory] = [],
        customTabs: [EmojiPickerTab] = [],
        compressSize: CGFloat = 256,
        texts: EmojiPickerTexts = EmojiPickerTexts(),
        size: CGFloat = 48,
        shape: AvatarShape = .square,
        title: String? = nil,
        background: Color? = nil,
        loading: Bool = false,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        placement: PopoverPlacement = .bottom,
        onChange: ((String) -> Void)? = nil,
        onUpload: ((Data) -> Void)? = nil,
        onDelete: (() -> Void)? = nil,
        onOpenChange: ((Bool) -> Void)? = nil
    ) {
        self.init(
            value: value, settings: EmojiPickerSettings(
                defaultAvatar: defaultAvatar, allowEmoji: allowEmoji, allowUpload: allowUpload, allowDelete: allowDelete,
                customEmojis: customEmojis, customTabs: customTabs, compressSize: compressSize, shape: shape, texts: texts,
                onUpload: onUpload, onDelete: onDelete
            ),
            size: size, title: title, background: background, loading: loading, open: open, defaultOpen: defaultOpen,
            placement: placement, onChange: onChange, onOpenChange: onOpenChange, label: nil
        )
    }
}

/// What the picker's card offers.
struct EmojiPickerSettings {
    static let emojiTab = "emoji"
    static let uploadTab = "upload"

    var defaultAvatar = "🤖"
    var allowEmoji = true
    var allowUpload = false
    var allowDelete = false
    var customEmojis: [EmojiCategory] = []
    var customTabs: [EmojiPickerTab] = []
    var compressSize: CGFloat = 256
    var shape = AvatarShape.square
    var texts = EmojiPickerTexts()
    var onUpload: ((Data) -> Void)?
    var onDelete: (() -> Void)?

    struct Tab: Identifiable, Equatable {
        let id: String
        let label: String
        let icon: Hugeicon
    }

    /// The tabs in their order. The emoji stay when leaving them out would leave nothing.
    var tabs: [Tab] {
        func own(_ placement: EmojiPickerTab.Placement) -> [Tab] {
            customTabs.filter { $0.placement == placement }.map { Tab(id: $0.id, label: $0.label, icon: $0.icon) }
        }
        let showsEmoji = allowEmoji || (!allowUpload && customTabs.isEmpty)
        return own(.start)
            + (showsEmoji ? [Tab(id: Self.emojiTab, label: texts.emoji, icon: .smile)] : [])
            + (allowUpload ? [Tab(id: Self.uploadTab, label: texts.upload, icon: .upload01)] : [])
            + own(.end)
    }

    /// The tab it opens on: the one that made the avatar, else one placed first, else the emoji.
    func initialTab(for avatar: String) -> String? {
        let custom = customTabs.first { $0.renderValue(avatar, 40) != nil } ?? customTabs.first { $0.placement == .start }
        let wanted = custom?.id ?? Self.emojiTab
        return tabs.first { $0.id == wanted }?.id ?? tabs.first?.id
    }
}

/// The card: a row of tabs with Delete at its end, where there is any use for one, over the tab's page.
struct EmojiPickerCard: View {
    let avatar: String
    let settings: EmojiPickerSettings
    let set: (String) -> Void

    @State private var tab: String?
    @Environment(\.popoverContext) private var popover

    var body: some View {
        let tabs = settings.tabs
        let showsTabs = tabs.count > 1
        let active = tab ?? settings.initialTab(for: avatar)
        VStack(spacing: 0) {
            if showsTabs || settings.allowDelete {
                HStack(spacing: 0) {
                    if showsTabs { EmojiPickerTabBar(tabs: tabs, active: active) { tab = $0 } }
                    Spacer(minLength: 8)
                    if settings.allowDelete { delete }
                }
                .padding(.horizontal, 10)
                .frame(height: 44)
                .overlay(alignment: .bottom) { Rectangle().fill(Color.separatorLine).frame(height: 1).allowsHitTesting(false) }
            }
            page(active, showsTabs: showsTabs || settings.allowDelete)
        }
        .frame(minWidth: 310)
        .clipShape(RoundedRectangle(cornerRadius: PopoverMetrics.radius, style: .continuous))
    }

    private var change: EmojiPickerChange {
        EmojiPickerChange { avatar, keepOpen in
            set(avatar)
            if !keepOpen { popover.close() }
        }
    }

    private var delete: some View {
        ActionIcon(icon: .delete02, title: settings.texts.delete, size: .custom(blockSize: 32, size: 18)) {
            change(settings.defaultAvatar)
            settings.onDelete?()
        }
    }

    @ViewBuilder private func page(_ active: String?, showsTabs: Bool) -> some View {
        if active == EmojiPickerSettings.emojiTab {
            EmojiPickerPanel(customEmojis: settings.customEmojis, navPosition: showsTabs ? .bottom : .top) { change($0.value) }
        } else if active == EmojiPickerSettings.uploadTab {
            AvatarUploader(side: settings.compressSize, shape: settings.shape, texts: settings.texts) { picture in
                change("data:image/png;base64," + picture.base64EncodedString())
                settings.onUpload?(picture)
            }
            .onAppear { popover.stayForOtherApps(true) }
            .onDisappear { popover.stayForOtherApps(false) }
        } else if let custom = settings.customTabs.first(where: { $0.id == active }) {
            custom.content(change, avatar).padding(10).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Icon tabs with a bar on the row's lower edge under the one shown.
private struct EmojiPickerTabBar: View {
    let tabs: [EmojiPickerSettings.Tab]
    let active: String?
    let onSelect: (String) -> Void

    private let side: CGFloat = 32
    private let gap: CGFloat = 8

    var body: some View {
        HStack(spacing: gap) {
            ForEach(tabs) { tab in
                ActionIcon(
                    icon: tab.icon, title: tab.label, size: .custom(blockSize: side, size: 20),
                    color: tab.id == active ? .textPrimary : nil
                ) { onSelect(tab.id) }
                    .accessibilityAddTraits(tab.id == active ? .isSelected : [])
            }
        }
        .frame(maxHeight: .infinity)
        .overlay(alignment: .bottomLeading) {
            UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3)
                .fill(Color.textPrimary)
                .frame(width: side, height: 3)
                .offset(x: CGFloat(tabs.firstIndex { $0.id == active } ?? 0) * (side + gap))
                .animation(.easeOut(duration: 0.24), value: active)
                .allowsHitTesting(false)
        }
    }
}
