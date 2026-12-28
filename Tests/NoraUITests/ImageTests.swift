import AppKit
import SwiftUI
import Testing
import UniformTypeIdentifiers
@testable import NoraUI

@MainActor
struct ImageTests {
    private static func picture(_ width: Int, _ height: Int) -> NSImage {
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return NSImage(cgImage: context.makeImage()!, size: NSSize(width: width, height: height))
    }

    private static func png(_ width: Int, _ height: Int) -> Data { ImageAsset(image: picture(width, height)).png()! }

    // MARK: Its size

    @Test func aSizeLeftOutFollowsThePicture() {
        let natural = CGSize(width: 400, height: 200)
        #expect(ImageBox().size(natural: natural, available: 1000) == natural)
        #expect(ImageBox().size(natural: natural, available: 100) == CGSize(width: 100, height: 50))
        #expect(ImageBox(width: 320).size(natural: natural, available: 1000) == CGSize(width: 320, height: 160))
        #expect(ImageBox(width: 320).size(natural: natural, available: 200) == CGSize(width: 200, height: 100))
        #expect(ImageBox(height: 50).size(natural: natural, available: 1000) == CGSize(width: 100, height: 50))
        #expect(ImageBox(width: 80, height: 80).size(natural: natural, available: 1000) == CGSize(width: 80, height: 80))
        #expect(ImageBox(maxHeight: 100).size(natural: natural, available: 1000) == CGSize(width: 200, height: 100))
        #expect(ImageBox(minWidth: 500).size(natural: natural, available: 1000).width == 500)
        #expect(ImageBox(width: 80, height: 60).size(natural: nil, available: nil) == CGSize(width: 80, height: 60))
    }

    @Test func aPictureIsDrawnInStepsNoLargerThanItself() {
        let natural = CGSize(width: 4000, height: 2000)
        #expect(ImagePictureView.side(of: natural, in: CGSize(width: 100, height: 100), fit: .cover, scale: 2) == 512)
        #expect(ImagePictureView.side(of: natural, in: CGSize(width: 100, height: 100), fit: .contain, scale: 2) == 256)
        #expect(ImagePictureView.side(of: CGSize(width: 90, height: 40), in: CGSize(width: 900, height: 400), fit: .cover, scale: 2) == 90)
        #expect(ImagePictureView.side(of: natural, in: .zero, fit: .cover, scale: 2) == 0)
    }

    // MARK: Reading it

