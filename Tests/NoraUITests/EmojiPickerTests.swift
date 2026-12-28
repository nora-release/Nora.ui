import AppKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct EmojiPickerTests {
    private let catalog = EmojiCatalog.shared

    @Test func everyEmojiIsThereOnce() {
        let all = catalog.categories.flatMap(\.emojis)
        #expect(catalog.categories.map(\.id) == ["people", "nature", "foods", "activity", "places", "objects", "symbols", "flags"])
        #expect(all.count == 1870)
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(all.allSatisfy { AvatarMetrics.isEmoji($0.value) })
    }

    @Test func searchPutsTheClosestFirst() {
        #expect(catalog.search("heart").first?.value == "❤️")
        #expect(catalog.search("rocket").first?.value == "🚀")
        #expect(catalog.search("red car").map(\.value).contains("🚗"))
        #expect(catalog.search("❤").first?.value == "❤️")
        #expect(catalog.search("a").count == 90)
        #expect(catalog.search("nosuchthing").isEmpty)
        #expect(catalog.search("  ").isEmpty)
    }

    @Test func searchTakesChineseAndACategorysName() {
        #expect(catalog.search("猫").map(\.value).contains("🐱"))
        #expect(catalog.search("flags").count == 269)
        #expect(catalog.search("动物") == catalog.categories[1].emojis)
        for (word, emoji) in [
            ("火箭", "🚀"), ("咖啡", "☕"), ("披萨", "🍕"), ("蛋糕", "🎂"), ("飞机", "✈️"), ("電腦", "💻"), ("爱心", "❤️"), ("cóffée", "☕"),
            ("octopus", "🐙"), ("giraffe", "🦒"), ("CAT face", "🐱"),
        ] {
            #expect(catalog.search(word).map(\.value).contains(emoji), "\(word)")
        }
    }

    @Test func setsOfYourOwnComeFirst() {
        let logo = Emoji(id: "logo", name: "Our Logo", keywords: ["brand"], src: "/logo.png")
        let mine = EmojiCatalog.with([EmojiCategory(id: "mine", name: "Mine", emojis: [logo])])
        #expect(mine.categories.first?.id == "mine")
        #expect(mine.search("brand").first == logo)
        #expect(EmojiCatalog.with([]).categories.count == 8)
    }

    @Test func theMostChosenComeFirstAndTheLastKeepsAPlace() throws {
        let name = "EmojiPickerTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let frequency = EmojiFrequency(defaults: defaults)
        #expect(frequency.ids() == EmojiFrequency.starters)
        for _ in 0 ..< 20 { frequency.add("rocket") }
        #expect(frequency.ids().first == "rocket")
        for index in 0 ..< 60 { for _ in 0 ..< 30 { frequency.add("e\(index)") } }
        frequency.add("scream")
        #expect(frequency.ids().count == EmojiFrequency.limit)
        #expect(frequency.ids().last == "scream")
    }

    @Test func tabsFollowWhatIsAllowed() {
        func tab(_ id: String, _ placement: EmojiPickerTab.Placement) -> EmojiPickerTab {
            EmojiPickerTab(id: id, label: id, icon: .smile, placement: placement, renderValue: { value, _ in
                value.hasPrefix(id) ? AnyView(EmptyView()) : nil
            }) { _, _ in EmptyView() }
        }
        var settings = EmojiPickerSettings(allowEmoji: false)
        #expect(settings.tabs.map(\.id) == ["emoji"])
        settings.allowUpload = true
        #expect(settings.tabs.map(\.id) == ["upload"])
        #expect(settings.initialTab(for: "🤖") == "upload")
        settings.allowEmoji = true
        settings.customTabs = [tab("after", .end), tab("before", .start)]
        #expect(settings.tabs.map(\.id) == ["before", "emoji", "upload", "after"])
        #expect(settings.initialTab(for: "🤖") == "before")
        #expect(settings.initialTab(for: "after:1") == "after")
    }

    private func grid(_ counts: [Int]) -> (NSWindow, EmojiGridView) {
        let grid = EmojiGridView()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(grid)
        grid.frame = NSRect(x: 0, y: 0, width: EmojiMetrics.width, height: 300)
        grid.show(counts.enumerated().map { section, count in
            EmojiCategory(id: "\(section)", name: "\(section)", emojis: (0 ..< count).map {
                Emoji(id: "\(section).\($0)", name: "", keywords: [], value: "😀", isPicture: false)
            })
        }, startsAtFirst: false)
        grid.layoutSubtreeIfNeeded()
        return (window, grid)
    }

    @Test func arrowsMoveAlongRowsAndOverCategories() {
        let (window, grid) = grid([20, 0, 5])
        defer { window.close() }
        func go(_ item: Int, _ section: Int, _ arrow: EmojiGridView.Arrow) -> IndexPath? {
            grid.path(from: IndexPath(item: item, section: section), arrow)
        }
        #expect(grid.path(from: nil, .down) == IndexPath(item: 0, section: 0))
        #expect(grid.path(from: nil, .up) == nil)
        #expect(go(8, 0, .right) == IndexPath(item: 9, section: 0))
        #expect(go(3, 0, .down) == IndexPath(item: 12, section: 0))
        // The last row is short: down goes to its end, then on to the next category with any.
        #expect(go(17, 0, .down) == IndexPath(item: 19, section: 0))
        #expect(go(18, 0, .down) == IndexPath(item: 0, section: 2))
        #expect(go(0, 2, .up) == IndexPath(item: 18, section: 0))
        #expect(go(4, 2, .up) == IndexPath(item: 19, section: 0))
        #expect(go(0, 2, .left) == IndexPath(item: 19, section: 0))
        #expect(go(4, 2, .right) == nil)
        #expect(go(4, 2, .down) == nil)
    }

    @Test func theTabsFollowTheScrollAndTheScrollTheTabs() async throws {
        let (window, grid) = grid([90, 90, 90])
        defer { window.close() }
        var seen: [String] = []
        grid.onCategory = { seen.append($0) }
        // Nine to a row, or where each category starts would be off.
        #expect(grid.collection.collectionViewLayout?.collectionViewContentSize.height == grid.top(of: 3))
        grid.scroll(to: "1")
        #expect(grid.contentView.bounds.minY == EmojiMetrics.heading + 10 * EmojiMetrics.button)
        grid.contentView.scroll(to: .zero)
        try await Task.sleep(for: .milliseconds(20))
        #expect(seen == ["1", "0"])
    }

    @Test func aCropStaysInThePictureAndKeepsWhatShows() throws {
        // Red on the left half, blue on the right, twice as wide as tall.
        let context = try #require(CGContext(
            data: nil, width: 200, height: 100, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
        context.setFillColor(red: 0, green: 0, blue: 1, alpha: 1)
        context.fill(CGRect(x: 100, y: 0, width: 100, height: 100))
        var crop = AvatarCrop(picture: try #require(context.makeImage()))
        #expect(crop.size == CGSize(width: 2, height: 1))
        #expect(crop.clamped(CGSize(width: 3, height: 3)) == CGSize(width: 0.5, height: 0))
        crop.offset = crop.clamped(CGSize(width: 3, height: 0))
        let bitmap = try #require(crop.png(side: 64).flatMap(NSBitmapImageRep.init(data:)))
        #expect(bitmap.pixelsWide == 64)
        let color = try #require(bitmap.colorAt(x: 60, y: 30))
        #expect(color.redComponent > 0.9 && color.blueComponent < 0.1)
    }

    @Test func aCardOpensFromAnAppKitViewAndGoes() async throws {
        let window = NSWindow(contentRect: NSRect(x: -3000, y: 200, width: 400, height: 300), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let anchor = NSView(frame: NSRect(x: 100, y: 20, width: 24, height: 24))
        window.contentView?.addSubview(anchor)
        var closed = 0
        var popup: PopoverPopup? = PopoverPopup()
        popup?.onClose = { closed += 1 }
        popup?.open(from: anchor) { SwiftUI.Text("One") }
        let card = try #require(window.childWindows?.first)
        #expect(popup?.isOpen == true)
        popup?.open(from: anchor, padding: 0) { EmojiPickerPanel { _ in } }
        #expect(window.childWindows == [card])
        popup?.close()
        popup?.close()
        #expect(closed == 1)
        // One let go of while its card is up takes the card with it.
        popup?.open(from: anchor) { SwiftUI.Text("Two") }
        popup = nil
        for _ in 0 ..< 100 where window.childWindows?.isEmpty == false { try await Task.sleep(for: .milliseconds(20)) }
        #expect(window.childWindows?.isEmpty != false)
    }
}
