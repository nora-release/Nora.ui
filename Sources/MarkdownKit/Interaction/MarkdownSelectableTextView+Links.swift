import AppKit

private let linkHoverOriginalForeground = NSAttributedString.Key("MarkdownLinkHoverOriginalForeground")

@MainActor
final class MarkdownLinkHoverState {
    var range: NSRange?
    var point: NSPoint?
    var tracking: NSTrackingArea?
}

extension MarkdownSelectableTextView {
    func handleFootnoteLink(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "markdown-footnote" else { return false }
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.query = nil
        components?.fragment = nil
        guard let anchor = components?.url?.absoluteString else { return true }
        var root = self
        var visited: Set<ObjectIdentifier> = [ObjectIdentifier(root)]
        while let parent = root.embeddedSelectionParent as? MarkdownSelectableTextView, visited.insert(ObjectIdentifier(parent)).inserted { root = parent }
        if let parent = root.embeddedSelectionParent, !(parent is MarkdownSelectableTextView) {
            return parent.handleFootnoteLink(url)
        }
        guard let (view, range) = root.footnoteTarget(anchor) else { return true }
        if let parent = view.embeddedSelectionParent, let parentRange = view.embeddedSelectionRange {
            parent.scrollRangeToVisible(NSRange(location: parentRange.location, length: min(1, parentRange.length)))
        }
        view.scrollRangeToVisible(range)
        return true
    }

    private func footnoteTarget(_ anchor: String) -> (MarkdownSelectableTextView, NSRange)? {
        var match: NSRange?
        textStorage?.enumerateAttribute(.markdownFootnoteAnchor, in: NSRange(location: 0, length: textStorage?.length ?? 0)) { value, range, stop in
            guard value as? String == anchor else { return }
            match = range
            stop.pointee = true
        }
        if let match, textStorage?.attribute(.markdownEmbeddedTable, at: match.location, effectiveRange: nil) == nil { return (self, match) }
        for child in subviews {
            if let target = footnoteTarget(in: child, anchor: anchor) { return target }
        }
        return match.map { (self, $0) }
    }

    private func footnoteTarget(in view: NSView, anchor: String) -> (MarkdownSelectableTextView, NSRange)? {
        if let textView = view as? MarkdownSelectableTextView { return textView.footnoteTarget(anchor) }
        for child in view.subviews {
            if let target = footnoteTarget(in: child, anchor: anchor) { return target }
        }
        return nil
    }

    func configureLinkHover() {
        guard let textStorage else { return }
        NotificationCenter.default.addObserver(self, selector: #selector(linkContentDidChange), name: NSTextStorage.didProcessEditingNotification, object: textStorage)
    }

    @objc private func linkContentDidChange(_: Notification) {
        resetLinkHover()
    }

    func updateLinkHoverTracking() {
        guard linkHoverState.tracking == nil else { return }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .activeInKeyWindow, .inVisibleRect, .enabledDuringMouseDrag], owner: self)
        linkHoverState.tracking = area
        addTrackingArea(area)
    }

    func refreshLinkHoverAfterLayout() {
        guard linkHoverState.range != nil, let point = linkHoverState.point else { return }
        updateLinkHover(at: window.map { convert($0.mouseLocationOutsideOfEventStream, from: nil) } ?? point)
    }

    func updateLinkHover(at point: NSPoint) {
        guard let range = linkRange(at: point), let manager = layoutManager else { resetLinkHover(); return }
        guard range != linkHoverState.range else { linkHoverState.point = point; return }
        resetLinkHover()
        linkHoverState.range = range
        linkHoverState.point = point
        var position = range.location
        while position < NSMaxRange(range) {
            var effective = NSRange(location: position, length: 1)
            let attributes = manager.temporaryAttributes(atCharacterIndex: position, effectiveRange: &effective)
            let span = NSIntersectionRange(effective, range)
            guard span.length > 0 else { break }
            manager.addTemporaryAttribute(linkHoverOriginalForeground, value: attributes[.foregroundColor] ?? NSNull(), forCharacterRange: span)
            position = NSMaxRange(span)
        }
        manager.addTemporaryAttribute(.foregroundColor, value: MarkdownStyle.linkHover, forCharacterRange: range)
        needsDisplay = true
    }

    func resetLinkHover() {
        guard linkHoverState.range != nil else { return }
        linkHoverState.range = nil
        linkHoverState.point = nil
        guard let textStorage, let manager = layoutManager, textStorage.length > 0 else { return }
        var originals: [(NSRange, Any)] = []
        var position = 0
        let all = NSRange(location: 0, length: textStorage.length)
        while position < textStorage.length {
            var effective = NSRange(location: position, length: 1)
            let attributes = manager.temporaryAttributes(atCharacterIndex: position, effectiveRange: &effective)
            let span = NSIntersectionRange(effective, all)
            if let original = attributes[linkHoverOriginalForeground], span.length > 0 { originals.append((span, original)) }
            position = max(position + 1, NSMaxRange(span))
        }
        for (range, original) in originals {
            manager.removeTemporaryAttribute(.foregroundColor, forCharacterRange: range)
            manager.removeTemporaryAttribute(linkHoverOriginalForeground, forCharacterRange: range)
            if !(original is NSNull) { manager.addTemporaryAttribute(.foregroundColor, value: original, forCharacterRange: range) }
        }
        needsDisplay = true
    }

    private func linkRange(at point: NSPoint) -> NSRange? {
        guard visibleRect.contains(point), let textStorage, let manager = layoutManager,
              let container = textContainer, textStorage.length > 0 else { return nil }
        manager.ensureLayout(for: container)
        let location = NSPoint(x: point.x - textContainerOrigin.x, y: point.y - textContainerOrigin.y)
        let glyph = manager.glyphIndex(for: location, in: container)
        guard glyph < manager.numberOfGlyphs else { return nil }
        let character = manager.characterIndexForGlyph(at: glyph)
        guard character < textStorage.length else { return nil }
        var range = NSRange()
        guard textStorage.attribute(.link, at: character, longestEffectiveRange: &range,
                                    in: NSRange(location: 0, length: textStorage.length)) != nil else { return nil }
        let glyphs = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        var containsPointer = false
        manager.enumerateEnclosingRects(forGlyphRange: glyphs, withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0), in: container) { rect, stop in
            guard rect.contains(location) else { return }
            containsPointer = true
            stop.pointee = true
        }
        return containsPointer ? range : nil
    }
}
