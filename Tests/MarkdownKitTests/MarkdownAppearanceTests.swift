import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Application Markdown wrapping and surfaces")
struct MarkdownAppearanceTests {
    @Test("narrow table cells keep fitting English words whole and wrap oversized unbroken text")
    func wrapsTableWordsWithoutLosingLongTokens() throws {
        let phrase = "agent response recorded after completion"
        let token = String(repeating: "W", count: 80)
        let source = "| Key | Result |\n| --- | --- |\n| x | \(phrase) |\n| y | \(token) |"
        let projected = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: source))
        let table = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let storage = NSTextStorage(attributedString: table.makeLayoutContent(viewportWidth: 240))
        let manager = MarkdownTextLayoutManager()
        let container = NSTextContainer(containerSize: NSSize(width: 240, height: CGFloat.greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        manager.ensureLayout(for: container)
        let text = storage.string as NSString
        let phraseRange = text.range(of: phrase)
        #expect(line(for: phraseRange.location, manager: manager).minY < line(for: NSMaxRange(phraseRange) - 1, manager: manager).minY)
        for word in phrase.split(separator: " ") {
            let range = text.range(of: String(word), range: phraseRange)
            #expect(line(for: range.location, manager: manager).minY == line(for: NSMaxRange(range) - 1, manager: manager).minY)
        }
        let tokenRange = text.range(of: token)
        #expect(line(for: tokenRange.location, manager: manager).minY < line(for: NSMaxRange(tokenRange) - 1, manager: manager).minY)
        manager.enumerateLineFragments(forGlyphRange: manager.glyphRange(forCharacterRange: tokenRange, actualCharacterRange: nil)) { _, used, _, _, _ in
            #expect(used.minX >= 0)
            #expect(used.maxX <= 240)
        }
        #expect(storage.string == table.content.string)
        #expect(storage.attributedSubstring(from: tokenRange).markdownCopyText(in: NSRange(location: 0, length: tokenRange.length)) == token)
    }

    @Test("table outlines recover source colors and remain light on a transparent dark host")
    func matchesTableBorderContrast() throws {
        for (name, sourceBackground, sourceBorder, hostBackground) in [
            (NSAppearance.Name.aqua, CGFloat(255), CGFloat(238), CGFloat(248)),
            (.darkAqua, 13, 26, 30),
        ] {
            let appearance = try #require(NSAppearance(named: name))
            var color: NSColor?
            var layerColor: NSColor?
            appearance.performAsCurrentDrawingAppearance {
                color = MarkdownStyle.tableBorder.usingColorSpace(.sRGB)
                let viewport = MarkdownTableViewport()
                layerColor = viewport.layer?.borderColor.flatMap { NSColor(cgColor: $0)?.usingColorSpace(.sRGB) }
                #expect(viewport.layer?.borderWidth == 1)
                #expect(viewport.layer?.cornerRadius == 8)
            }
            let resolved = try #require(color)
            let actual = try #require(layerColor)
            #expect(abs(actual.alphaComponent - resolved.alphaComponent) < 0.0001)
            #expect(abs(actual.redComponent - resolved.redComponent) < 0.0001)
            let source = sourceBackground * (1 - resolved.alphaComponent) + resolved.redComponent * 255 * resolved.alphaComponent
            #expect(abs(source - sourceBorder) < 0.0001)
            let host = hostBackground * (1 - resolved.alphaComponent) + resolved.redComponent * 255 * resolved.alphaComponent
            #expect(name == .darkAqua ? host > hostBackground : host < hostBackground)
            #expect(abs(actual.redComponent - actual.greenComponent) < 0.0001)
            #expect(abs(actual.redComponent - actual.blueComponent) < 0.0001)
        }
    }

    @Test("expanded and collapsed code headers composite the source fill over the host while Vitesse stays in the body")
    func compositesCodeHeaderWithoutChangingVitesse() throws {
        for (name, hostGray, fillAlpha, bodyGray) in [
            (NSAppearance.Name.aqua, 255, CGFloat(0.015), 255),
            (.aqua, 248, 0.015, 255),
            (.darkAqua, 13, 0.02, 18),
            (.darkAqua, 30, 0.02, 18),
        ] {
            for collapsed in [false, true] {
                let fixture = try codeFixture(appearance: name, hostGray: hostGray, collapsed: collapsed)
                defer { fixture.window.close() }
                let raster = try snapshot(fixture.host)
                let frame = fixture.code.frame.offsetBy(dx: fixture.view.frame.minX, dy: fixture.view.frame.minY)
                let header = raster.gray(at: NSPoint(x: frame.midX, y: frame.minY + 16))
                let fillGray: CGFloat = name == .darkAqua ? 255 : 0
                let expected = CGFloat(hostGray) * (1 - fillAlpha) + fillGray * fillAlpha
                #expect(abs(header - expected) <= 1)
                #expect(fixture.code.block.source == "print(42)\n")
                if !collapsed {
                    let body = raster.gray(at: NSPoint(x: frame.midX, y: frame.minY + 40))
                    #expect(abs(body - CGFloat(bodyGray)) <= 1)
                    let viewport = try #require(fixture.view.subviews.compactMap { $0 as? MarkdownCodeViewport }.first)
                    #expect(viewport.textView.string == fixture.code.block.source)
                }
            }
        }
    }

    private func line(for character: Int, manager: NSLayoutManager) -> NSRect {
        manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: character), effectiveRange: nil)
    }

    private func codeFixture(appearance: NSAppearance.Name, hostGray: Int, collapsed: Bool) throws -> (window: NSWindow, host: MarkdownSurfaceHostView, view: MarkdownSelectableTextView, code: MarkdownCodeBlockLayout) {
        _ = NSApplication.shared
        let content = NSMutableAttributedString(attributedString: MarkdownRenderer().attributedString(from: "```swift\nprint(42)\n```"))
        MarkdownCodeProjection.apply(to: content, collapsedCodeBlocks: collapsed ? [0] : [])
        let view = MarkdownSelectableTextView(frame: NSRect(x: 16, y: 16, width: 320, height: 150), textContainer: nil)
        view.textContainer?.containerSize = NSSize(width: 320, height: CGFloat.greatestFiniteMagnitude)
        view.textStorage?.setAttributedString(content)
        let host = MarkdownSurfaceHostView(frame: NSRect(x: 0, y: 0, width: 352, height: 182), gray: hostGray)
        let window = NSWindow(contentRect: host.bounds, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = try #require(NSAppearance(named: appearance))
        window.contentView = host
        host.addSubview(view)
        host.layoutSubtreeIfNeeded()
        let manager = try #require(view.layoutManager as? MarkdownTextLayoutManager)
        let container = try #require(view.textContainer)
        let code = try #require(manager.codeBlockLayouts(in: container).first)
        return (window, host, view, code)
    }

    private func snapshot(_ host: NSView) throws -> MarkdownSurfaceRaster {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(data: nil, width: Int(host.bounds.width), height: Int(host.bounds.height), bitsPerComponent: 8,
                                            bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.translateBy(x: 0, y: host.bounds.height)
        context.scaleBy(x: 1, y: -1)
        let graphics = NSGraphicsContext(cgContext: context, flipped: true)
        host.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = graphics
            host.displayIgnoringOpacity(host.bounds, in: graphics)
            NSGraphicsContext.restoreGraphicsState()
        }
        let data = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        return MarkdownSurfaceRaster(bytes: Array(UnsafeBufferPointer(start: data, count: context.height * context.bytesPerRow)), rowBytes: context.bytesPerRow)
    }
}

@MainActor
private final class MarkdownSurfaceHostView: NSView {
    let gray: Int
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    init(frame: NSRect, gray: Int) {
        self.gray = gray
        super.init(frame: frame)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ dirtyRect: NSRect) {
        let component = CGFloat(gray) / 255
        NSColor(srgbRed: component, green: component, blue: component, alpha: 1).setFill()
        NSBezierPath(rect: dirtyRect).fill()
    }
}

private struct MarkdownSurfaceRaster {
    let bytes: [UInt8]
    let rowBytes: Int

    func gray(at point: NSPoint) -> CGFloat {
        CGFloat(bytes[Int(point.y) * rowBytes + Int(point.x) * 4])
    }
}
