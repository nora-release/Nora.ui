import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Native Markdown link hover")
struct MarkdownLinkHoverTests {
    @Test("only the pointed link changes color while selection, opening and other temporary attributes remain intact")
    func highlightsOnlyPointedLink() throws {
        let (view, window) = makeView("Start [Alpha](https://one.example) / [Beta](https://two.example) finish")
        defer { window.close() }
        let storage = try #require(view.textStorage)
        let manager = try #require(view.layoutManager)
        let alpha = (view.string as NSString).range(of: "Alpha")
        let beta = (view.string as NSString).range(of: "Beta")
        let original = NSAttributedString(attributedString: storage)
        manager.addTemporaryAttribute(.foregroundColor, value: NSColor.orange, forCharacterRange: alpha)
        manager.addTemporaryAttribute(.backgroundColor, value: NSColor.yellow, forCharacterRange: alpha)
        manager.addTemporaryAttribute(.foregroundColor, value: NSColor.green, forCharacterRange: NSRange(location: 0, length: 3))
        let betaColor = manager.temporaryAttribute(.foregroundColor, atCharacterIndex: beta.location, effectiveRange: nil) as? NSColor
        let selection = NSRange(location: 0, length: 3)
        view.setSelectedRange(selection)
        let role = view.accessibilityRole()
        var opened: [URL] = []
        view.onOpenLink = { opened.append($0) }

        view.mouseMoved(with: try event(view: view, character: alpha.location + 1))
        #expect(temporaryColor(view, at: alpha.location) == MarkdownStyle.linkHover)
        #expect(temporaryColor(view, at: beta.location) == betaColor)
        #expect(temporaryColor(view, at: 0) == .green)
        #expect(manager.temporaryAttribute(.backgroundColor, atCharacterIndex: alpha.location, effectiveRange: nil) as? NSColor == .yellow)
        #expect(view.selectedRange() == selection && view.selectedText == "Sta")
        #expect(view.accessibilityRole() == role)
        let url = try #require(URL(string: "https://one.example"))
        #expect(view.textView(view, clickedOnLink: url, at: alpha.location))
        #expect(opened == [url])
        #expect(storage.isEqual(to: original))

        let next = try event(view: view, character: beta.location + 1)
        view.mouseMoved(with: next)
        #expect(temporaryColor(view, at: alpha.location) == .orange)
        #expect(temporaryColor(view, at: beta.location) == MarkdownStyle.linkHover)
        view.mouseExited(with: try exitEvent(view: view, character: beta.location + 1))
        #expect(temporaryColor(view, at: beta.location) == betaColor)
        #expect(temporaryColor(view, at: alpha.location) == .orange)
        #expect(view.selectedRange() == selection && storage.isEqual(to: original))
    }

    @Test("a wrapped link highlights its formatted label across lines and trailing whitespace does not count as a hit")
    func distinguishesWrappedLinkAndWhitespace() throws {
        let (view, window) = makeView("[First **bold** second third fourth fifth sixth seventh eighth ninth tenth](https://example.com)", width: 180)
        defer { window.close() }
        let storage = try #require(view.textStorage)
        let manager = try #require(view.layoutManager)
        let container = try #require(view.textContainer)
        var range = NSRange()
        _ = try #require(storage.attribute(.link, at: 0, longestEffectiveRange: &range, in: NSRange(location: 0, length: storage.length)))
        let last = NSMaxRange(range) - 2
        let firstPoint = try point(view: view, character: range.location + 1)
        let lastPoint = try point(view: view, character: last)
        #expect(lastPoint.y > firstPoint.y)
        view.mouseMoved(with: try event(view: view, point: lastPoint))
        #expect(temporaryColor(view, at: range.location) == MarkdownStyle.linkHover)
        #expect(temporaryColor(view, at: (view.string as NSString).range(of: "bold").location) == MarkdownStyle.linkHover)

        let glyph = manager.glyphIndexForCharacter(at: last)
        let line = manager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
        let blank = NSPoint(x: min(view.bounds.width - 2, view.textContainerOrigin.x + line.maxX + 12), y: lastPoint.y)
        #expect(blank.x > view.textContainerOrigin.x + line.maxX)
        #expect(manager.glyphIndex(for: NSPoint(x: blank.x - view.textContainerOrigin.x, y: blank.y - view.textContainerOrigin.y), in: container) < manager.numberOfGlyphs)
        view.mouseMoved(with: try event(view: view, point: blank))
        #expect(temporaryColor(view, at: range.location) != MarkdownStyle.linkHover)
    }

