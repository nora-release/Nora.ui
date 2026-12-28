import AppKit
import ContentKit
import CoreImage
import Hugeicons
import ThemeKit
import UniformTypeIdentifiers

@MainActor
final class MarkdownCodeHeaderView: NSView {
    var block: MarkdownCodeBlock? {
        didSet {
            if oldValue?.source != block?.source || oldValue?.ordinal != block?.ordinal {
                resetCopyFeedback()
                fileExporter.cancel()
            }
            language.stringValue = block?.headerTitle ?? "Code"
            language.toolTip = language.stringValue
            fileIcon.image = block?.headerIcon ?? MarkdownFileIcon.image(language: nil)
            fileIcon.isHidden = fileIcon.image == nil
            needsLayout = true
            let collapsed = block?.isCollapsed ?? false
            toggleButton.image = .hugeiconTemplate(collapsed ? .arrowRight01 : .arrowDown01, size: 14)
            toggleButton.title = collapsed ? "Expand code" : "Collapse code"
            toggleButton.toolTip = toggleButton.title
            toggleButton.setAccessibilityLabel(toggleButton.title)
            toggleButton.setAccessibilityValue(!collapsed)
            toggleButton.isCodeExpanded = !collapsed
            toggleButton.setAccessibilityIdentifier("markdown.code.toggle.\(block?.ordinal ?? 0)")
            let snippet = block?.isSnippet == true
            languageGroup.isHidden = snippet
            toggleButton.isHidden = snippet
            downloadButton.isHidden = snippet
            updateVisibility()
        }
    }
    var isCodeHovered = false {
        didSet { updateVisibility() }
    }
    var inheritsDescriptionColor = false {
        didSet {
            guard oldValue != inheritsDescriptionColor else { return }
            language.textColor = inheritsDescriptionColor ? MarkdownStyle.descriptionText : MarkdownStyle.text
        }
    }
    var onCopy: ((String) -> Void)?
    var onToggle: ((Int) -> Void)?

    private let language = MarkdownNativeLabel()
    private let languageGroup = NSView()
    private let fileIcon = NSImageView()
    private let copyButton = MarkdownActionButton()
    private let downloadButton = MarkdownActionButton()
    private let toggleButton = MarkdownCodeToggleButton()
    private var fileExporter = MarkdownFileExporter()
    private var isCopyFocused = false
    private var isDownloadFocused = false
    private var pendingCopy: String?
    private let grayscaleFilter = CIFilter(name: "CIColorControls", parameters: [kCIInputSaturationKey: 0])

    static let titleLeading: CGFloat = 12
    /// The title and icon draw at this opacity, the icon in grayscale, until the block is hovered.
    static let restingTitleOpacity: CGFloat = 0.5
    private static let titleTrailingGap: CGFloat = 8
    private static let buttonSize: CGFloat = 24
    private static let buttonGap: CGFloat = 4
    private static let trailingInset: CGFloat = 4
    private static let iconWidth: CGFloat = 22

