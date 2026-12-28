import AppKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct ImageSelectTests {
    private static let img = ImageSource.image(NSImage(size: NSSize(width: 8, height: 8), flipped: false) { _ in true })

    private let options = [
        ImageSelectItem(value: "light", label: "Light", img: img, icon: .sun03),
        ImageSelectItem(value: "dark", label: "Dark", img: img, icon: .moon02),
        ImageSelectItem(value: "auto", label: "Auto", img: img),
    ]

    // MARK: What it is read out as

    @Test func aPictureIsReadOutAsWhatItShowsThenItsLabel() {
        #expect(ImageSelectItem(value: 1, label: "Lake", img: Self.img).name == "Lake")
        #expect(ImageSelectItem(value: 1, img: Self.img, alt: "Mountain lake").name == "Mountain lake")
        #expect(ImageSelectItem(value: 1, label: "Lake", img: Self.img, alt: "Mountains").name == "Mountains, Lake")
        #expect(ImageSelectItem(value: "a", label: "", img: Self.img).name == "a")
    }

    @Test func aTooltipSaysWhatAPictureWithNoLabelShows() {
        #expect(ImageSelectItem(value: 1, img: Self.img, alt: "Mountain lake").tooltip == "Mountain lake")
        #expect(ImageSelectItem(value: 1, label: "Lake", img: Self.img, alt: "Mountain lake").tooltip == nil)
        #expect(ImageSelectItem(value: 1, img: Self.img).tooltip == nil)
    }

    // MARK: Choosing

    @Test func onlyANewChoiceIsTold() async throws {
        var value = "light"
        var told: [String] = []
        let host = PressHost {
            ImageSelect(
                options: options, value: Binding { value } set: { value = $0 }, width: 60, height: 40, onChange: { told.append($0) }
            )
        }
        defer { host.close() }
        #expect(try await host.element("Light").isSelected)
        try await host.press("Light")
        #expect(told.isEmpty)
        try await host.press("Dark")
        #expect(value == "dark" && told == ["dark"])
    }

    @Test func itKeepsItsOwnChoice() async throws {
        var told: [String] = []
        let host = PressHost { ImageSelect(options: options, width: 60, height: 40, onChange: { told.append($0) }) }
        defer { host.close() }
        for label in ["Light", "Dark", "Auto"] { #expect(try await !host.element(label).isSelected) }
        try await host.press("Auto")
        #expect(try await host.element("Auto").isSelected)
        #expect(try await !host.element("Light").isSelected)
        #expect(told == ["auto"])
    }

    @Test func nothingIsChosenWhileItIsDisabled() async throws {
        var told: [String] = []
        let host = PressHost {
            ImageSelect(options: options, defaultValue: "light", width: 60, height: 40, onChange: { told.append($0) }).disabled(true)
        }
        defer { host.close() }
        let dark = try await host.element("Dark")
        #expect(!dark.isEnabled)
        _ = dark.press()
        try await Task.sleep(for: .milliseconds(60))
        #expect(told.isEmpty)
    }

    // MARK: Its size

    private func size(_ view: some View, across room: CGFloat) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: room, height: 1000))
    }

    @Test func itIsAsWideAsItsPicturesAndWrapsThem() {
        let photos = (0 ..< 3).map { ImageSelectItem(value: $0, img: Self.img) }
        let select = ImageSelect(options: photos)
        #expect(size(select, across: 1000) == CGSize(width: 464, height: 86))
        #expect(size(select, across: 463) == CGSize(width: 304, height: 188))
        // No narrower than a picture.
        #expect(size(select, across: 100) == CGSize(width: 144, height: 290))
    }

    @Test func aLabelLongerThanItsPictureMakesRoomForItself() {
        let long = ImageSelect(options: [ImageSelectItem(value: 0, label: "Follow the system's appearance", img: Self.img)], width: 40, height: 40)
        let wide = size(long, across: 1000), narrow = size(long, across: 80)
        #expect(wide.width > 150)
        #expect(narrow.width <= 80 && narrow.height > wide.height)
    }

    @Test func aFormsRowGivesItItsOwnWidth() {
        var width: CGFloat = 0
        let host = NSHostingView(rootView: FormField(label: "Appearance") {
            ImageSelect(options: options).onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        }.frame(width: 800))
        host.frame = NSRect(x: 0, y: 0, width: 800, height: 200)
        host.layoutSubtreeIfNeeded()
        #expect(width == 464)
    }
}
