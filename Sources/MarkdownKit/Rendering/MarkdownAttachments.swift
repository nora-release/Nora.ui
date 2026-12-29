import AppKit
import Litext
import ThemeKit

@MainActor
final class MarkdownAttachments {
    struct Entry {
        let sourceRange: NSRange
        let displayRange: NSRange
        let attachment: TextLabel.Attachment
        let view: NSView?
    }

    var attachmentViewProvider: ((NSTextAttachment) -> NSView?)?
    var onCopyCode: ((String) -> Void)?
    var onToggleCode: ((Int) -> Void)?
    var onOpenLink: ((URL) -> Void)?
    var onSelectionChanged: (() -> Void)?
    weak var embeddedSelectionHost: (any MarkdownEmbeddedSelectionHost)?
    private(set) var entries: [Entry] = []

    private struct Replacement {
        let sourceRange: NSRange
        let displayRange: NSRange
    }

    private struct Candidate {
        let key: String
        let range: NSRange
        let value: AnyObject
    }

    private struct CachedAttachment {
        let attachment: MarkdownTextAttachment
        let view: NSView?
    }

    /// The corners of tables.
    var cornerRadius: CGFloat = 8
    private let allowsViews: Bool
    private var cache: [String: CachedAttachment] = [:]
    private var replacements: [Replacement] = []
    private var sourceLength = 0
    private var displayLength = 0

    init(allowsViews: Bool = true) { self.allowsViews = allowsViews }

    func convert(_ source: NSAttributedString, width: CGFloat) -> NSAttributedString {
        sourceLength = source.length
        replacements.removeAll(keepingCapacity: true)
        entries.removeAll(keepingCapacity: true)
        let result = NSMutableAttributedString()
        var nextCache: [String: CachedAttachment] = [:]
        var cursor = 0
        for candidate in candidates(in: source) {
            let range = candidate.range
            guard range.location >= cursor else { continue }
            if range.location > cursor {
                result.append(source.attributedSubstring(from: NSRange(location: cursor, length: range.location - cursor)))
            }
            let attributes = source.attributes(at: range.location, effectiveRange: nil)
            let prepared = prepare(candidate, source: source, attributes: attributes, width: max(1, width))
            nextCache[candidate.key] = prepared
            let location = result.length
            var representation = source.attributedSubstring(from: range).markdownCopyText(in: NSRange(location: 0, length: range.length))
            result.append(prepared.attachment.attributedString(attributes: attachmentAttributes(attributes, size: prepared.attachment.size)))
            let needsNewline = isBlock(candidate.value)
                && NSMaxRange(range) < source.length && (source.string as NSString).substring(with: NSRange(location: NSMaxRange(range), length: 1)) != "\n"
            if let block = candidate.value as? MarkdownCodeBlock {
                representation = block.source
                let exactSource = representation as NSString
                if exactSource.hasSuffix("\n"), needsNewline || NSMaxRange(range) < source.length {
                    representation = exactSource.substring(to: exactSource.length - 1)
                }
            }
            prepared.attachment.representation = NSAttributedString(string: representation)
            prepared.attachment.selectedRepresentation = selectedRepresentation(
                in: prepared.view, source: source, range: range, newlineIsSeparate: needsNewline
            )
            if needsNewline {
                result.append(NSAttributedString(string: "\n", attributes: newlineAttributes(attributes)))
            }
            let displayRange = NSRange(location: location, length: result.length - location)
            replacements.append(Replacement(sourceRange: range, displayRange: displayRange))
            entries.append(Entry(sourceRange: range, displayRange: NSRange(location: location, length: 1),
                                 attachment: prepared.attachment, view: prepared.view))
            cursor = NSMaxRange(range)
        }
        if cursor < source.length { result.append(source.attributedSubstring(from: NSRange(location: cursor, length: source.length - cursor))) }
        cache = nextCache
        displayLength = result.length
        let all = NSRange(location: 0, length: result.length)
        result.removeAttribute(.attachment, range: all)
        result.enumerateAttribute(.markdownAdornment, in: all) { value, range, _ in
            guard value as? Bool == true else { return }
            result.enumerateAttribute(.litextAttachment, in: range) { existing, plainRange, _ in
                guard existing == nil else { return }
                let empty = MarkdownTextAttachment()
                empty.size = .zero
                empty.descent = 0
                result.addAttribute(.litextAttachment, value: empty, range: plainRange)
            }
        }
        // CoreText takes the empty lines after a line break that is spaced out into that break's own line,
        // and the rule or the spacer on them is not laid out.
        let string = result.string as NSString
        var lineBreak = string.range(of: "\n", options: .literal)
        while lineBreak.location != NSNotFound {
            result.removeAttribute(.kern, range: lineBreak)
            let next = NSMaxRange(lineBreak)
            lineBreak = string.range(of: "\n", options: .literal, range: NSRange(location: next, length: string.length - next))
        }
        result.enumerateAttribute(.markdownSpacer, in: all) { value, range, _ in
            guard value as? Bool == true else { return }
            let paragraph = (result.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle)?.mutableCopy()
                as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
            paragraph.minimumLineHeight = 0.01
            paragraph.maximumLineHeight = 0.01
            paragraph.lineSpacing = 0
            result.addAttributes([.font: NSFont.app(ofSize: 0.01), .paragraphStyle: paragraph], range: range)
        }
        return result
    }

