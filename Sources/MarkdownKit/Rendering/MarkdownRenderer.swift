import AppKit
import CodeKit
import ContentKit
import ThemeKit

@MainActor
public final class MarkdownRenderer {
    private let typography: MarkdownTypography
    private let drawsAlerts: Bool
    private let drawsTableFormulas: Bool
    private var bodyFont: NSFont
    private let codeHighlighter: CodeHighlighter
    private var references = MarkdownReferences()
    private var footnotes = MarkdownFootnotes()
    private typealias Document = (fragments: [NSAttributedString], footnotes: NSAttributedString)
    private struct DocumentCacheKey: Hashable {
        let fragments: [String]
        let separators: [String]
        let leadingSource: String
        let appearance: String

        var textLength: Int {
            fragments.reduce(leadingSource.utf16.count) { $0 + $1.utf16.count }
                + separators.reduce(0) { $0 + $1.utf16.count }
        }

        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.appearance == rhs.appearance
                && lhs.leadingSource.utf16.elementsEqual(rhs.leadingSource.utf16)
                && equalSources(lhs.fragments, rhs.fragments)
                && equalSources(lhs.separators, rhs.separators)
        }

        private static func equalSources(_ lhs: [String], _ rhs: [String]) -> Bool {
            lhs.count == rhs.count && zip(lhs, rhs).allSatisfy { pair in pair.0.utf16.elementsEqual(pair.1.utf16) }
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(appearance)
            for sources in [fragments, separators, [leadingSource]] {
                hasher.combine(sources.count)
                for source in sources {
                    hasher.combine(source.utf16.count)
                    for unit in source.utf16 { hasher.combine(unit) }
                }
            }
        }
    }
    private struct CachedText {
        struct Run {
            let range: NSRange
            let attributes: [NSAttributedString.Key: Any]
        }
        let string: String
        let runs: [Run]
    }
    private struct CachedDocument {
        let fragments: [CachedText]
        let footnotes: CachedText
        let textLength: Int
    }
    /// The blocks a fragment was last drawn as, before the margins between them were settled.
    private struct Settled {
        let appearance: String
        let lines: [String]
        let blocks: [SettledBlock]
    }
    private struct SettledBlock {
        /// The line after its last.
        let end: Int
        /// How many of the first lines it was read from.
        let seen: Int
        /// Nothing when it must be drawn anew each time.
        let text: CachedText?
    }
    private var settled: [Int: Settled] = [:]
    private var documentCache: [DocumentCacheKey: CachedDocument] = [:]
    private var documentCacheOrder: [DocumentCacheKey] = []
    /// The app font `bodyFont` is made from and the cached documents were drawn in.
    private var appFont = ThemeTypography.shared.choice
    private(set) var cachedDocumentTextLength = 0
    // Complete syntax builds, excluding cache hits and downstream layout work.
    private(set) var documentRenderCount = 0
    var cachedDocumentCount: Int { documentCache.count }
    static let maximumCachedDocuments = 32
    static let maximumCachedDocumentTextLength = 256_000

    private let fencePattern = try! NSRegularExpression(pattern: "^ {0,3}(`{3,}|~{3,})(.*)$")
    private let headingPattern = try! NSRegularExpression(pattern: "^ {0,3}(#{1,6})(?:[ \\t]+(.*)|[ \\t]*)$")
    private let quotePattern = try! NSRegularExpression(pattern: "^ {0,3}>[ \\t]?(.*)$")

    /// - Parameter alerts: Draws a quote that opens with `[!NOTE]` and the like as GitHub does.
    /// - Parameter tableFormulas: Sets `$…$` in a table's cells, for a source parsed with `tableMath`.
    public init(typography: MarkdownTypography = .chat, alerts: Bool = false, tableFormulas: Bool = false) {
        self.typography = typography
        drawsAlerts = alerts
        drawsTableFormulas = tableFormulas
        bodyFont = MarkdownFont.body(ofSize: typography.fontSize)
        codeHighlighter = CodeHighlighter(fontSize: typography.fontSize * 0.85)
    }

    /// The room above and below a block, in ems of the body text; neighbours share the larger one.
    private func margin(_ ems: CGFloat) -> CGFloat { bodyFont.pointSize * ems * typography.marginMultiple }

    public func attributedString(from markdown: String) -> NSAttributedString {
        guard !markdown.isEmpty else { return NSAttributedString(string: "") }
        let document = document(from: [markdown])
        let result = NSMutableAttributedString(attributedString: document.fragments[0])
        result.append(document.footnotes)
        return result
    }

    public func attributedCode(from source: String, language: String) -> NSAttributedString {
        followTypography()
        let result = NSMutableAttributedString(string: "")
        appendCode(source, language: language, context: MarkdownContext(), to: result)
        markBlock(in: result, from: 0, margin: margin(0.5))
        collapseBlockMargins(in: result)
        MarkdownFont.applyMarkdownFallbacks(to: result)
        return result
    }

    /// Draws in the app's new font once it changes, and drops what was drawn in the last one.
    private func followTypography() {
        let current = ThemeTypography.shared.choice
        guard current != appFont else { return }
        appFont = current
        bodyFont = MarkdownFont.body(ofSize: typography.fontSize)
        documentCache.removeAll()
        documentCacheOrder.removeAll()
        settled.removeAll()
        cachedDocumentTextLength = 0
    }

    public func document(from fragments: [String], separators: [String] = [], leadingSource: String = "") -> (fragments: [NSAttributedString], footnotes: NSAttributedString) {
        guard !fragments.isEmpty else { return ([], NSAttributedString()) }
        followTypography()
        let key = DocumentCacheKey(fragments: fragments, separators: separators, leadingSource: leadingSource,
                                   appearance: NSAppearance.currentDrawing().name.rawValue)
        if let cached = documentCache[key] {
            documentCacheOrder.removeAll { $0 == key }
            documentCacheOrder.append(key)
            return (cached.fragments.map(restoredText), restoredText(cached.footnotes))
        }
        documentRenderCount += 1
        var source = leadingSource
        var prefixes: [String] = []
        for (index, fragment) in fragments.enumerated() {
            if index > 0 {
                source += separators.indices.contains(index - 1) ? separators[index - 1] : "\n\n"
            }
            prefixes.append(source.isEmpty || source.hasSuffix("\n") ? "" : "\u{FFFC}")
            source += fragment
        }
        footnotes = MarkdownFootnotes(markdown: source)
        references = MarkdownReferences(markdown: footnotes.markdown)
        defer {
            references = MarkdownReferences()
            footnotes = MarkdownFootnotes()
        }
        let rendered: [NSAttributedString] = fragments.enumerated().map { index, markdown in
            let prefix = prefixes[index]
            let visible = MarkdownFootnotes(markdown: prefix + markdown).markdown
            var lines = MarkdownReferences(markdown: visible).lines
            if !prefix.isEmpty, !lines.isEmpty { lines[0] = String(lines[0].dropFirst()) }
            if references.isEmpty, footnotes.isEmpty { return renderSettling(lines, fragment: index) }
            let result = NSMutableAttributedString(attributedString: renderBlocks(lines, context: MarkdownContext()))
            finish(result)
            return result
        }
        let notes = NSMutableAttributedString()
        footnotes.append(to: notes, attributes: baseAttributes()) { [self] source in
            renderBlocks(source.components(separatedBy: "\n"), context: MarkdownContext())
        }
        finish(notes)
        if notes.length > 0, rendered.last?.string.hasSuffix("\n") != true {
            notes.insert(NSAttributedString(string: "\n", attributes: baseAttributes()), at: 0)
        }
        let document: Document = (rendered, notes)
        cacheDocument(document, for: key)
        return document
    }

    /// What a block's text needs once it is made, before it is shown.
    private func finish(_ text: NSMutableAttributedString) {
        MarkdownFont.applyMarkdownFallbacks(to: text)
        MarkdownInlineCodeLayout.apply(to: text)
        MarkdownSkillTagLayout.apply(to: text)
        MarkdownFootnoteLayout.apply(to: text)
    }

    /// Draws a fragment that may be the last one with more text after it, as a reply that streams in
    /// is: the blocks before the first changed line are taken as they were drawn.
    private func renderSettling(_ lines: [String], fragment: Int) -> NSAttributedString {
        let appearance = NSAppearance.currentDrawing().name.rawValue
        let earlier = settled[fragment].flatMap { $0.appearance == appearance ? $0 : nil }
        let unchanged = earlier.map { zip($0.lines, lines).prefix { $0.utf8.elementsEqual($1.utf8) }.count } ?? 0
        var kept = (earlier?.blocks ?? []).prefix { $0.seen <= unchanged }[...]
        let result = NSMutableAttributedString()
        var blocks: [SettledBlock] = []
        var index = 0
        while index < lines.count {
            if let block = kept.popFirst(), let text = block.text {
                result.append(restoredText(text))
                blocks.append(block)
                index = block.end
            } else {
                let text = NSMutableAttributedString()
                appendBlock(lines, index: &index, context: MarkdownContext(), paragraphsUseKern: true, to: text)
                finish(text)
                blocks.append(SettledBlock(end: index, seen: seen(from: index, in: lines), text: isCacheable(text) ? cachedText(text) : nil))
                result.append(text)
            }
        }
        collapseBlockMargins(in: result)
        settled[fragment] = Settled(appearance: appearance, lines: lines, blocks: blocks)
        if settled.count > Self.maximumCachedDocuments { settled = [fragment: settled[fragment]!] }
        return result
    }

    /// How many of the lines a block that ends before `end` depends on: it looks past the empty
    /// lines after it to the next one, and to the one after that for a table's header.
    private func seen(from end: Int, in lines: [String]) -> Int {
        let next = nextNonemptyLine(in: lines, from: end)
        return next + 2 <= lines.count ? next + 2 : .max
    }

    private func cacheDocument(_ document: Document, for key: DocumentCacheKey) {
        let textLength = key.textLength + document.fragments.reduce(document.footnotes.length) { $0 + $1.length }
        guard textLength <= Self.maximumCachedDocumentTextLength, isCacheable(document) else { return }
        documentCache[key] = CachedDocument(fragments: document.fragments.map(cachedText), footnotes: cachedText(document.footnotes), textLength: textLength)
        documentCacheOrder.append(key)
        cachedDocumentTextLength += textLength
        while documentCache.count > Self.maximumCachedDocuments || cachedDocumentTextLength > Self.maximumCachedDocumentTextLength {
            let oldest = documentCacheOrder.removeFirst()
            if let removed = documentCache.removeValue(forKey: oldest) { cachedDocumentTextLength -= removed.textLength }
        }
    }

    private func isCacheable(_ document: Document) -> Bool {
        (document.fragments + [document.footnotes]).allSatisfy(isCacheable)
    }

    private func isCacheable(_ text: NSAttributedString) -> Bool {
        var cacheable = true
        text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attributes, _, stop in
            let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle
            // These carry mutable layout state or document-local link identities.
            guard attributes[.attachment] == nil, attributes[.markdownTable] == nil,
                  attributes[.markdownFootnoteCard] == nil, attributes[.markdownFootnoteCitation] == nil,
                  paragraph?.textBlocks.isEmpty != false, paragraph?.textLists.isEmpty != false else {
                cacheable = false
                stop.pointee = true
                return
            }
        }
        return cacheable
    }

    private func cachedText(_ text: NSAttributedString) -> CachedText {
        var runs: [CachedText.Run] = []
        var paragraphs: [ObjectIdentifier: NSParagraphStyle] = [:]
        var spacings: [ObjectIdentifier: MarkdownBlockSpacing] = [:]
        text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attributes, range, _ in
            var frozen = attributes
            if let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle {
                let id = ObjectIdentifier(paragraph)
                if paragraphs[id] == nil {
                    paragraphs[id] = paragraph.copy() as? NSParagraphStyle
                }
                frozen[.paragraphStyle] = paragraphs[id]
            }
            frozen[.markdownBlockSpacing] = isolatedSpacing(attributes[.markdownBlockSpacing], copies: &spacings)
            runs.append(.init(range: range, attributes: frozen))
        }
        // NSAttributedString interns equal attribute dictionaries and can substitute
        // an existing mutable paragraph style even after copying it. Keep the cache
        // outside that store so caller-owned text cannot mutate its frozen styles.
        return CachedText(string: text.string, runs: runs)
    }

    private func restoredText(_ text: CachedText) -> NSAttributedString {
        let result = NSMutableAttributedString(string: text.string)
        var spacings: [ObjectIdentifier: MarkdownBlockSpacing] = [:]
        for run in text.runs {
            var attributes = run.attributes
            attributes[.markdownBlockSpacing] = isolatedSpacing(attributes[.markdownBlockSpacing], copies: &spacings)
            result.setAttributes(attributes, range: run.range)
        }
        return NSAttributedString(attributedString: result)
    }

    private func isolatedSpacing(_ value: Any?, copies: inout [ObjectIdentifier: MarkdownBlockSpacing]) -> MarkdownBlockSpacing? {
        guard let spacing = value as? MarkdownBlockSpacing else { return nil }
        let id = ObjectIdentifier(spacing)
        let isolated = copies[id] ?? MarkdownBlockSpacing(before: spacing.before, after: spacing.after, isParagraph: spacing.isParagraph)
        copies[id] = isolated
        return isolated
    }

    private func renderBlocks(_ lines: [String], context: MarkdownContext, paragraphsUseKern: Bool = true) -> NSAttributedString {
        let result = NSMutableAttributedString(string: "")
        var index = 0
        while index < lines.count {
            appendBlock(lines, index: &index, context: context, paragraphsUseKern: paragraphsUseKern, to: result)
        }
        collapseBlockMargins(in: result)
        return result
    }

    /// Draws the block that starts at `index`, or passes an empty line.
    private func appendBlock(
        _ lines: [String], index: inout Int, context: MarkdownContext, paragraphsUseKern: Bool, to result: NSMutableAttributedString
    ) {
        let blockStart = result.length
        let line = lines[index]
        let fence = captures(fencePattern, in: line)
        if fence.count == 2 {
            let language = fence[1].split(whereSeparator: { $0.isWhitespace }).first.map(String.init)
            appendFencedCode(lines, fence: fence[0], language: language, index: &index, context: context, to: result)
            markBlock(in: result, from: blockStart, margin: margin(0.5))
            return
        }

        if isIndentedCode(line) {
            appendIndentedCode(lines, index: &index, context: context, to: result)
            markBlock(in: result, from: blockStart, margin: margin(0.5))
            return
        }

        if let table = MarkdownTable.render(lines: lines, start: index, font: bodyFont, lineHeight: typography.lineHeight, formulas: drawsTableFormulas, inline: { [self] in cell($0, font: $1, context: context) }) {
            let text = NSMutableAttributedString(attributedString: table.text)
            text.addAttribute(.markdownBlockIndent, value: context.indent, range: NSRange(location: 0, length: text.length))
            result.append(text)
            markBlock(in: result, from: blockStart, margin: margin(0.5))
            index = table.nextIndex
            return
        }

        if let heading = heading(in: line) {
            result.append(renderHeading(heading.text, level: heading.level, context: context))
            markBlock(in: result, from: blockStart, margin: headingMargin(level: heading.level))
            index += 1
        } else if MarkdownBlocks.isThematicBreak(line) {
            appendThematicBreak(context: context, to: result)
            markBlock(in: result, from: blockStart, margin: margin(1.5))
            index += 1
            return
        } else if MarkdownBlocks.listItem(in: line) != nil {
            appendList(lines, index: &index, context: context, to: result)
            markBlock(in: result, from: blockStart, margin: margin(0.5))
        } else if captures(quotePattern, in: line).first != nil {
            appendQuote(lines, index: &index, context: context, to: result)
            markBlock(in: result, from: blockStart, margin: margin(0.5))
        } else if line.isEmpty {
            index += 1
        } else {
            var paragraph = [line]
            index += 1
            var setextLevel: Int?
            if index < lines.count, let level = MarkdownBlocks.setextLevel(lines[index]) {
                setextLevel = level
                index += 1
            }
            while index < lines.count, !startsBlock(lines[index]), !MarkdownTable.startsTable(lines: lines, start: index) {
                guard setextLevel == nil else { break }
                paragraph.append(lines[index])
                index += 1
                if index < lines.count, let level = MarkdownBlocks.setextLevel(lines[index]) {
                    setextLevel = level
                    index += 1
                    break
                }
            }
            let text = paragraph.joined(separator: "\n")
            result.append(setextLevel.map { renderHeading(text, level: $0, context: context) } ?? inline(text, context: context, paragraph: paragraphsUseKern))
            markBlock(in: result, from: blockStart, margin: setextLevel.map(headingMargin) ?? margin(0.5),
                      paragraph: setextLevel == nil)
        }

        if index < lines.count {
            result.append(NSAttributedString(string: "\n", attributes: line.isEmpty ? spacerAttributes(context: context) : baseAttributes(context: context)))
        }
    }

    private func inline(_ markdown: String, font: NSFont? = nil, context: MarkdownContext = MarkdownContext(), paragraph: Bool = false) -> NSAttributedString {
        let baseFont = font ?? bodyFont
        var attributes = baseAttributes(font: baseFont, context: context)
        attributes[.kern] = paragraph ? bodyFont.pointSize * 0.02 : 0
        let source = footnotes.resolve(in: references.resolve(in: markdown))
        guard let parsed = MarkdownInlineParser.parse(source) else {
            return NSAttributedString(string: markdown, attributes: attributes)
        }

        let result = NSMutableAttributedString(string: "")
        for piece in MarkdownInlineTag.pieces(of: parsed) {
            var text = piece.text
            let run = piece.attributes
            let tags = Set(piece.tags)
            var runAttributes = attributes
            var intent = run.inlinePresentationIntent ?? []
            if !tags.isDisjoint(with: [.b, .strong]) { intent.insert(.stronglyEmphasized) }
            if !tags.isDisjoint(with: [.i, .em]) { intent.insert(.emphasized) }
            if tags.contains(.del) { intent.insert(.strikethrough) }
            if tags.contains(.kbd) {
                intent.insert(.code)
                text = MarkdownInlineTag.keys(text)
            }
            let isSmall = !tags.isDisjoint(with: [.sub, .sup])
            let textFont = isSmall ? smaller(baseFont) : baseFont
            var runFont = inlineFont(from: textFont, code: intent.contains(.code), strong: intent.contains(.stronglyEmphasized))

            if isSmall { runAttributes[.baselineOffset] = textFont.pointSize * (tags.contains(.sup) ? 0.25 : -0.25) }
            if !tags.isDisjoint(with: [.ins, .u]) { runAttributes[.underlineStyle] = NSUnderlineStyle.single.rawValue }
            if tags.contains(.mark) { runAttributes[.backgroundColor] = MarkdownStyle.warning.withAlphaComponent(0.3) }
            if intent.contains(.emphasized) {
                runFont = NSFontManager.shared.convert(runFont, toHaveTrait: .italicFontMask)
            }
            if intent.contains(.strikethrough) {
                runAttributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
                runAttributes[.foregroundColor] = MarkdownStyle.descriptionText
            }
            if intent.contains(.code) {
                runAttributes[.markdownInlineCode] = MarkdownStyle.inlineCodeBackground
                runAttributes[.markdownInlineCodeFontSize] = textFont.pointSize * 0.875
            }
            if let link = run.link {
                runAttributes[.link] = link
                runAttributes[.foregroundColor] = MarkdownStyle.link
            }
            runAttributes[.font] = runFont
            if let link = run.link, let skill = SkillTag(url: link) {
                runAttributes.removeValue(forKey: .link)
                runAttributes[.foregroundColor] = MarkdownStyle.success
                runAttributes[.font] = MarkdownFont.body(drawnAt: baseFont.pointSize, weight: .medium)
                runAttributes[.toolTip] = skill.tooltip
                runAttributes[.markdownSkillTag] = link.absoluteString
                runAttributes[.kern] = 0
            }
            if let link = run.link {
                runAttributes.merge(footnotes.attributes(for: link, font: runFont)) { _, replacement in replacement }
            }
            result.append(NSAttributedString(string: text, attributes: runAttributes))
            if intent.contains(.code), !tags.contains(.kbd), let color = MarkdownColorModel.color(in: text) {
                result.append(swatch(color, font: runFont, attributes: runAttributes))
            }
        }
        removeSoftLineSpacing(from: result)
        return result
    }

    private func cell(_ markdown: String, font: NSFont, context: MarkdownContext) -> NSAttributedString {
        guard drawsTableFormulas else { return inline(markdown, font: font, context: context) }
        let formulas = MarkdownCellFormulas(markdown)
        guard !formulas.sources.isEmpty else { return inline(markdown, font: font, context: context) }
        return formulas.drawn(in: inline(formulas.text, font: font, context: context), font: font)
    }

    /// A dot of the colour a piece of code names, inside its chip.
    private func swatch(_ color: NSColor, font: NSFont, attributes: [NSAttributedString.Key: Any]) -> NSAttributedString {
        let (gap, size) = (font.pointSize * 0.4, font.pointSize * 0.66)
        let dot = MarkdownAdornmentAttachment(size: NSSize(width: gap + size, height: size), baseline: (font.capHeight - size) / 2) { rect in
            let circle = NSBezierPath(ovalIn: NSRect(x: rect.minX + gap, y: rect.minY, width: size, height: size).insetBy(dx: 0.5, dy: 0.5))
            color.setFill()
            circle.fill()
            MarkdownStyle.strongBorder.setStroke()
            circle.stroke()
        }
        return MarkdownAdornmentAttachment.text(dot, attributes: attributes, isLeading: false)
    }

    private func smaller(_ font: NSFont) -> NSFont {
        NSFont(descriptor: font.fontDescriptor, size: font.pointSize * 0.75) ?? font
    }

    private func inlineFont(from baseFont: NSFont, code: Bool, strong: Bool) -> NSFont {
        guard code || strong else { return baseFont }
        let traits = baseFont.fontDescriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any]
        let inheritedWeight = NSFont.Weight(rawValue: CGFloat((traits?[.weight] as? NSNumber)?.doubleValue ?? 0))
        let weight = strong ? NSFont.Weight.semibold : inheritedWeight
        let size = baseFont.pointSize * (code ? 0.875 : 1)
        let font = code
            ? MarkdownFont.code(drawnAt: size, weight: weight)
            : MarkdownFont.body(drawnAt: size, weight: weight)
        guard NSFontManager.shared.traits(of: baseFont).contains(.italicFontMask) else { return font }
        return NSFontManager.shared.convert(font, toHaveTrait: .italicFontMask)
    }

    private func appendQuote(_ lines: [String], index: inout Int, context: MarkdownContext, to result: NSMutableAttributedString) {
        var quotedLines: [String] = []
        while index < lines.count, let quote = captures(quotePattern, in: lines[index]).first {
            quotedLines.append(quote)
            index += 1
        }
        let alert = drawsAlerts ? MarkdownAlert.read(quotedLines) : nil
        var quotedContext = context
        quotedContext.indent += bodyFont.pointSize + 4
        quotedContext.quoteDepth += 1
        quotedContext.quoteOrigins.append(context.indent)
        quotedContext.alert = alert?.alert
        quotedContext.quoteBars[context.indent] = alert.map { MarkdownQuoteBar(color: $0.alert.color) }
        let text = NSMutableAttributedString(attributedString: renderBlocks(alert?.body ?? quotedLines, context: quotedContext))
        if let alert { insertTitle(of: alert.alert, context: quotedContext, into: text) }
        guard text.length > 0 else { return }
        let range = NSRange(location: 0, length: text.length)
        text.addAttribute(.markdownQuote, value: true, range: range)
        text.enumerateAttribute(.markdownQuoteDepth, in: range) { depth, range, _ in
            guard depth == nil else { return }
            text.addAttribute(.markdownQuoteDepth, value: quotedContext.quoteDepth, range: range)
        }
        text.enumerateAttribute(.markdownQuoteOrigins, in: range) { origins, range, _ in
            guard origins == nil else { return }
            text.addAttribute(.markdownQuoteOrigins, value: quotedContext.quoteOrigins, range: range)
        }
        if !quotedContext.quoteBars.isEmpty {
            text.enumerateAttribute(.markdownQuoteBars, in: range) { bars, range, _ in
                guard bars == nil else { return }
                text.addAttribute(.markdownQuoteBars, value: quotedContext.quoteBars, range: range)
            }
        }
        result.append(text)
    }

    private func insertTitle(of alert: MarkdownAlert, context: MarkdownContext, into body: NSMutableAttributedString) {
        let font = MarkdownFont.body(ofSize: typography.fontSize, weight: .medium)
        var attributes = baseAttributes(font: font, context: context)
        attributes[.foregroundColor] = alert.color
        let size = bodyFont.pointSize
        let icon = MarkdownAdornmentAttachment(size: NSSize(width: size * 1.5, height: size), baseline: (font.capHeight - size) / 2) { rect in
            alert.drawIcon(in: NSRect(x: rect.minX, y: rect.minY, width: size, height: size))
        }
        let title = NSMutableAttributedString(attributedString: MarkdownAdornmentAttachment.text(icon, attributes: attributes, isLeading: true))
        title.append(NSAttributedString(string: alert.title + (body.length > 0 ? "\n" : ""), attributes: attributes))
        setMargin(body.length > 0 ? size * 0.5 : 0, before: false, in: NSRange(location: 0, length: title.length), text: title)
        if body.length > 0 {
            setMargin(0, before: true, in: (body.string as NSString).paragraphRange(for: NSRange(location: 0, length: 0)), text: body)
        }
        body.insert(title, at: 0)
    }

    private func appendFencedCode(
        _ lines: [String],
        fence: String,
        language: String?,
        index: inout Int,
        context: MarkdownContext,
        to result: NSMutableAttributedString
    ) {
        index += 1
        var codeLines: [String] = []
        var isClosed = false
        while index < lines.count {
            let closing = captures(fencePattern, in: lines[index])
            if closing.count == 2,
               closing[0].count >= fence.count,
               closing[0].first == fence.first,
               closing[1].trimmingCharacters(in: .whitespaces).isEmpty
            {
                isClosed = true
                index += 1
                break
            }
            codeLines.append(lines[index])
            index += 1
        }

        var code = codeLines.joined(separator: "\n")
        if isClosed, !codeLines.isEmpty {
            code += "\n"
        }
        appendCode(code, language: language, context: context, to: result)
        if index < lines.count, !code.hasSuffix("\n") {
            result.append(NSAttributedString(string: "\n", attributes: baseAttributes(context: context)))
        }
    }

    private func appendIndentedCode(
        _ lines: [String],
        index: inout Int,
        context: MarkdownContext,
        to result: NSMutableAttributedString
    ) {
        var codeLines: [String] = []
        while index < lines.count {
            let line = lines[index]
            if line.hasPrefix("    ") {
                codeLines.append(String(line.dropFirst(4)))
            } else if line.hasPrefix("\t") {
                codeLines.append(String(line.dropFirst()))
            } else if line.isEmpty {
                codeLines.append("")
            } else {
                break
            }
            index += 1
        }
        appendCode(codeLines.joined(separator: "\n"), context: context, to: result)
        if index < lines.count {
            result.append(NSAttributedString(string: "\n", attributes: baseAttributes(context: context)))
        }
    }

    private func appendCode(_ code: String, language: String? = nil, context: MarkdownContext, to result: NSMutableAttributedString) {
        let visibleCode = code.isEmpty ? "\n" : code
        let highlighted = NSMutableAttributedString(attributedString: codeHighlighter.attributedString(code: visibleCode, language: language))
        let style = paragraphStyle(context: context)
        style.firstLineHeadIndent += 16
        style.headIndent += 16
        style.tailIndent -= 16
        style.minimumLineHeight = bodyFont.pointSize * 0.85 * 1.6
        style.maximumLineHeight = style.minimumLineHeight
        style.lineSpacing = 0
        style.paragraphSpacing = 4
        style.lineBreakMode = .byCharWrapping
        highlighted.addAttributes([
            .paragraphStyle: style,
            .markdownCodeBlock: MarkdownCodeBlock(language: language, source: code),
            .markdownBlockIndent: context.indent,
            .markdownBodyFontSize: bodyFont.pointSize,
        ], range: NSRange(location: 0, length: highlighted.length))
        result.append(highlighted)
    }

    private func renderHeading(_ markdown: String, level: Int, context: MarkdownContext) -> NSAttributedString {
        let font = MarkdownFont.body(ofSize: typography.fontSize * typography.headingScale(level: level), weight: .bold)
        let margin = headingMargin(level: level)
        let text = NSMutableAttributedString(attributedString: inline(markdown, font: font, context: context))
        let string = text.string as NSString
        var location = 0
        while location < string.length {
            let range = string.paragraphRange(for: NSRange(location: location, length: 0))
            let style = paragraphStyle(context: context)
            style.minimumLineHeight = font.pointSize * 1.25
            style.maximumLineHeight = style.minimumLineHeight
            style.paragraphSpacingBefore = location == 0 ? margin : 0
            style.paragraphSpacing = NSMaxRange(range) == string.length ? margin : 0
            text.addAttribute(.paragraphStyle, value: style, range: range)
            location = NSMaxRange(range)
        }
        return text
    }

    private func headingMargin(level: Int) -> CGFloat {
        let ems = 0.4 * typography.headerMultiple * typography.marginMultiple * typography.headingScale(level: level)
        return bodyFont.pointSize * max(1, ems)
    }

    private func appendThematicBreak(context: MarkdownContext, to result: NSMutableAttributedString) {
        let style = paragraphStyle(context: context)
        style.minimumLineHeight = 1
        style.maximumLineHeight = style.minimumLineHeight
        style.paragraphSpacing = 0
        result.append(NSAttributedString(string: "\n", attributes: [
            .font: NSFont.app(ofSize: 1),
            .paragraphStyle: style,
            .markdownThematicBreak: context.indent,
        ]))
    }

    private func appendList(_ lines: [String], index: inout Int, context: MarkdownContext, to result: NSMutableAttributedString) {
        guard let first = MarkdownBlocks.listItem(in: lines[index]) else { return }
        let listStart = result.length
        var number = first.number
        while index < lines.count,
              let item = MarkdownBlocks.listItem(in: lines[index]),
              item.kind == first.kind, item.indent < first.contentIndent
        {
            index += 1
            let task = MarkdownBlocks.task(in: item.text)
            let itemLines = collectListItem(lines, firstLine: task?.text ?? item.text, contentIndent: item.contentIndent, index: &index)
            let bullet = typography.listMarker == .dash ? "-" : ["•", "◦", "▪"][min(2, context.listDepth)]
            let marker = number.map { "\($0)." } ?? bullet
            let markerIndent = context.indent
            let itemStart = result.length
            appendListItem(itemLines, marker: marker, checked: task?.checked, markerIndent: markerIndent, context: context, to: result)
            markBlock(in: result, from: itemStart, margin: margin(0.33))
            if let current = number { number = current + 1 }

            let next = nextNonemptyLine(in: lines, from: index)
            guard next < lines.count,
                  let sibling = MarkdownBlocks.listItem(in: lines[next]),
                  sibling.kind == first.kind, sibling.indent < first.contentIndent
            else { break }
            if !result.string.hasSuffix("\n") {
                result.append(NSAttributedString(string: "\n", attributes: baseAttributes(context: context)))
            }
            for _ in index ..< next {
                result.append(NSAttributedString(string: "\n", attributes: spacerAttributes(context: context)))
            }
            index = next
        }
        let range = NSRange(location: listStart, length: result.length - listStart)
        let list = NSMutableAttributedString(attributedString: result.attributedSubstring(from: range))
        collapseBlockMargins(in: list)
        result.replaceCharacters(in: range, with: list)
    }

    private func collectListItem(_ lines: [String], firstLine: String, contentIndent: Int, index: inout Int) -> [String] {
        var itemLines = [firstLine]
        var permitsLazyContinuation = !startsBlock(firstLine)
        while index < lines.count {
            let line = lines[index]
            if line.isEmpty {
                let next = nextNonemptyLine(in: lines, from: index)
                guard next < lines.count, MarkdownBlocks.indentation(of: lines[next]) >= contentIndent else { break }
                itemLines.append("")
                permitsLazyContinuation = false
                index += 1
                continue
            }
            if MarkdownBlocks.indentation(of: line) >= contentIndent {
                var content = MarkdownBlocks.droppingIndent(contentIndent, from: line)
                let optionalIndent = MarkdownBlocks.indentation(of: content)
                if optionalIndent < 4, !startsBlock(content) {
                    content = MarkdownBlocks.droppingIndent(optionalIndent, from: content)
                }
                itemLines.append(content)
                if startsBlock(content) { permitsLazyContinuation = false }
                index += 1
                continue
            }
            guard permitsLazyContinuation, !startsBlock(line),
                  MarkdownBlocks.setextLevel(line) == nil,
                  !MarkdownTable.startsTable(lines: lines, start: index)
            else { break }
            itemLines.append(line)
            index += 1
        }
        return itemLines
    }

    private func appendListItem(
        _ lines: [String], marker: String, checked: Bool?, markerIndent: CGFloat,
        context: MarkdownContext, to result: NSMutableAttributedString
    ) {
        let markerFont = marker.first?.isNumber == true ? NSFont.appMonospacedDigit(ofSize: typography.fontSize, weight: .regular) : bodyFont
        let markerWidth = (marker as NSString).size(withAttributes: [.font: markerFont]).width
        let contentIndent = markerIndent + max(bodyFont.pointSize * 2, ceil(markerWidth + 10))
        var itemContext = context
        itemContext.indent = contentIndent
        itemContext.listDepth += 1
        let body = NSMutableAttributedString(attributedString: renderBlocks(lines, context: itemContext, paragraphsUseKern: lines.contains("")))
        let style = ((body.length > 0 ? body.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle : nil)?.mutableCopy() as? NSMutableParagraphStyle)
            ?? paragraphStyle(context: itemContext)
        style.firstLineHeadIndent = checked == nil ? max(markerIndent, contentIndent - markerWidth - bodyFont.pointSize * 0.5) : markerIndent
        style.headIndent = max(contentIndent, style.headIndent)
        style.tabStops = [NSTextTab(textAlignment: .left, location: style.headIndent)]
        var attributes = baseAttributes(context: context)
        attributes[.paragraphStyle] = style
        attributes[.foregroundColor] = MarkdownStyle.secondaryText
        attributes[.kern] = 0
        attributes[.font] = markerFont
        if let checked {
            attributes[.markdownTaskMarker] = MarkdownTaskMarker(checked: checked, indent: markerIndent)
        }
        result.append(NSAttributedString(string: checked == nil ? "\(marker)\t" : "\t", attributes: attributes))
        if body.length > 0 {
            let firstParagraph = (body.string as NSString).paragraphRange(for: NSRange(location: 0, length: 0))
            body.addAttribute(.paragraphStyle, value: style, range: firstParagraph)
        }
        result.append(body)
    }

    private func nextNonemptyLine(in lines: [String], from start: Int) -> Int {
        var index = start
        while index < lines.count, lines[index].isEmpty { index += 1 }
        return index
    }

    private func startsBlock(_ line: String) -> Bool {
        line.isEmpty || isIndentedCode(line) || heading(in: line) != nil || MarkdownBlocks.listItem(in: line) != nil
            || MarkdownBlocks.isThematicBreak(line)
            || !captures(fencePattern, in: line).isEmpty || !captures(quotePattern, in: line).isEmpty
    }

    private func isIndentedCode(_ line: String) -> Bool {
        line.hasPrefix("    ") || line.hasPrefix("\t")
    }

    private func heading(in line: String) -> (level: Int, text: String)? {
        let values = captures(headingPattern, in: line)
        guard values.count == 2 else { return nil }
        var text = values[1].trimmingCharacters(in: .whitespaces)
        if let closing = text.range(of: "[ \\t]+#+$", options: .regularExpression) {
            text.removeSubrange(closing)
        }
        return (values[0].count, text)
    }

    private func captures(_ expression: NSRegularExpression, in text: String) -> [String] {
        let range = NSRange(text.startIndex..., in: text)
        guard let match = expression.firstMatch(in: text, range: range) else { return [] }
        return (1 ..< match.numberOfRanges).map { index in
            guard let range = Range(match.range(at: index), in: text) else { return "" }
            return String(text[range])
        }
    }

    private func baseAttributes(font: NSFont? = nil, context: MarkdownContext = MarkdownContext()) -> [NSAttributedString.Key: Any] {
        [.font: font ?? bodyFont,
         .markdownLineFont: font ?? bodyFont,
         .foregroundColor: context.quoteDepth > 0 && context.alert == nil ? MarkdownStyle.secondaryText : MarkdownStyle.text,
         .paragraphStyle: paragraphStyle(context: context),
         .markdownBodyFontSize: bodyFont.pointSize,
         .kern: 0]
    }

    private func paragraphStyle(context: MarkdownContext = MarkdownContext()) -> NSMutableParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = bodyFont.pointSize * typography.lineHeight
        style.paragraphSpacing = margin(0.5)
        style.lineBreakMode = .byWordWrapping
        style.firstLineHeadIndent = context.indent
        style.headIndent = context.indent
        style.tailIndent = -bodyFont.pointSize * CGFloat(context.quoteDepth)
        return style
    }

    private func spacerAttributes(context: MarkdownContext = MarkdownContext()) -> [NSAttributedString.Key: Any] {
        let style = NSMutableParagraphStyle()
        style.minimumLineHeight = 0
        style.maximumLineHeight = 0
        style.firstLineHeadIndent = context.indent
        style.headIndent = context.indent
        return [.font: NSFont.app(ofSize: 1), .paragraphStyle: style, .markdownSpacer: true]
    }

    private func removeSoftLineSpacing(from text: NSMutableAttributedString) {
        let string = text.string as NSString
        var location = 0
        while location < string.length {
            let newline = string.range(of: "\n", range: NSRange(location: location, length: string.length - location))
            guard newline.location != NSNotFound else { return }
            let style = (text.attribute(.paragraphStyle, at: location, effectiveRange: nil) as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle
                ?? paragraphStyle()
            style.paragraphSpacing = 0
            text.addAttribute(.paragraphStyle, value: style, range: NSRange(location: location, length: newline.location - location + 1))
            location = newline.location + 1
        }
    }

    private func markBlock(in text: NSMutableAttributedString, from start: Int, margin: CGFloat, paragraph: Bool = false) {
        guard text.length > start else { return }
        let range = NSRange(location: start, length: text.length - start)
        let firstStyle = text.attribute(.paragraphStyle, at: start, effectiveRange: nil) as? NSParagraphStyle
        let lastStyle = text.attribute(.paragraphStyle, at: NSMaxRange(range) - 1, effectiveRange: nil) as? NSParagraphStyle
        let spacing = MarkdownBlockSpacing(
            before: max(margin, firstStyle?.paragraphSpacingBefore ?? 0),
            after: max(margin, lastStyle?.paragraphSpacing ?? 0),
            isParagraph: paragraph
        )
        text.addAttribute(.markdownBlockSpacing, value: spacing, range: range)
    }

    private func collapseBlockMargins(in text: NSMutableAttributedString) {
        guard text.length > 0 else { return }
        var blocks: [(MarkdownBlockSpacing, NSRange)] = []
        text.enumerateAttribute(.markdownBlockSpacing, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            guard let spacing = value as? MarkdownBlockSpacing else { return }
            blocks.append((spacing, range))
        }
        guard !blocks.isEmpty else { return }
        if blocks[0].0.isParagraph { blocks[0].0.before = 4 }
        if blocks[blocks.count - 1].0.isParagraph { blocks[blocks.count - 1].0.after = 4 }
        for index in blocks.indices.dropFirst() {
            blocks[index - 1].0.after = max(blocks[index - 1].0.after, blocks[index].0.before)
            blocks[index].0.before = 0
        }
        let string = text.string as NSString
        for (spacing, range) in blocks {
            let first = string.paragraphRange(for: NSRange(location: range.location, length: 0))
            let last = string.paragraphRange(for: NSRange(location: NSMaxRange(range) - 1, length: 0))
            setMargin(spacing.before, before: true, in: first, text: text)
            setMargin(spacing.after, before: false, in: last, text: text)
        }
    }

    private func setMargin(_ margin: CGFloat, before: Bool, in paragraph: NSRange, text: NSMutableAttributedString) {
        guard paragraph.length > 0,
              let style = (text.attribute(.paragraphStyle, at: paragraph.location, effectiveRange: nil) as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle else { return }
        if before { style.paragraphSpacingBefore = margin } else { style.paragraphSpacing = margin }
        text.addAttribute(.paragraphStyle, value: style, range: paragraph)
    }
}

public final class MarkdownBlockSpacing: NSObject {
    var before: CGFloat
    var after: CGFloat
    public let isParagraph: Bool

    init(before: CGFloat, after: CGFloat, isParagraph: Bool) {
        self.before = before
        self.after = after
        self.isParagraph = isParagraph
    }
}

extension NSAttributedString.Key {
    static let markdownInlineCode = NSAttributedString.Key("MarkdownInlineCode")
    static let markdownQuote = NSAttributedString.Key("MarkdownQuote")
    public static let markdownBlockSpacing = NSAttributedString.Key("MarkdownBlockSpacing")
    static let markdownSpacer = NSAttributedString.Key("MarkdownSpacer")
    public static let markdownBodyFontSize = NSAttributedString.Key("MarkdownBodyFontSize")
    static let markdownLineFont = NSAttributedString.Key("MarkdownLineFont")
}
