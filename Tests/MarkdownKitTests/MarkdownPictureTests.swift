import AppKit
import ContentKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("A picture in a document")
struct MarkdownPictureTests {
    /// A picture 420 by 84, as a file.
    private func file() throws -> URL {
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 420, pixelsHigh: 84, bitsPerSample: 8, samplesPerPixel: 4,
                                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        try #require(bitmap.representation(using: .png, properties: [:])).write(to: url)
        return url
    }

    private func shown(_ source: String, width: CGFloat = 400) async throws -> (MarkdownDocumentView, MarkdownMediaView) {
        let document = MarkdownDocumentView(frame: NSRect(x: 0, y: 0, width: width, height: 400))
        document.configure(source: source)
        for _ in 0 ..< 200 {
            document.layoutSubtreeIfNeeded()
            if let view = media(in: document), !view.isLoading {
                try await Task.sleep(for: .milliseconds(20))
                document.layoutSubtreeIfNeeded()
                return (document, view)
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        throw CocoaError(.fileReadUnknown)
    }

    private func media(in view: NSView) -> MarkdownMediaView? {
        view as? MarkdownMediaView ?? view.subviews.lazy.compactMap { media(in: $0) }.first
    }

    @Test("is drawn as large as it is asked to be, before and after it loads")
    func size() async throws {
        let url = try file()
        defer { try? FileManager.default.removeItem(at: url) }
        for (attributes, size) in [(#"width="140" height="28""#, NSSize(width: 140, height: 28)), (#"width="210""#, NSSize(width: 210, height: 42)),
                                   (#"height="21""#, NSSize(width: 105, height: 21)), (#"width="50%""#, NSSize(width: 200, height: 40)),
                                   (#"width="900""#, NSSize(width: 400, height: 80)), ("", NSSize(width: 400, height: 80))] {
            let (_, view) = try await shown("a\n\n<img src=\"\(url.path)\" \(attributes)>\n\nb")
            #expect(view.isImageAvailable && abs(view.frame.width - size.width) < 1 && abs(view.frame.height - size.height) < 1, "\(attributes): \(view.frame)")
        }
        let asked = MediaAttachment(id: "a", name: "a", source: "/none", kind: .image, size: MediaSize(width: .points(140), height: 28))
        #expect(MarkdownMediaView.size(for: asked, width: 400) == NSSize(width: 140, height: 28))
    }

    @Test("opens its link, even when it could not be loaded")
    func link() async throws {
        let url = try file()
        defer { try? FileManager.default.removeItem(at: url) }
        for source in [url.path, "/none.png"] {
            let (document, view) = try await shown("[![A](\(source))](https://e.com/x)")
            var opened: [URL] = []
            document.onOpenLink = { opened.append($0) }
            let image = try #require(view.subviews.lazy.compactMap { $0 as? MarkdownPreviewImageView }.first)
            #expect(image.accessibilityRole() == .link && image.toolTip == "https://e.com/x")
            #expect(image.accessibilityPerformPress())
            #expect(opened == [URL(string: "https://e.com/x")])
        }
    }
}