    func sourceRange(forDisplayRange range: NSRange) -> NSRange? {
        map(range, fromLength: displayLength, forward: false)
    }

    func displayRange(forSourceRange range: NSRange) -> NSRange? {
        map(range, fromLength: sourceLength, forward: true)
    }

    var selectedText: String? {
        selectedEntry?.textView.selectedText
    }

    var selectionForRestoration: NSRange? {
        guard let selectedEntry else { return nil }
        let range = selectedEntry.textView.selectedRange()
        return NSRange(location: selectedEntry.entry.sourceRange.location + range.location, length: range.length)
    }

    func clearSelections() {
        for entry in entries {
            if let view = entry.view as? MarkdownCodeView { view.clearSelection() }
            if let view = entry.view as? MarkdownTableViewport { view.resetSelection() }
        }
    }

    func clearOtherSelections() {
        guard let selected = selectedEntry?.textView else { return }
        for entry in entries {
            guard let view = textView(in: entry.view), view !== selected else { continue }
            view.setSelectedRange(NSRange(location: 0, length: 0))
        }
    }

    func setEmbeddedSelection(_ sourceRange: NSRange) {
        for entry in entries {
            guard let view = textView(in: entry.view) else { continue }
            let childRange = NSRange(location: entry.sourceRange.location, length: view.string.utf16.count)
            let overlap = NSIntersectionRange(sourceRange, childRange)
            let local = overlap.length > 0
                ? NSRange(location: overlap.location - childRange.location, length: overlap.length)
                : NSRange(location: 0, length: 0)
            view.setSelectedRange(local)
        }
    }

    @discardableResult
    func setSelectedRange(inSource range: NSRange) -> Bool {
        guard range.length > 0 else { clearSelections(); return false }
        for entry in entries {
            guard let view = textView(in: entry.view), range.location >= entry.sourceRange.location,
                  NSMaxRange(range) <= entry.sourceRange.location + view.string.utf16.count else { continue }
            let local = NSRange(location: range.location - entry.sourceRange.location, length: range.length)
            guard NSMaxRange(local) <= view.string.utf16.count else { continue }
            clearSelections()
            view.setSelectedRange(local)
            return true
        }
        return false
    }

    func focusQuote(inSourceRange range: NSRange) -> (view: NSView, rect: NSRect)? {
        for entry in entries {
            guard NSLocationInRange(range.location, entry.sourceRange),
                  let textView = textView(in: entry.view),
                  !textView.isHidden else { continue }
            let selectable = NSRange(location: entry.sourceRange.location, length: textView.string.utf16.count)
            let local = NSIntersectionRange(range, selectable)
            let selected = NSRange(location: local.location - entry.sourceRange.location, length: local.length)
            guard selected.length > 0, NSMaxRange(selected) <= textView.string.utf16.count,
                  let manager = textView.layoutManager, let container = textView.textContainer else { continue }
            clearSelections()
            textView.setSelectedRange(selected)
            manager.ensureLayout(for: container)
            let glyphs = manager.glyphRange(forCharacterRange: selected, actualCharacterRange: nil)
            guard glyphs.length > 0 else { return nil }
            let rect = manager.boundingRect(forGlyphRange: NSRange(location: glyphs.location, length: 1), in: container)
                .offsetBy(dx: textView.textContainerOrigin.x, dy: textView.textContainerOrigin.y)
            guard rect.height > 0 else { return nil }
            textView.window?.makeFirstResponder(textView)
            textView.scrollRangeToVisible(selected)
            textView.showFindIndicator(for: selected)
            return (textView, rect)
        }
        return nil
    }

