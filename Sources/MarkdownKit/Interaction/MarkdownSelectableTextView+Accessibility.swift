import AppKit
import ObjectiveC

extension MarkdownSelectableTextView {
    func markdownAccessibilityChildren() -> [Any] {
        guard let textStorage, let layoutManager, let textContainer else { return [] }
        layoutManager.ensureLayout(for: textContainer)
        let cache = MarkdownAccessibilityCache.forView(self)
        let text = textStorage.string as NSString
        var elements: [NSAccessibilityElement] = []
        var positions: Set<Int> = []
        textStorage.enumerateAttribute(.markdownTaskMarker, in: NSRange(location: 0, length: textStorage.length)) { value, range, _ in
            guard let task = value as? MarkdownTaskMarker, range.location < text.length else { return }
            positions.insert(range.location)
            let paragraph = text.paragraphRange(for: range)
            let labelRange = NSRange(location: NSMaxRange(range), length: max(0, NSMaxRange(paragraph) - NSMaxRange(range)))
            let label = text.substring(with: labelRange).trimmingCharacters(in: .whitespacesAndNewlines)
            let glyph = layoutManager.glyphIndexForCharacter(at: range.location)
            let line = layoutManager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
            let rect = NSRect(x: textContainerOrigin.x + task.indent, y: textContainerOrigin.y + line.midY - 6.5, width: 13, height: 13)
            let frame = window.map { $0.convertToScreen(convert(rect, to: nil)) } ?? .zero
            let element = cache.tasks[range.location] ?? NSAccessibilityElement()
            element.setAccessibilityRole(.checkBox)
            element.setAccessibilityParent(self)
            element.setAccessibilityLabel(label)
            element.setAccessibilityFrame(frame)
            element.setAccessibilityValue(NSNumber(value: task.checked))
            element.setAccessibilityEnabled(false)
            cache.tasks[range.location] = element
            elements.append(element)
        }
        cache.tasks = cache.tasks.filter { positions.contains($0.key) }
        return elements
    }
}

@MainActor
private final class MarkdownAccessibilityCache: NSObject {
    private static var key: UInt8 = 0
    var tasks: [Int: NSAccessibilityElement] = [:]

    static func forView(_ view: MarkdownSelectableTextView) -> MarkdownAccessibilityCache {
        if let cache = objc_getAssociatedObject(view, &key) as? MarkdownAccessibilityCache { return cache }
        let cache = MarkdownAccessibilityCache()
        objc_setAssociatedObject(view, &key, cache, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return cache
    }
}
