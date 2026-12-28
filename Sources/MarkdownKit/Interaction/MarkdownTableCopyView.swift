import AppKit
import Hugeicons

@MainActor
final class MarkdownTableCopyView: NSView {
    var metadata: MarkdownTableMetadata? {
        didSet {
            if oldValue?.source != metadata?.source {
                resetCopyFeedback()
            }
        }
    }

    var isTableHovered = false {
        didSet { updateVisibility() }
    }

    var onCopy: ((String) -> Void)?

    private let copyButton = MarkdownActionButton()
    private var isCopyFocused = false
    private var pendingSource: String?

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        copyButton.variant = .outlined
        copyButton.title = "Copy table"
        copyButton.toolTip = copyButton.title
        copyButton.image = .hugeiconTemplate(.copy01, size: 14)
        copyButton.imagePosition = .imageOnly
        copyButton.target = self
        copyButton.action = #selector(copyTable)
        copyButton.setAccessibilityLabel(copyButton.title)
        copyButton.setAccessibilityIdentifier("markdown.table.copy")
        copyButton.onFocusChanged = { [weak self] focused in
            self?.isCopyFocused = focused
            self?.updateVisibility()
        }
        copyButton.onCopyFeedbackChanged = { [weak self] _ in self?.updateVisibility() }
        setAccessibilityRole(.group)
        setAccessibilityElement(true)
        addSubview(copyButton)
        updateVisibility()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        copyButton.frame = bounds
    }

    override func mouseEntered(with _: NSEvent) {
        isTableHovered = true
    }

    override func mouseExited(with _: NSEvent) {
        isTableHovered = false
    }

    override func accessibilityChildren() -> [Any]? {
        NSAccessibility.unignoredChildren(from: [copyButton])
    }

    func copyDidComplete(text: String) {
        guard pendingSource == text, metadata?.source == text else { return }
        pendingSource = nil
        copyButton.showCopied()
    }

    func resetCopyFeedback() {
        pendingSource = nil
        copyButton.resetCopyFeedback()
    }

    private func updateVisibility() {
        MarkdownVisibility.setVisible(isTableHovered || isCopyFocused || copyButton.isShowingCopyFeedback, for: copyButton, duration: 0.2, timing: .easeInEaseOut)
        needsDisplay = true
    }

    @objc private func copyTable() {
        guard let metadata else { return }
        pendingSource = metadata.source
        onCopy?(metadata.source)
    }
}