    func copyDidComplete(text: String) {
        for entry in entries {
            if let view = entry.view as? MarkdownCodeView { view.copyDidComplete(text: text) }
            if let view = entry.view as? MarkdownTableViewport { view.copyDidComplete(text: text) }
        }
    }

    func resetCopyFeedback() {
        for entry in entries {
            if let view = entry.view as? MarkdownCodeView { view.resetCopyFeedback() }
            if let view = entry.view as? MarkdownTableViewport { view.resetCopyFeedback() }
        }
    }

    /// The app font the cached attachments were laid out in.
    private var typography = ThemeTypography.shared.choice

    private func followTypography() {
        let current = ThemeTypography.shared.choice
        guard current != typography else { return }
        typography = current
        cache.removeAll()
    }

    func reset() {
        clearSelections()
        cache.removeAll()
        entries.removeAll()
        replacements.removeAll()
        sourceLength = 0
        displayLength = 0
    }

    private var selectedEntry: (entry: Entry, textView: MarkdownSelectableTextView)? {
        let selected = entries.compactMap { entry -> (entry: Entry, textView: MarkdownSelectableTextView)? in
            guard let view = textView(in: entry.view), view.selectedRange().length > 0 else { return nil }
            return (entry, view)
        }
        return selected.first(where: { $0.textView.window?.firstResponder === $0.textView }) ?? selected.first
    }

    private func textView(in view: NSView?) -> MarkdownSelectableTextView? {
        if let code = view as? MarkdownCodeView, !code.viewport.isHidden { return code.viewport.textView }
        return (view as? MarkdownTableViewport)?.textView
    }

    private func selectedRepresentation(in view: NSView?, source: NSAttributedString, range: NSRange,
                                        newlineIsSeparate: Bool) -> (() -> NSAttributedString?)? {
        guard let textView = textView(in: view) else { return nil }
        let content = source.attributedSubstring(from: range)
        let length = content.length - (newlineIsSeparate && content.string.hasSuffix("\n") ? 1 : 0)
        // A cross-view drag selects the whole replacement character in Litext,
        // but only part of its child text; Copy must preserve that exact part.
        return { [weak textView] in
            guard let selection = textView?.selectedRange(), selection.length > 0 else { return nil }
            let local = NSIntersectionRange(selection, NSRange(location: 0, length: length))
            return NSAttributedString(string: content.markdownCopyText(in: local))
        }
    }

    private func candidates(in source: NSAttributedString) -> [Candidate] {
        let all = NSRange(location: 0, length: source.length)
        var candidates: [Candidate] = []
        var codeOrdinal = 0
        source.enumerateAttribute(.markdownCodeBlock, in: all) { value, range, _ in
            guard let block = value as? MarkdownCodeBlock else { return }
            let unprojected = source.attribute(.markdownEmbeddedCode, at: range.location, effectiveRange: nil) == nil && !block.isCollapsed
            let displayedBlock = unprojected
                ? MarkdownCodeBlock(language: block.language, source: block.source, ordinal: codeOrdinal, isSnippet: block.isSnippet, title: block.title)
                : block
            candidates.append(Candidate(key: "code:\(codeOrdinal)", range: blockRange(range, in: source), value: displayedBlock))
            codeOrdinal += 1
        }
        var tableOrdinal = 0
        source.enumerateAttribute(.markdownEmbeddedTable, in: all) { value, range, _ in
            guard let table = value as? MarkdownEmbeddedTable else { return }
            candidates.append(Candidate(key: "table:\(tableOrdinal)", range: blockRange(range, in: source), value: table))
            tableOrdinal += 1
        }
        source.enumerateAttribute(.attachment, in: all) { value, range, _ in
            guard let attachment = value as? NSTextAttachment else { return }
            let key: String
            if let rich = attachment as? MarkdownRichAttachment { key = "rich:\(rich.content.id)" }
            else if let media = attachment as? MarkdownInlineMediaAttachment { key = "media:\(media.attachment.id)" }
            else { key = "attachment:\(ObjectIdentifier(attachment))" }
            candidates.append(Candidate(key: key, range: range, value: attachment))
        }
        return candidates.sorted { $0.range.location == $1.range.location ? $0.range.length > $1.range.length : $0.range.location < $1.range.location }
    }

    private func blockRange(_ range: NSRange, in source: NSAttributedString) -> NSRange {
        guard range.length > 1, (source.string as NSString).substring(with: NSRange(location: NSMaxRange(range) - 1, length: 1)) == "\n" else { return range }
        return NSRange(location: range.location, length: range.length - 1)
    }