    @Test("editing, replacing content, switching appearance and removing a view clear its old hover")
    func clearsHoverOnContentAndAppearanceChanges() throws {
        let (view, window) = makeView("[Initial](https://one.example)")
        defer { window.close() }
        let storage = try #require(view.textStorage)
        view.mouseMoved(with: try event(view: view, character: 1))
        #expect(temporaryColor(view, at: 1) == MarkdownStyle.linkHover)
        storage.replaceCharacters(in: NSRange(location: 0, length: 0), with: "Prefix ")
        for index in 0..<storage.length { #expect(temporaryColor(view, at: index) != MarkdownStyle.linkHover) }

        let replacement = MarkdownRenderer().attributedString(from: "[Replacement](https://two.example)")
        storage.setAttributedString(replacement)
        view.needsLayout = true
        view.layoutSubtreeIfNeeded()
        view.mouseMoved(with: try event(view: view, character: 1))
        #expect(temporaryColor(view, at: 1) == MarkdownStyle.linkHover)
        view.appearance = NSAppearance(named: .darkAqua)
        view.viewDidChangeEffectiveAppearance()
        #expect(temporaryColor(view, at: 1) != MarkdownStyle.linkHover)
        view.mouseMoved(with: try event(view: view, character: 1))
        #expect(temporaryColor(view, at: 1) == MarkdownStyle.linkHover)
        view.removeFromSuperview()
        #expect(temporaryColor(view, at: 1) != MarkdownStyle.linkHover)
        #expect(storage.isEqual(to: replacement))
    }

    @Test("actual link pixels use the source default and hover colors in both appearances")
    func rendersHoverColor() throws {
        for appearance in [NSAppearance.Name.aqua, .darkAqua] {
            let (view, window) = makeView("[Native hover color](https://example.com)")
            defer { window.close() }
            view.appearance = NSAppearance(named: appearance)
            view.drawsBackground = true
            view.backgroundColor = MarkdownStyle.surface
            #expect(try matchingPixels(view: view, color: MarkdownStyle.link) > 2)
            view.mouseMoved(with: try event(view: view, character: 2))
            #expect(try matchingPixels(view: view, color: MarkdownStyle.linkHover) > 2)
            view.mouseExited(with: try exitEvent(view: view, character: 2))
            #expect(try matchingPixels(view: view, color: MarkdownStyle.link) > 2)
        }
    }

    private func makeView(_ source: String, width: CGFloat = 500) -> (MarkdownSelectableTextView, NSWindow) {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width + 40, height: 340), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let view = MarkdownSelectableTextView(frame: NSRect(x: 20, y: 20, width: width, height: 300), textContainer: nil)
        view.textContainerInset = NSSize(width: 1, height: 0)
        view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: source))
        window.contentView?.addSubview(view)
        view.layoutSubtreeIfNeeded()
        return (view, window)
    }

    private func temporaryColor(_ view: MarkdownSelectableTextView, at index: Int) -> NSColor? {
        view.layoutManager?.temporaryAttribute(.foregroundColor, atCharacterIndex: index, effectiveRange: nil) as? NSColor
    }

    private func point(view: MarkdownSelectableTextView, character: Int) throws -> NSPoint {
        let manager = try #require(view.layoutManager)
        let container = try #require(view.textContainer)
        manager.ensureLayout(for: container)
        let glyph = manager.glyphIndexForCharacter(at: character)
        let rect = manager.boundingRect(forGlyphRange: NSRange(location: glyph, length: 1), in: container)
        return NSPoint(x: view.textContainerOrigin.x + rect.midX, y: view.textContainerOrigin.y + rect.midY)
    }

    private func event(view: MarkdownSelectableTextView, character: Int) throws -> NSEvent {
        try event(view: view, point: point(view: view, character: character))
    }

    private func event(view: MarkdownSelectableTextView, point: NSPoint) throws -> NSEvent {
        try #require(NSEvent.mouseEvent(with: .mouseMoved, location: view.convert(point, to: nil), modifierFlags: [], timestamp: 0,
                                       windowNumber: view.window?.windowNumber ?? 0, context: nil, eventNumber: 0, clickCount: 0, pressure: 0))
    }

    private func exitEvent(view: MarkdownSelectableTextView, character: Int) throws -> NSEvent {
        let location = view.convert(try point(view: view, character: character), to: nil)
        return try #require(NSEvent.enterExitEvent(with: .mouseExited, location: location, modifierFlags: [], timestamp: 0,
                                                 windowNumber: view.window?.windowNumber ?? 0, context: nil,
                                                 eventNumber: 0, trackingNumber: 0, userData: nil))
    }

    private func matchingPixels(view: MarkdownSelectableTextView, color: NSColor) throws -> Int {
        let dimensions = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(data: nil, width: dimensions.pixelsWide, height: dimensions.pixelsHigh,
                                            bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.scaleBy(x: CGFloat(dimensions.pixelsWide) / view.bounds.width, y: CGFloat(dimensions.pixelsHigh) / view.bounds.height)
        if view.isFlipped {
            context.translateBy(x: 0, y: view.bounds.height)
            context.scaleBy(x: 1, y: -1)
        }
        let graphics = NSGraphicsContext(cgContext: context, flipped: view.isFlipped)
        var resolved: NSColor?
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            resolved = color.usingColorSpace(.sRGB)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = graphics
            view.displayIgnoringOpacity(view.bounds, in: graphics)
            NSGraphicsContext.restoreGraphicsState()
        }
        let target = try #require(resolved)
        // Read the explicitly sRGB samples without an additional color space conversion.
        let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        var count = 0
        for y in 0..<context.height {
            for x in 0..<context.width {
                let offset = y * context.bytesPerRow + x * 4
                guard pixels[offset + 3] > 230 else { continue }
                if abs(CGFloat(pixels[offset]) / 255 - target.redComponent) < 0.08,
                   abs(CGFloat(pixels[offset + 1]) / 255 - target.greenComponent) < 0.08,
                   abs(CGFloat(pixels[offset + 2]) / 255 - target.blueComponent) < 0.08 { count += 1 }
            }
        }
        return count
    }
}
