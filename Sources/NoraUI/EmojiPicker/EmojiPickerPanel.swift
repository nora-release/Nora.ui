import Hugeicons
import SwiftUI
import ThemeKit

// After Emoji Mart's Picker (MIT, see LICENSE), which LobeHub UI's EmojiPicker
// opens, with its preview and skin tones off as LobeHub UI has them.

/// Where the categories' tabs are.
public enum EmojiPickerNavPosition: String, CaseIterable, Sendable {
    case top, bottom
}

/// Every emoji by category, with a search field and a tab for each category: what `EmojiPicker`
/// opens, for a card of your own. Those chosen most come first.
public struct EmojiPickerPanel: View {
    private let catalog: EmojiCatalog
    private let navPosition: EmojiPickerNavPosition
    private let autoFocus: Bool
    private let frequency: EmojiFrequency
    private let onSelect: (Emoji) -> Void

    /// As it was when the panel came up, so choosing one does not move the others.
    @State private var frequent: EmojiCategory
    @State private var query = ""
    @State private var current = Self.frequentID
    @State private var handle = EmojiGridHandle()

    private static let frequentID = "frequent"

    /// - Parameters:
    ///   - customEmojis: Sets of your own, before the others.
    ///   - navPosition: Where the categories' tabs are.
    ///   - autoFocus: Puts the keyboard in the search field as it comes up.
    ///   - defaults: Where the emoji chosen most are kept.
    ///   - onSelect: Given the one chosen.
    public init(
        customEmojis: [EmojiCategory] = [],
        navPosition: EmojiPickerNavPosition = .top,
        autoFocus: Bool = false,
        defaults: UserDefaults = .standard,
        onSelect: @escaping (Emoji) -> Void
    ) {
        let catalog = EmojiCatalog.with(customEmojis)
        self.catalog = catalog
        self.navPosition = navPosition
        self.autoFocus = autoFocus
        self.onSelect = onSelect
        frequency = EmojiFrequency(defaults: defaults)
        _frequent = State(initialValue: EmojiCategory(
            id: Self.frequentID, name: "Frequently used", emojis: frequency.ids().compactMap { catalog[$0] }
        ))
    }

    public var body: some View {
        let categories = [frequent] + catalog.categories
        let isSearching = !query.trimmingCharacters(in: .whitespaces).isEmpty
        let shown = isSearching ? [EmojiCategory(id: "search", name: "Search Results", emojis: catalog.search(query))] : categories
        VStack(spacing: 0) {
            if navPosition == .top { nav(categories, current: isSearching ? nil : current) }
            SearchBar(value: $query, placeholder: "Search", variant: .filled, autoFocus: autoFocus)
                .padding(EdgeInsets(top: 10, leading: 12, bottom: 4, trailing: 12))
            EmojiGrid(
                categories: shown, handle: handle, startsAtFirst: isSearching,
                onCategory: { if !isSearching { current = $0 } }, onSelect: choose
            )
            .overlay {
                if shown.allSatisfy(\.emojis.isEmpty) {
                    NoraUI.Text("That emoji couldn’t be found", type: .secondary)
                }
            }
            if navPosition == .bottom { nav(categories, current: isSearching ? nil : current) }
        }
        .frame(width: EmojiMetrics.width, height: EmojiMetrics.height)
    }

    private func choose(_ emoji: Emoji) {
        frequency.add(emoji.id)
        onSelect(emoji)
    }

    private func nav(_ categories: [EmojiCategory], current: String?) -> some View {
        EmojiPickerNav(categories: categories, current: current, position: navPosition) { category in
            query = ""
            self.current = category
            // Out of a search the categories are back only after this update.
            DispatchQueue.main.async { handle.scroll(to: category) }
        }
    }
}

/// A tab for each category, with a bar on the edge towards the emoji under the one in sight.
private struct EmojiPickerNav: View {
    let categories: [EmojiCategory]
    let current: String?
    let position: EmojiPickerNavPosition
    let onSelect: (String) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(categories) { category in
                EmojiPickerNavTab(category: category, isActive: category.id == current) { onSelect(category.id) }
            }
        }
        .overlay(alignment: .bottomLeading) { bar }
        .padding(.horizontal, 12)
        .overlay(alignment: position == .top ? .bottom : .top) {
            Rectangle().fill(Color.separatorLine).frame(height: 1).allowsHitTesting(false)
        }
    }

    private var bar: some View {
        GeometryReader { proxy in
            let width = proxy.size.width / CGFloat(max(categories.count, 1))
            let index = categories.firstIndex { $0.id == current }
            UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3)
                .fill(Color.themed { $0.content.primary })
                .frame(width: width, height: 3)
                .offset(x: CGFloat(index ?? 0) * width, y: proxy.size.height - 3)
                .opacity(index == nil ? 0 : 1)
                .animation(.timingCurve(0.4, 0, 0.2, 1, duration: 0.225), value: index)
        }
        .allowsHitTesting(false)
    }
}

private struct EmojiPickerNavTab: View {
    let category: EmojiCategory
    let isActive: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            glyph
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(isActive ? Color.themed { $0.content.primary } : isHovered ? .textPrimary : .textSecondary)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { isHovered = $0 }
        .tooltip(category.name)
        .accessibilityLabel(category.name)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    @ViewBuilder private var glyph: some View {
        if let icon = Self.icons[category.id] {
            Icon(icon, size: 18)
        } else if let first = category.emojis.first {
            // A set of your own shows its first.
            Avatar(first.value, title: category.name, size: 18)
        }
    }

    private static let icons: [String: Hugeicon] = [
        "frequent": .clock01, "people": .smile, "nature": .pawPrint, "foods": .hamburger01, "activity": .football,
        "places": .car01, "objects": .bulb, "symbols": .favourite, "flags": .flag01,
    ]
}