    @Test func aDataAddressAFileAndADrawingAreRead() async throws {
        let data = Self.png(30, 20)
        let asset = try await ImageLoader.load(.address("data:image/png;base64," + data.base64EncodedString()))
        #expect(asset.pixelSize == CGSize(width: 30, height: 20))
        #expect(asset.type == .png)
        #expect(asset.picture(upTo: 15)?.width == 15)

        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: file) }
        try data.write(to: file)
        #expect(try await ImageLoader.load(ImageSource(file)).pixelSize.width == 30)

        let svg = "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='40' height='10'%3E%3Crect width='40' height='10' fill='red'/%3E%3C/svg%3E"
        let drawing = try await ImageLoader.load(.address(svg))
        #expect(drawing.pixelSize == CGSize(width: 40, height: 10))
        #expect(drawing.picture(upTo: 40) != nil)
    }

    @Test func aPictureDrawnByCodeIsDrawnOnTheMainThread() async throws {
        let drawn = NSImage(size: NSSize(width: 40, height: 20), flipped: false) { rect in
            MainActor.assumeIsolated { NSColor.red.setFill() }
            rect.fill()
            return true
        }
        let asset = try await ImageLoader.load(.image(drawn))
        let picture = await Task.detached { asset.picture() }.value
        #expect(picture.map { CGFloat($0.width) } == asset.pixelSize.width)
        #expect(asset.pixelSize.width == asset.pixelSize.height * 2)
    }

    @Test func aPictureOfYourOwnIsReadWhenItIsAskedFor() async throws {
        let data = Self.png(30, 20)
        let source = ImageSource.provided(ImageProvider(id: "a", name: "Lake") { data })
        #expect(try await ImageLoader.load(source).data == data)
        #expect(ImageViewerModel.fileName(source, alt: "", type: .png) == "Lake.png")
        #expect(source == .provided(ImageProvider(id: "a", name: "Other") { Data() }))
    }

    @Test func aStandInShowsUntilThePictureIsRead() async throws {
        let model = ImageViewerModel()
        let data = Self.png(400, 200)
        let sources = [ImageProvider(id: "a", name: "a") { data }, ImageProvider(id: "b", name: "b") { throw CancellationError() }]
        model.begin(sources.map { ImagePreviewItem(.provided($0), standIn: Self.picture(40, 20)) }, at: 0, pixelRatio: 2)
        defer { model.end() }
        #expect(model.viewport.natural == CGSize(width: 40, height: 20))
        for _ in 0 ..< 100 where model.viewport.natural.width == 40 { try await Task.sleep(for: .milliseconds(20)) }
        #expect(model.viewport.natural == CGSize(width: 400, height: 200))
        model.go(1)
        #expect(model.viewport.natural.width == 40)
        #expect(model.failed.isEmpty)
    }

    @Test func whatIsNoPictureFails() async {
        for address in ["/nowhere.png", "data:text/plain,hello", "nonsense", "data:"] {
            await #expect(throws: (any Error).self) { try await ImageLoader.load(.address(address)) }
        }
    }

    @Test func aMovingPictureKeepsItsTimes() throws {
        let data = NSMutableData()
        let file = try #require(CGImageDestinationCreateWithData(data, UTType.gif.identifier as CFString, 2, nil))
        for seconds in [0.2, 0.0] {
            let times = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: seconds]] as CFDictionary
            CGImageDestinationAddImage(file, try #require(ImageAsset(image: Self.picture(20, 20)).picture()), times)
        }
        #expect(CGImageDestinationFinalize(file))
        let asset = try #require(ImageAsset(data: data as Data))
        #expect(asset.isAnimated)
        #expect(asset.frames(upTo: 20).map(\.seconds) == [0.2, 0.1])
        #expect(abs(ImagePictureView.animation(asset.frames(upTo: 20).map { ImageFrame(picture: $0.picture, seconds: $0.seconds) }).duration - 0.3) < 0.001)
    }

    // MARK: Opening it

    @Test func anImagesOwnSettingWinsOverItsGroups() throws {
        let group = ImagePreviewSetting.on(ImagePreviewOptions(defaultZoom: .actual, maxScale: 4))
        #expect(ImagePreviewSetting.resolve(group: nil, image: nil) != nil)
        #expect(ImagePreviewSetting.resolve(group: false, image: nil) == nil)
        #expect(ImagePreviewSetting.resolve(group: group, image: false) == nil)
        #expect(ImagePreviewSetting.resolve(group: false, image: true) != nil)
        let both = try #require(ImagePreviewSetting.resolve(group: group, image: .on(ImagePreviewOptions(maxScale: 16))))
        #expect(both.maxScale == 16)
        #expect(both.defaultZoom == .actual)
    }

    @Test func imagesAreGoneThroughAsTheyAreRead() {
        // Up from the foot: b and c in the upper row, c a little lower, then a.
        let places = [
            ("a", CGRect(x: 0, y: 0, width: 50, height: 50)), ("c", CGRect(x: 60, y: 90, width: 50, height: 50)),
            ("b", CGRect(x: 0, y: 100, width: 50, height: 50)),
        ].map { (id: $0.0, frame: $0.1) }
        #expect(ImagePreviewGroupModel.reading(places).map(\.id) == ["b", "c", "a"])
    }

    @Test func aClosureAfterItIsItsActions() {
        let image = NoraUI.Image("/nowhere.png") { SwiftUI.Text("Delete") }
        #expect(type(of: image) == NoraUI.Image<SwiftUI.Text>.self)
    }

    // MARK: Zooming

    private var large: ImageViewport {
        ImageViewport(stage: CGSize(width: 848, height: 648), natural: CGSize(width: 1600, height: 1200))
    }

    @Test func aPictureFitsAndIsNotMadeLargerToDoSo() {
        #expect(large.fitted == CGSize(width: 800, height: 600))
        #expect(large.actualZoom == 2)
        #expect(large.percentage == 50)
        var small = ImageViewport(stage: CGSize(width: 848, height: 648), natural: CGSize(width: 80, height: 60))
        #expect(small.fitted == CGSize(width: 80, height: 60))
        #expect(!small.canToggleActualSize)
        small.fillsStage = true
        #expect(small.fitted == CGSize(width: 800, height: 600))
    }

    @Test func itOpensAtTheZoomThatShowsMost() {
        #expect(large.openingZoom(.auto, threshold: 2, pixelRatio: 1) == 2)
        #expect(large.openingZoom(.auto, threshold: 2, pixelRatio: 2) == 1)
        #expect(large.openingZoom(.auto, threshold: 1.5, pixelRatio: 1) == 1)
        #expect(large.openingZoom(.actual, threshold: 2, pixelRatio: 2) == 2)
        #expect(large.openingZoom(.fit, threshold: 2, pixelRatio: 1) == 1)
    }

    @Test func zoomingKeepsThePointUnderThePointer() {
        var viewport = large
        let anchor = CGPoint(x: 200, y: -100)
        func under(_ viewport: ImageViewport) -> CGPoint {
            CGPoint(x: (anchor.x - viewport.offset.width) / viewport.zoom, y: (anchor.y - viewport.offset.height) / viewport.zoom)
        }
        let before = under(viewport)
        viewport.zoom(to: 3, around: anchor)
        #expect(abs(under(viewport).x - before.x) < 0.001 && abs(under(viewport).y - before.y) < 0.001)
        viewport.zoom(to: 100)
        #expect(viewport.zoom == 8)
        viewport.zoom(to: 0.1)
        #expect(viewport.zoom == 1)
        #expect(viewport.offset == .zero)
    }

    @Test func itsEdgesStopAtTheStages() {
        var viewport = large
        viewport.zoom(to: 2)
        viewport.pan(by: CGSize(width: 5000, height: -5000))
        #expect(viewport.frame.minX == 0)
        #expect(viewport.frame.maxY == 648)
    }

    @Test func onItsSideItFitsTheOtherWay() {
        var viewport = large
        viewport.turn.quarters = -1
        #expect(viewport.fitted == CGSize(width: 450, height: 600))
        #expect(!viewport.turn.isClean)
        viewport.turn.quarters = -4
        #expect(viewport.turn.isClean)
    }

    @Test func scrollingDownClosesOnlyWhenItDidNotZoomFirst() {
        var wheel = ImageWheelDismiss()
        let scrolls: [(down: CGFloat, isAtFit: Bool, canClose: Bool, time: TimeInterval)] = [
            (60, true, true, 0), (60, true, true, 0.1), (500, false, true, 5), (500, true, true, 5.1), (500, true, true, 5.5), (500, true, false, 9),
        ]
        let closed = scrolls.map { wheel.scrolled(down: $0.down, isAtFit: $0.isAtFit, canClose: $0.canClose, at: $0.time) }
        #expect(closed == [false, true, false, false, true, false])
    }

    // MARK: The viewer

    private func viewer(_ count: Int = 3, _ body: (ImagePreview, ImageViewerModel, NSWindow) async throws -> Void) async throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: -3000, y: 100, width: 848, height: 648), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let preview = ImagePreview()
        let thumbnail = NSView(frame: NSRect(x: 10, y: 10, width: 60, height: 40))
        window.contentView?.addSubview(thumbnail)
        let items = (0 ..< count).map {
            ImagePreviewItem(.image(Self.picture(1600, 1200)), alt: "Picture \($0)", options: ImagePreviewOptions(defaultZoom: .fit), thumbnail: thumbnail)
        }
        preview.open(items, at: 0, in: window)
        try await Task.sleep(for: .milliseconds(60))
        try await body(preview, preview.model, window)
        preview.tearDown()
        #expect(thumbnail.alphaValue == 1)
    }

    private func key(_ code: UInt16, _ text: String) throws -> NSEvent {
        try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
            characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: code
        ))
    }

    @Test func theViewerCoversItsWindowAndGoesThroughThePictures() async throws {
        try await viewer { preview, model, window in
            #expect(preview.isOpen)
            #expect(window.childWindows?.first?.frame == window.frame)
            #expect(model.items[0].thumbnail?.alphaValue == 0)
            #expect(model.viewport.fitted == CGSize(width: 800, height: 600))
            model.turn(1)
            try #expect(model.take(key: key(124, "")))
            #expect(model.index == 1)
            #expect(model.viewport.turn.isClean)
            model.go(1)
            model.go(1)
            #expect(model.index == 2)
        }
    }

    @Test func aPictureLargerThanTheStageStaysOffTheOnesBesideIt() async throws {
        try await viewer { _, model, _ in
            model.go(1)
            model.zoom(to: 4, animated: false)
            let stage = try #require(model.stage)
            let pages = try #require(stage.strip.sublayers).sorted { $0.frame.minX < $1.frame.minX }
            #expect(pages.map(\.frame.minX) == [0, 848, 1696])
            #expect(pages.allSatisfy { $0.masksToBounds && $0.frame.size == CGSize(width: 848, height: 648) })
            #expect(pages[1].sublayers?.first?.frame.width == 3200)
        }
    }

    @Test func escapePutsThePictureBackBeforeItCloses() async throws {
        try await viewer(1) { preview, model, _ in
            var closed = 0
            preview.onClose = { closed += 1 }
            try #expect(model.take(key: key(24, "+")))
            #expect(model.viewport.zoom == 1.5)
            try #expect(model.take(key: key(53, "\u{1B}")))
            #expect(model.viewport.zoom == 1)
            #expect(preview.isOpen)
            try #expect(model.take(key: key(53, "\u{1B}")))
            #expect(!preview.isOpen)
            for _ in 0 ..< 100 where closed == 0 { try await Task.sleep(for: .milliseconds(50)) }
            #expect(closed == 1)
        }
    }

    @Test func thePictureIsCopiedAsAPNG() async throws {
        try await viewer(1) { _, model, _ in
            let pasteboard = NSPasteboard(name: .init("ImageTests.\(UUID().uuidString)"))
            defer { pasteboard.releaseGlobally() }
            await model.copy(to: pasteboard)
            let bitmap = try #require(pasteboard.data(forType: .png).flatMap(NSBitmapImageRep.init(data:)))
            #expect(bitmap.pixelsWide == 1600)
        }
    }

    @Test func aFileIsNamedAfterItsAddress() {
        #expect(ImageViewerModel.fileName("https://a.com/b/wave.jpg?x=1", alt: "", type: .jpeg) == "wave.jpg")
        #expect(ImageViewerModel.fileName("https://a.com/id/800", alt: "Lake", type: .jpeg) == "800.jpg")
        #expect(ImageViewerModel.fileName("data:image/png;base64,AA", alt: "A/B", type: .png) == "A-B.png")
        #expect(ImageViewerModel.fileName(.image(NSImage()), alt: "", type: .png) == "image.png")
    }
}