    private func isBlock(_ value: AnyObject) -> Bool { value is MarkdownCodeBlock || value is MarkdownEmbeddedTable }

    private func prepare(_ candidate: Candidate, source: NSAttributedString, attributes: [NSAttributedString.Key: Any], width: CGFloat) -> CachedAttachment {
        followTypography()
        let previous = cache[candidate.key]
        let attachment = previous?.attachment ?? MarkdownTextAttachment()
        let view: NSView?
        if let block = candidate.value as? MarkdownCodeBlock {
            let depth = attributes[.markdownQuoteDepth] as? Int ?? 0
            let fontSize = attributes[.markdownBodyFontSize] as? CGFloat ?? 14
            let indent = (attributes[.markdownEmbeddedCode] as? MarkdownEmbeddedCode)?.indent ?? (attributes[.markdownBlockIndent] as? CGFloat ?? 0)
            let code: MarkdownEmbeddedCode?
            if let projected = attributes[.markdownEmbeddedCode] as? MarkdownEmbeddedCode { code = projected }
            else if !block.isCollapsed {
                var contentRange = candidate.range
                _ = source.attribute(.markdownCodeBlock, at: candidate.range.location, longestEffectiveRange: &contentRange,
                                     in: NSRange(location: 0, length: source.length))
                code = MarkdownEmbeddedCode(block: block, content: source.attributedSubstring(from: contentRange),
                                            indent: indent, trailingInset: CGFloat(depth) * fontSize,
                                            maximumHeight: attributes[.markdownCodeMaximumHeight] as? CGFloat)
            } else { code = nil }
            let trailing = code?.trailingInset ?? CGFloat(depth) * fontSize
            let size = MarkdownCodeView.size(block: block, code: code, width: max(1, width - indent - trailing))
            attachment.size = size
            attachment.descent = 0
            if allowsViews {
                let codeView = previous?.view as? MarkdownCodeView ?? MarkdownCodeView()
                codeView.frame.size = size
                codeView.onCopy = { [weak self] text in self?.onCopyCode?(text) }
                codeView.onToggle = { [weak self] ordinal in self?.onToggleCode?(ordinal) }
                codeView.onOpenLink = { [weak self] url in self?.onOpenLink?(url) }
                codeView.onSelectionChanged = { [weak self] in self?.onSelectionChanged?() }
                codeView.configure(block: block, code: code, inheritsDescriptionColor: attributes[.markdownReasoning] as? Bool == true)
                codeView.viewport.textView.embeddedSelectionParent = embeddedSelectionHost
                codeView.viewport.textView.embeddedSelectionViewport = codeView.viewport
                codeView.viewport.textView.embeddedSelectionRange = NSRange(location: candidate.range.location, length: codeView.viewport.textView.string.utf16.count)
                view = codeView
            } else { view = nil }
        } else if let table = candidate.value as? MarkdownEmbeddedTable {
            let available = max(1, width - table.indent - table.trailingInset)
            let size = table.measurement(viewportWidth: available)
            attachment.size = NSSize(width: min(available, size.width), height: size.height)
            attachment.descent = 0
            if allowsViews {
                let tableView = previous?.view as? MarkdownTableViewport ?? MarkdownTableViewport()
                tableView.frame.size = attachment.size
                tableView.cornerRadius = cornerRadius
                tableView.onCopy = { [weak self] text in self?.onCopyCode?(text) }
                tableView.onOpenLink = { [weak self] url in self?.onOpenLink?(url) }
                tableView.textView.onSelectionChanged = { [weak self] in self?.onSelectionChanged?() }
                tableView.configure(table: table)
                tableView.textView.embeddedSelectionParent = embeddedSelectionHost
                tableView.textView.embeddedSelectionViewport = tableView
                tableView.textView.embeddedSelectionRange = NSRange(location: candidate.range.location, length: tableView.textView.string.utf16.count)
                view = tableView
            } else { view = nil }
        } else if let original = candidate.value as? NSTextAttachment {
            if let rich = original as? MarkdownRichAttachment { rich.prepare(width: width) }
            if let media = original as? MarkdownInlineMediaAttachment { media.prepare(width: width) }
            let size = original.attachmentCell?.cellSize() ?? original.image?.size ?? NSSize(width: 1, height: 1)
            // An attachment has no kerning, so what follows it is kept away by its width.
            let kern = original is MarkdownAdornmentAttachment ? attributes[.kern] as? CGFloat ?? 0 : 0
            attachment.size = NSSize(width: max(1, size.width + kern), height: max(1, size.height))
            let baseline = original.attachmentCell?.cellBaselineOffset().y ?? 0
            attachment.descent = min(attachment.size.height, max(0, -baseline))
            if let rich = original as? MarkdownRichAttachment, !rich.content.isInline { attachment.descent = 0 }
            if allowsViews {
                if let provided = attachmentViewProvider?(original) { view = provided }
                else if original is MarkdownRichAttachment || original is MarkdownInlineMediaAttachment { view = nil }
                else {
                    let imageView = previous?.view as? MarkdownAttachmentImageView ?? MarkdownAttachmentImageView()
                    imageView.original = original
                    view = imageView
                }
            } else { view = nil }
        } else {
            attachment.size = .zero
            attachment.descent = 0
            view = nil
        }
        attachment.view = view
        return CachedAttachment(attachment: attachment, view: view)
    }

