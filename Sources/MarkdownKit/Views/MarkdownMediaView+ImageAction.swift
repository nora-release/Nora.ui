import AppKit
import ContentKit
import Hugeicons
import ThemeKit

/// The host's image action over an image: a dark pill with an icon and a
/// label in the image's top-right corner, shown on hover, and an item in the
/// image's menu.
extension MarkdownMediaView {
    static let imageActionInset: CGFloat = 8
    static let imageActionHeight: CGFloat = 24

    func setUpImageActionButton() {
        imageActionButton.variant = .overlay
        imageActionButton.imagePosition = .imageLeading
        imageActionButton.target = self
        imageActionButton.action = #selector(performImageActionFromButton)
        imageActionButton.isHidden = true
        imageActionButton.setAccessibilityIdentifier("markdown.media.imageAction")
    }

    /// The pill's width for its current label.
    var imageActionWidth: CGFloat { imageActionButton.fittingWidth }

    /// The action, when this image takes it and is ready.
    private var offeredImageAction: ImageAction? {
        guard let imageAction, let attachment, attachment.kind == .image, isImageAvailable, imageURL != nil,
              imageAction.isAvailable(attachment) else { return nil }
        return imageAction
    }

    func updateImageActionButton() {
        guard let action = offeredImageAction, let attachment else {
            imageActionButton.isHidden = true
            return
        }
        let done = action.isDone(attachment)
        let title = done ? action.doneTitle : action.title
        imageActionButton.image = (done ? .tick02 : Hugeicon(symbolName: action.symbol)).map { .hugeiconTemplate($0, size: 14) }
        imageActionButton.title = title
        imageActionButton.setAccessibilityLabel(title)
        imageActionButton.isEnabled = !done && !isPerformingImageAction
        imageActionButton.isLoading = isPerformingImageAction
        imageActionButton.isHidden = false
        needsLayout = true
        let focused = window?.firstResponder === imageActionButton
        MarkdownVisibility.setVisible(isHovered || focused, for: imageActionButton, duration: 0.12)
    }

    func imageActionMenuItem() -> MarkdownMenuItem? {
        guard let action = offeredImageAction, let attachment else { return nil }
        let done = action.isDone(attachment)
        return imageMenuItem(
            "action", title: done ? action.doneTitle : action.title,
            icon: done ? .tick02 : Hugeicon(symbolName: action.symbol),
            isEnabled: !done && !isPerformingImageAction
        ) { $0.performImageAction() }
    }

    @objc private func performImageActionFromButton() {
        performImageAction()
    }

    private func performImageAction() {
        guard let action = offeredImageAction, let attachment, let imageURL, !isPerformingImageAction,
              !action.isDone(attachment) else { return }
        let currentRevision = revision
        isPerformingImageAction = true
        updateImageActionButton()
        Task { [weak self] in
            var failure: Error?
            do {
                try await action.perform(attachment, imageURL)
            } catch is CancellationError {
            } catch {
                failure = error
            }
            guard let self, revision == currentRevision else { return }
            isPerformingImageAction = false
            updateImageActionButton()
            if let failure {
                MarkdownPopups.presenter?.showFailure("\(action.title) failed", error: failure, beside: imageActionButton)
            }
        }
    }
}