    /// The narrowest header that still shows its whole title beside the download, copy and toggle buttons.
    static func minimumWidth(title: String, hasIcon: Bool) -> CGFloat {
        let titleWidth = ceil((title as NSString).size(withAttributes: [.font: MarkdownFont.body(ofSize: 13)]).width)
        let buttons = trailingInset + buttonSize * 3 + buttonGap * 2
        return titleLeading + (hasIcon ? iconWidth : 0) + titleWidth + titleTrailingGap + buttons
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        clipsToBounds = false
        language.font = MarkdownFont.body(ofSize: 13)
        language.textColor = MarkdownStyle.text
        language.lineBreakMode = .byTruncatingTail
        language.setAccessibilityElement(true)
        language.setAccessibilityRole(.staticText)
        fileIcon.contentTintColor = nil
        fileIcon.setAccessibilityElement(false)
        copyButton.title = "Copy code"
        copyButton.toolTip = copyButton.title
        copyButton.image = .hugeiconTemplate(.copy01, size: 14)
        copyButton.imagePosition = .imageOnly
        copyButton.target = self
        copyButton.action = #selector(copyCode)
        copyButton.setAccessibilityLabel(copyButton.title)
        copyButton.setAccessibilityIdentifier("markdown.code.copy")
        copyButton.setAccessibilityElement(true)
        copyButton.setAccessibilityRole(.button)
        copyButton.onFocusChanged = { [weak self] focused in
            self?.isCopyFocused = focused
            self?.updateVisibility()
        }
        copyButton.onCopyFeedbackChanged = { [weak self] _ in self?.updateVisibility() }
        downloadButton.title = "Download code"
        downloadButton.toolTip = downloadButton.title
        downloadButton.image = .hugeiconTemplate(.download04, size: 14)
        downloadButton.imagePosition = .imageOnly
        downloadButton.target = self
        downloadButton.action = #selector(downloadCode)
        downloadButton.setAccessibilityLabel(downloadButton.title)
        downloadButton.setAccessibilityIdentifier("markdown.code.download")
        downloadButton.setAccessibilityElement(true)
        downloadButton.setAccessibilityRole(.button)
        downloadButton.onFocusChanged = { [weak self] focused in
            self?.isDownloadFocused = focused
            self?.updateVisibility()
        }
        toggleButton.imagePosition = .imageOnly
        toggleButton.target = self
        toggleButton.action = #selector(toggleCode)
        toggleButton.setAccessibilityRole(.disclosureTriangle)
        toggleButton.setAccessibilityElement(true)
        languageGroup.wantsLayer = true
        for child in [fileIcon, language] { languageGroup.addSubview(child) }
        for child in [languageGroup, copyButton, downloadButton, toggleButton] { addSubview(child) }
        setAccessibilityRole(.group)
        setAccessibilityElement(true)
        updateVisibility()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    convenience init(frame frameRect: NSRect, fileExporter: MarkdownFileExporter) {
        self.init(frame: frameRect)
        self.fileExporter = fileExporter
    }

    override func layout() {
        super.layout()
        if block?.isSnippet == true {
            let buttonWidth = min(24, max(0, bounds.width - 8))
            copyButton.frame = NSRect(x: max(0, bounds.width - 8 - buttonWidth), y: (bounds.height - 24) / 2, width: buttonWidth, height: 24)
            return
        }
        let size = Self.buttonSize
        let gap = Self.buttonGap
        let buttonWidth = min(size, max(0, (bounds.width - Self.titleLeading) / 3))
        let right = max(0, bounds.width - Self.trailingInset)
        toggleButton.frame = NSRect(x: max(0, right - buttonWidth), y: 4, width: buttonWidth, height: size)
        copyButton.frame = NSRect(x: max(0, toggleButton.frame.minX - buttonWidth - gap), y: 4, width: buttonWidth, height: size)
        downloadButton.frame = NSRect(x: max(0, copyButton.frame.minX - buttonWidth - gap), y: 4, width: buttonWidth, height: size)
        let titleHeight = min(MarkdownTextLayoutManager.codeHeaderHeight, ThemeTypography.scaled(13 * 1.6))
        let titleRight = downloadButton.frame.minX - Self.titleTrailingGap
        languageGroup.frame = NSRect(x: Self.titleLeading, y: (32 - titleHeight) / 2,
                                     width: max(0, titleRight - Self.titleLeading), height: titleHeight)
        fileIcon.frame = NSRect(x: 0, y: (titleHeight - 18) / 2, width: 18, height: 18)
        let titleX: CGFloat = fileIcon.isHidden ? 0 : Self.iconWidth
        language.frame = NSRect(x: titleX, y: 0, width: max(0, languageGroup.bounds.width - titleX), height: titleHeight)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        if block?.isSnippet == true { return hit === copyButton ? hit : nil }
        return hit === language || hit === fileIcon || hit === languageGroup ? self : hit
    }

    override func mouseDown(with _: NSEvent) {
        toggleCode()
    }

    override func mouseEntered(with _: NSEvent) { isCodeHovered = true }
    override func mouseExited(with _: NSEvent) { isCodeHovered = false }

    override func accessibilityChildren() -> [Any]? {
        block?.isSnippet == true ? [copyButton] : [language, copyButton, downloadButton, toggleButton]
    }

    func copyDidComplete(text: String) {
        guard pendingCopy == text else { return }
        pendingCopy = nil
        copyButton.showCopied()
    }

    func resetCopyFeedback() {
        pendingCopy = nil
        copyButton.resetCopyFeedback()
    }

    private func updateVisibility() {
        let hoveredOrFocused = isCodeHovered || isCopyFocused || isDownloadFocused
        MarkdownVisibility.setVisible(block?.isSnippet == true || hoveredOrFocused || copyButton.isShowingCopyFeedback, for: copyButton,
                                      duration: block?.isSnippet == true ? 0 : 0.2, timing: .easeInEaseOut)
        MarkdownVisibility.setVisible(block?.isSnippet != true && hoveredOrFocused, for: downloadButton, duration: 0.2, timing: .easeInEaseOut)
        MarkdownVisibility.setOpacity(isCodeHovered ? 1 : Self.restingTitleOpacity, for: languageGroup, duration: 0)
        languageGroup.layer?.filters = isCodeHovered ? [] : grayscaleFilter.map { [$0] } ?? []
    }

    @objc private func copyCode() {
        guard let block else { return }
        pendingCopy = block.source
        onCopy?(block.source)
    }

    @objc private func toggleCode() {
        guard let block, !block.isSnippet else { return }
        onToggle?(block.ordinal)
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil { fileExporter.cancel() }
        super.viewWillMove(toWindow: newWindow)
    }

    @objc private func downloadCode() {
        guard let block, !block.isSnippet else { return }
        // A file's own code saves under its name; a diff of it is not that file.
        let filename = block.title.flatMap { MarkdownDiffLines.isDiff(block.language) ? nil : $0 }
            ?? ContentExport.codeFilename(language: block.language)
        fileExporter.save(data: Data(block.source.utf8), filename: filename,
                          contentType: UTType(filenameExtension: (filename as NSString).pathExtension) ?? .plainText,
                          window: window, onError: { [weak self] error in
            guard let self else { return }
            MarkdownPopups.presenter?.showFailure("Could not save the code", error: error, beside: downloadButton)
        })
    }
}

@MainActor
private final class MarkdownCodeToggleButton: MarkdownActionButton {
    var isCodeExpanded = true
    override func accessibilityRole() -> NSAccessibility.Role? { .disclosureTriangle }
    override func isAccessibilityExpanded() -> Bool { isCodeExpanded }
}