    private func attachmentAttributes(_ source: [NSAttributedString.Key: Any], size: NSSize) -> [NSAttributedString.Key: Any] {
        var attributes = source
        attributes.removeValue(forKey: .attachment)
        let paragraph = (source[.paragraphStyle] as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
        if source[.markdownCodeBlock] != nil || source[.markdownEmbeddedTable] != nil {
            let margins = source[.markdownEmbeddedBlockMargins] as? MarkdownEmbeddedBlockMargins
            paragraph.minimumLineHeight = size.height
            paragraph.maximumLineHeight = 0
            paragraph.lineSpacing = 0
            paragraph.paragraphSpacingBefore = margins?.before ?? paragraph.paragraphSpacingBefore
            paragraph.paragraphSpacing = margins?.after ?? paragraph.paragraphSpacing
            if source[.markdownCodeBlock] != nil {
                let code = source[.markdownEmbeddedCode] as? MarkdownEmbeddedCode
                let indent = code?.indent ?? (source[.markdownBlockIndent] as? CGFloat ?? 0)
                let depth = source[.markdownQuoteDepth] as? Int ?? 0
                let fontSize = source[.markdownBodyFontSize] as? CGFloat ?? 14
                paragraph.firstLineHeadIndent = indent
                paragraph.headIndent = indent
                paragraph.tailIndent = -(code?.trailingInset ?? CGFloat(depth) * fontSize)
            }
        }
        attributes[.paragraphStyle] = paragraph
        return attributes
    }

    private func newlineAttributes(_ source: [NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any] {
        var attributes = source
        for key in [NSAttributedString.Key.attachment, .markdownCodeBlock, .markdownEmbeddedCode, .markdownEmbeddedTable,
                    .markdownRichContent, .markdownInlineMedia, .markdownEmbeddedBlockMargins] { attributes.removeValue(forKey: key) }
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = 0
        paragraph.maximumLineHeight = 0
        attributes[.font] = NSFont.app(ofSize: 1)
        attributes[.paragraphStyle] = paragraph
        return attributes
    }

    private func map(_ range: NSRange, fromLength: Int, forward: Bool) -> NSRange? {
        guard range.location != NSNotFound, range.location >= 0, range.length >= 0,
              range.location <= fromLength, range.length <= fromLength - range.location else { return nil }
        func offset(_ value: Int, isEnd: Bool) -> Int {
            var delta = 0
            for replacement in replacements {
                let from = forward ? replacement.sourceRange : replacement.displayRange
                let to = forward ? replacement.displayRange : replacement.sourceRange
                if value < from.location { break }
                if value == from.location { return to.location }
                if value < NSMaxRange(from) { return isEnd ? NSMaxRange(to) : to.location }
                delta += to.length - from.length
            }
            return value + delta
        }
        let start = offset(range.location, isEnd: false)
        let end = range.length == 0 ? start : offset(NSMaxRange(range), isEnd: true)
        return NSRange(location: start, length: max(0, end - start))
    }
}

@MainActor
private final class MarkdownTextAttachment: TextLabel.Attachment {
    var representation = NSAttributedString()
    var selectedRepresentation: (() -> NSAttributedString?)?
    override func attributedStringRepresentation() -> NSAttributedString { selectedRepresentation?() ?? representation }
}

@MainActor
private final class MarkdownAttachmentImageView: NSView {
    var original: NSTextAttachment? { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        if let cell = original?.attachmentCell { cell.draw(withFrame: bounds, in: self) }
        else { original?.image?.draw(in: bounds) }
    }
}
