import AppKit
import AVKit
import Hugeicons
import ThemeKit
import RevealKit
import UniformTypeIdentifiers
import ContentKit

@MainActor
public final class MarkdownMediaView: NSView {
    private let imageView = MarkdownPreviewImageView()
    private let revealView = RevealBoxView()
    public var onRetryGeneration: ((String) -> Void)?
    private let playerView = AVPlayerView()
    private let audioView = MarkdownAudioPlayerView()
    public var cropsImageToFill = false { didSet { needsLayout = true } }
    /// The image it shows, once that has loaded.
    public var availableImage: NSImage? { isImageAvailable ? imageView.image : nil }
    /// What it shows when that is a picture, whether or not it has loaded. None while one is still
    /// being drawn.
    public var picture: MarkdownPicture? {
        guard let attachment, attachment.kind == .image, !attachment.source.isEmpty, let urlProvider else { return nil }
        let loader = MarkdownPreviewAssetLoader()
        return MarkdownPicture(id: "\(attachment.id) \(attachment.source)", name: attachment.name, view: self) {
            try await Data(contentsOf: loader.imageURL(urlProvider(attachment)))
        }
    }

    private let videoMask = MarkdownVideoPreviewMaskView()
    private let playerObservation = MarkdownMediaPlayerObservation()
    private let nameLabel = NSTextField(labelWithString: "")
    private let statusLabel = NSTextField(labelWithString: "")
    private let openButton = MarkdownActionButton()
    let imageActionButton = MarkdownActionButton()
    var cornerRadius: CGFloat = 8 { didSet { if cornerRadius != oldValue { updateAppearance() } } }
    /// Offered over this image when the host says it takes it.
    public var imageAction: ImageAction? { didSet { updateImageAction() } }
    /// Opens the link around a picture. Without it a click shows such a picture larger, as it does any other.
    public var onOpenLink: ((URL) -> Void)?
    /// Offers "Annotate…" in the image's menu, handed the image's local file.
    public var onAnnotate: ((MediaAttachment, URL) -> Void)?
    var isPerformingImageAction = false
    private let imageExporter: MarkdownFileExporter
    private var imageLoader: MarkdownPreviewAssetLoader?
    private(set) var imageURL: URL?
    private var loadTask: Task<Void, Never>?
    private(set) var revision: UInt64 = 0
    private(set) var attachment: MediaAttachment?
    private var urlProvider: MediaURLProvider?
    /// The picture's own size, once that has loaded, or that of what stands for one that did not.
    public private(set) var imageSize: NSSize?
    private var videoSize: NSSize?
    private(set) var isImageAvailable = false
    private var isPlaying = false
    private var isShownAsBadge = false
    private let skeleton = CAGradientLayer()
    private lazy var hover = MarkdownHoverTracker(view: self) { [weak self] _, _ in
        self?.updateImageAction()
        self?.updatePlayerControls()
        self?.updateVideoPreview()
    }
    var isHovered: Bool { hover.isHovered }
    private var controlsHideTask: Task<Void, Never>?
    private var windowUpdateObserver: MarkdownMediaWindowObservation?
    private var onHeightChanged: (() -> Void)?
    private var onOpen: (() -> Void)?
    private(set) var player: AVPlayer?
    private(set) var isLoading = false

    public override var isFlipped: Bool { true }

    public override convenience init(frame frameRect: NSRect) {
        self.init(frame: frameRect, imageExporter: MarkdownFileExporter())
    }

    init(frame frameRect: NSRect, imageExporter: MarkdownFileExporter) {
        self.imageExporter = imageExporter
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = cornerRadius
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.insertSublayer(skeleton, at: 0)
        skeleton.isHidden = true
        imageView.imageScaling = .scaleProportionallyDown
        imageView.animates = true
        imageView.onOpen = { [weak self] in self?.openLink() == true || self?.openImagePreview() == true }
        imageView.onFocusChanged = { [weak self] in self?.updateImageAction() }
        imageView.onContextClick = { [weak self] in self?.openImageMenu(with: $0) ?? false }
        playerView.controlsStyle = .inline
        playerView.videoGravity = .resizeAspect
        nameLabel.font = MarkdownFont.body(ofSize: 12, weight: .medium)
        nameLabel.textColor = MarkdownStyle.secondaryText
        nameLabel.lineBreakMode = .byTruncatingMiddle
        statusLabel.font = MarkdownFont.body(ofSize: 12)
        statusLabel.textColor = MarkdownStyle.secondaryText
        statusLabel.lineBreakMode = .byTruncatingTail
        openButton.title = "Open"
        openButton.variant = .outlined
        openButton.setAccessibilityLabel("Open preview")
        openButton.toolTip = "Open preview"
        openButton.target = self
        openButton.action = #selector(open)
        setUpImageActionButton()
        revealView.isHidden = true
        for child in [imageView, revealView, playerView, audioView, videoMask, nameLabel, statusLabel, openButton, imageActionButton] { addSubview(child) }
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public func configure(attachment: MediaAttachment, urlProvider: @escaping MediaURLProvider, onHeightChanged: @escaping () -> Void, onOpen: @escaping () -> Void) {
        self.onHeightChanged = onHeightChanged
        self.onOpen = onOpen
        nameLabel.stringValue = attachment.name
        setAccessibilityLabel(attachment.name)
        guard self.attachment != attachment else { return }
        invalidate()
        self.attachment = attachment
        self.urlProvider = urlProvider
        if let generation = attachment.generation {
            showGeneration(generation, attachment: attachment, urlProvider: urlProvider)
            return
        }
        revealView.isHidden = true
        revealView.clear()
        imageView.isHidden = attachment.kind != .image
        nameLabel.isHidden = attachment.kind != .file
        imageView.setAccessibilityLabel(attachment.name)
        imageView.isLink = link != nil
        imageView.setAccessibilityHelp(link == nil ? "Open preview" : "Open link")
        imageView.setAccessibilityIdentifier("markdown.media.image.\(attachment.id)")
        playerView.isHidden = true
        audioView.isHidden = attachment.kind != .audio
        statusLabel.stringValue = "Loading…"
        statusLabel.isHidden = attachment.kind == .image || attachment.kind == .video
        isLoading = true
        updateAppearance()
        updateImageAction()
        updatePlayerControls()
        updateVideoPreview()
        updateSkeleton()
        let currentRevision = revision
        let imageLoader = attachment.kind == .image ? MarkdownPreviewAssetLoader() : nil
        self.imageLoader = imageLoader
        loadTask = Task { [weak self] in
            do {
                let providedURL = try await urlProvider(attachment)
                try Task.checkCancellation()
                let url = try await imageLoader?.imageURL(providedURL) ?? providedURL
                let imageData = attachment.kind == .image ? try await Self.readImageData(from: url) : nil
                try Task.checkCancellation()
                guard let self, revision == currentRevision, self.attachment == attachment else { return }
                if attachment.kind == .image {
                    guard let imageData, let image = NSImage(data: imageData), image.size.width > 0, image.size.height > 0 else {
                        throw MarkdownMediaError.invalidImage
                    }
                    imageView.image = image
                    imageSize = image.size
                    imageURL = url
                    isImageAvailable = true
                } else if attachment.kind == .audio || attachment.kind == .video {
                    let player = AVPlayer(url: url)
                    self.player = player
                    if attachment.kind == .audio {
                        audioView.configure(player: player, url: url, name: attachment.name, onOpen: onOpen)
                    } else {
                        playerView.player = player
                        playerView.isHidden = false
                    }
                    playerView.setAccessibilityLabel(attachment.name)
                    playerObservation.configure(player: player, onPlaybackChanged: { [weak self, weak player] playing in
                        guard let self, let player, self.player === player else { return }
                        isPlaying = playing
                        updateVideoPreview()
                    }, onVideoSizeChanged: { [weak self, weak player] size in
                        guard let self, let player, self.player === player, self.attachment?.kind == .video else { return }
                        videoSize = size
                        self.onHeightChanged?()
                    }, onFailure: { [weak self, weak player] in
                        guard let self, let player, self.player === player else { return }
                        statusLabel.stringValue = "Media unavailable"
                        statusLabel.isHidden = false
                        isPlaying = false
                        updateVideoPreview()
                    })
                }
                isLoading = false
                imageView.isPreviewEnabled = attachment.kind == .image && isImageAvailable
                imageView.toolTip = link?.absoluteString
                statusLabel.isHidden = true
                updateSkeleton()
                updateAppearance()
                updateImageAction()
                updatePlayerControls()
                updateVideoPreview()
                needsLayout = true
                self.onHeightChanged?()
            } catch {
                guard let self, revision == currentRevision, !Task.isCancelled else { return }
                isLoading = false
                statusLabel.stringValue = "Media unavailable"
                statusLabel.isHidden = attachment.kind == .image
                if attachment.kind == .image {
                    imageView.image = fallbackImage()
                    imageSize = NSSize(width: 256, height: 256)
                    imageView.isPreviewEnabled = link != nil
                    imageView.toolTip = link?.absoluteString ?? "Media unavailable"
                    imageView.setAccessibilityValue("Media unavailable")
                }
                updateSkeleton()
                updateAppearance()
                updateImageAction()
                updatePlayerControls()
                updateVideoPreview()
                needsLayout = true
                self.onHeightChanged?()
            }
        }
        needsLayout = true
    }

    private func showGeneration(
        _ generation: ImageGeneration,
        attachment: MediaAttachment,
        urlProvider: @escaping MediaURLProvider
    ) {
        imageView.isHidden = true
        playerView.isHidden = true
        audioView.isHidden = true
        nameLabel.isHidden = true
        statusLabel.isHidden = true
        openButton.isHidden = true
        skeleton.isHidden = true
        isLoading = generation.phase == .waiting
        revealView.isHidden = false
        revealView.configure(generation)
        revealView.onOpen = { [weak self] in self?.onOpen?() }
        revealView.onRetry = { [weak self] in self?.onRetryGeneration?(generation.callID) }
        updateAppearance()
        needsLayout = true
        onHeightChanged?()
        guard generation.phase == .ready || generation.phase == .settled, !attachment.source.isEmpty else { return }
        let currentRevision = revision
        loadTask = Task { [weak self] in
            do {
                let providedURL = try await urlProvider(attachment)
                let imageData = try await Self.readImageData(from: providedURL)
                guard let self, revision == currentRevision, self.attachment == attachment else { return }
                guard let nsImage = NSImage(data: imageData),
                      let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
                else { throw MarkdownMediaError.invalidImage }
                imageView.image = nsImage
                imageSize = nsImage.size
                imageURL = providedURL
                isImageAvailable = true
                isLoading = false
                revealView.present(image: cgImage)
                onHeightChanged?()
            } catch {
                guard let self, revision == currentRevision, !Task.isCancelled else { return }
                var failed = generation
                failed.phase = .failed("This picture could not be shown.")
                revealView.configure(failed)
            }
        }
    }

    public func measuredSize(width: CGFloat) -> NSSize {
        guard let attachment else { return .zero }
        let available = max(1, width)
        if let generation = attachment.generation {
            // Once the picture is here the box takes its proportions, not the ones the drawing asked for.
            let box = ImageGenerationTiming.boxSize(
                aspectWidth: imageSize.map { Double($0.width) } ?? generation.aspectWidth,
                aspectHeight: imageSize.map { Double($0.height) } ?? generation.aspectHeight,
                maxWidth: Double(available)
            )
            let status = ImageGenerationTiming.statusHeight(generation.phase)
            return NSSize(width: box.width, height: box.height + status)
        }
        if attachment.kind == .image, isImageAvailable, let imageSize,
           let size = attachment.size?.fitted(aspectRatio: imageSize.width / imageSize.height, in: available) { return size }
        if attachment.kind == .image, attachment.size == nil, let imageSize {
            let scale = min(1, available / max(1, imageSize.width))
            return NSSize(width: imageSize.width * scale, height: imageSize.height * scale)
        }
        if attachment.kind == .video, let videoSize {
            return NSSize(width: available, height: available * videoSize.height / videoSize.width)
        }
        return Self.size(for: attachment, width: width)
    }

    public func measuredHeight(width: CGFloat) -> CGFloat { measuredSize(width: width).height }

    public static func size(for attachment: MediaAttachment, width: CGFloat) -> NSSize {
        let available = attachment.kind == .audio ? min(420, max(1, width)) : max(1, width)
        if let generation = attachment.generation {
            let box = ImageGenerationTiming.boxSize(
                aspectWidth: generation.aspectWidth, aspectHeight: generation.aspectHeight, maxWidth: Double(available)
            )
            let status = ImageGenerationTiming.statusHeight(generation.phase)
            return NSSize(width: box.width, height: box.height + status)
        }
        if attachment.kind == .image, let size = attachment.size?.fitted(aspectRatio: nil, in: available) { return size }
        let height: CGFloat
        switch attachment.kind {
        case .image: height = min(280, max(120, available * 0.6))
        case .video: height = available * 9 / 16
        case .audio: height = 56
        case .file: height = 40
        }
        return NSSize(width: available, height: height)
    }

    public static func height(for attachment: MediaAttachment, width: CGFloat) -> CGFloat { size(for: attachment, width: width).height }

    public func invalidate() {
        revision &+= 1
        urlProvider = nil
        imageExporter.cancel()
        loadTask?.cancel()
        loadTask = nil
        if let imageLoader { Task { await imageLoader.invalidate() } }
        imageLoader = nil
        imageURL = nil
        controlsHideTask?.cancel()
        controlsHideTask = nil
        playerObservation.invalidate()
        audioView.invalidate()
        audioView.isHidden = true
        player?.pause()
        player = nil
        playerView.player = nil
        playerView.isHidden = true
        playerView.controlsStyle = .none
        videoSize = nil
        isPlaying = false
        videoMask.layer?.removeAllAnimations()
        videoMask.alphaValue = 0
        videoMask.isHidden = true
        imageView.isPreviewEnabled = false
        revealView.clear()
        revealView.isHidden = true
        imageView.image = nil
        imageSize = nil
        isImageAvailable = false
        imageView.toolTip = nil
        imageView.setAccessibilityValue(nil)
        skeleton.removeAllAnimations()
        skeleton.isHidden = true
        attachment = nil
        openButton.isHidden = true
        imageActionButton.isHidden = true
        isPerformingImageAction = false
        isLoading = false
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        windowUpdateObserver = nil
        if let window {
            windowUpdateObserver = MarkdownMediaWindowObservation(window: window) { [weak self] in
                self?.updatePlayerControls()
            }
        } else {
            imageExporter.cancel()
            hover.reset()
            controlsHideTask?.cancel()
            controlsHideTask = nil
            player?.pause()
        }
        updateSkeleton()
        updateImageAction()
        updatePlayerControls()
        updateVideoPreview()
    }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateAppearance()
    }

    public override func layout() {
        super.layout()
        let isImage = attachment?.kind == .image
        let footerHeight: CGFloat = attachment?.kind == .file ? 32 : 0
        let contentHeight = max(0, bounds.height - footerHeight)
        let imageBounds = NSRect(x: 0, y: 0, width: bounds.width, height: contentHeight)
        if cropsImageToFill, let imageSize, imageSize.width > 0, imageSize.height > 0 {
            let scale = max(imageBounds.width / imageSize.width, imageBounds.height / imageSize.height)
            let size = NSSize(width: imageSize.width * scale, height: imageSize.height * scale)
            imageView.imageScaling = .scaleAxesIndependently
            imageView.frame = NSRect(x: (imageBounds.width - size.width) / 2, y: (imageBounds.height - size.height) / 2, width: size.width, height: size.height)
        } else {
            imageView.imageScaling = attachment?.size == nil ? .scaleProportionallyDown : .scaleProportionallyUpOrDown
            imageView.frame = imageBounds
        }
        revealView.frame = imageBounds
        revealView.isHidden = attachment?.generation == nil
        if attachment?.generation != nil {
            imageView.isHidden = true
            skeleton.isHidden = true
        }
        playerView.frame = imageBounds
        audioView.frame = imageBounds
        videoMask.frame = playerView.frame
        let openWidth = openButton.fittingWidth
        openButton.frame = NSRect(x: max(8, bounds.width - openWidth - 12), y: contentHeight + 4, width: openWidth, height: 24)
        let shownImage = shownImageFrame()
        let actionWidth = min(imageActionWidth, max(0, shownImage.width - Self.imageActionInset * 2))
        imageActionButton.frame = isImage
            ? NSRect(x: shownImage.maxX - Self.imageActionInset - actionWidth, y: shownImage.minY + Self.imageActionInset,
                     width: actionWidth, height: min(Self.imageActionHeight, shownImage.height))
            : .zero
        let labelHeight = min(footerHeight > 0 ? footerHeight - 4 : bounds.height, ThemeTypography.scaled(18))
        nameLabel.frame = NSRect(x: 12, y: contentHeight + (footerHeight - labelHeight) / 2, width: max(1, openButton.frame.minX - 24), height: labelHeight)
        statusLabel.frame = NSRect(x: 12, y: max(0, (contentHeight - labelHeight) / 2), width: max(1, bounds.width - 24), height: labelHeight)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        skeleton.frame = NSRect(x: -bounds.width, y: 0, width: bounds.width * 3, height: bounds.height)
        CATransaction.commit()
        updateSkeleton()
        if isBadge != isShownAsBadge { updateAppearance() }
    }

    /// Whether it is a picture no taller than a badge or an icon, which a frame would crowd.
    private var isBadge: Bool { attachment?.kind == .image && isImageAvailable && !cropsImageToFill && bounds.height <= 48 }

    /// Where the image is actually drawn: the whole view when it is cropped
    /// to fill, else the fitted image centered in the image view, which can
    /// be narrower than the view.
    private func shownImageFrame() -> NSRect {
        let frame = imageView.frame
        guard !cropsImageToFill, let imageSize, imageSize.width > 0, imageSize.height > 0,
              frame.width > 0, frame.height > 0 else { return frame }
        let fitting = min(frame.width / imageSize.width, frame.height / imageSize.height)
        let scale = attachment?.size == nil ? min(1, fitting) : fitting
        let size = NSSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return NSRect(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2, width: size.width, height: size.height)
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            let isAudio = attachment?.kind == .audio
            // A drawing's box draws its own rounded shape, so no frame or fill shows around it.
            isShownAsBadge = isBadge
            let isBare = isAudio || isShownAsBadge || attachment?.generation != nil
            layer?.cornerRadius = isAudio || isShownAsBadge ? 0 : attachment?.kind == .video && isLoading ? max(12, cornerRadius) : cornerRadius
            layer?.borderWidth = isBare ? 0 : 1
            layer?.borderColor = MarkdownStyle.border.usingColorSpace(.sRGB)?.cgColor
            layer?.backgroundColor = isBare ? NSColor.clear.cgColor : MarkdownStyle.controlBackground.usingColorSpace(.sRGB)?.cgColor
            skeleton.colors = [NSColor.clear.cgColor, MarkdownStyle.controlBackground.usingColorSpace(.sRGB)?.cgColor ?? NSColor.hueGray.cgColor, NSColor.clear.cgColor]
            if attachment?.kind == .image, !isLoading, !isImageAvailable, imageSize != nil { imageView.image = fallbackImage() }
        }
    }

    private func updateImageAction() {
        updateImageActionButton()
        // An image opens its preview when clicked, and its menu says so; no button for it.
        openButton.isHidden = attachment?.kind != .file
    }

    private func updateSkeleton() {
        skeleton.isHidden = (attachment?.kind != .image && attachment?.kind != .video) || !isLoading
        guard !skeleton.isHidden, bounds.width > 0, window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            skeleton.removeAllAnimations()
            return
        }
        guard skeleton.animation(forKey: "loading") == nil else { return }
        skeleton.startPoint = CGPoint(x: 0, y: 0.5)
        skeleton.endPoint = CGPoint(x: 1, y: 0.5)
        let animation = CABasicAnimation(keyPath: "transform.translation.x")
        animation.fromValue = -bounds.width
        animation.toValue = bounds.width
        animation.duration = 1.6
        animation.repeatCount = .infinity
        skeleton.add(animation, forKey: "loading")
    }

    private func fallbackImage() -> NSImage {
        let content = Theme.current.palette(isDark: effectiveAppearance.isDarkTheme).content
        return NSImage(size: NSSize(width: 256, height: 256), flipped: true) { rect in
            NSColor(content.mediaPlaceholder).setFill()
            rect.fill()
            NSColor(content.mediaPlaceholderStroke).setStroke()
            let outline = NSBezierPath(roundedRect: NSRect(x: 92, y: 91, width: 73, height: 73), xRadius: 8.11, yRadius: 8.11)
            outline.lineWidth = 8.11
            outline.lineCapStyle = .round
            outline.lineJoinStyle = .round
            outline.stroke()
            let landscape = NSBezierPath()
            landscape.move(to: NSPoint(x: 165, y: 139.668))
            landscape.line(to: NSPoint(x: 152.484, y: 127.153))
            landscape.curve(to: NSPoint(x: 141.015, y: 127.153), controlPoint1: NSPoint(x: 149.4, y: 123.986), controlPoint2: NSPoint(x: 144.2, y: 123.986))
            landscape.line(to: NSPoint(x: 104.168, y: 164))
            landscape.lineWidth = 8.11
            landscape.lineCapStyle = .round
            landscape.lineJoinStyle = .round
            landscape.stroke()
            let sun = NSBezierPath(ovalIn: NSRect(x: 108.223, y: 107.224, width: 16.222, height: 16.222))
            sun.lineWidth = 8.11
            sun.stroke()
            return true
        }
    }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        hover.updateTrackingArea()
    }

    public override func mouseEntered(with _: NSEvent) { hover.mouseEntered() }
    public override func mouseExited(with _: NSEvent) { hover.mouseExited() }

    private func updateVideoPreview() {
        let eligible = attachment?.kind == .video && attachment?.isInline == false &&
            !isLoading && !isPlaying && player != nil && player?.currentItem?.status != .failed
        videoMask.isHidden = !eligible
        MarkdownVisibility.setVisible(eligible && isHovered, for: videoMask, duration: 0.2, timing: .default)
    }

    private func updatePlayerControls() {
        guard attachment?.kind == .video else {
            controlsHideTask?.cancel()
            controlsHideTask = nil
            let style: AVPlayerViewControlsStyle = attachment?.kind == .audio ? .inline : .none
            if playerView.controlsStyle != style { playerView.controlsStyle = style }
            return
        }
        let focusedView = window?.firstResponder as? NSView
        let focused = focusedView === playerView || focusedView?.isDescendant(of: playerView) == true
        let dragging = playerView.controlsStyle == .inline && NSEvent.pressedMouseButtons & 1 != 0
        let visible = isHovered || focused || dragging
        let style: AVPlayerViewControlsStyle = visible ? .inline : .none
        if playerView.controlsStyle != style { playerView.controlsStyle = style }
        guard dragging, !isHovered else {
            controlsHideTask?.cancel()
            controlsHideTask = nil
            return
        }
        guard controlsHideTask == nil else { return }
        let currentRevision = revision
        controlsHideTask = Task { [weak self] in
            do {
                while NSEvent.pressedMouseButtons & 1 != 0 { try await Task.sleep(for: .milliseconds(50)) }
                guard let self, revision == currentRevision, !Task.isCancelled else { return }
                controlsHideTask = nil
                updatePlayerControls()
            } catch {}
        }
    }

    /// Opens its picture in the viewer; false when it shows something else, which its owner opens.
    public func openPicture() -> Bool {
        guard let picture, let presenter = MarkdownPopups.presenter else { return false }
        presenter.openPicture(picture)
        return true
    }

    private var link: URL? { onOpenLink == nil ? nil : attachment?.link.flatMap(URL.init(string:)) }

    private func openLink() -> Bool {
        guard let link, let onOpenLink else { return false }
        onOpenLink(link)
        return true
    }

    private func openImagePreview() -> Bool {
        guard attachment?.kind == .image, !isLoading, isImageAvailable, imageView.image != nil, let onOpen else { return false }
        onOpen()
        return true
    }

    public override func rightMouseDown(with event: NSEvent) {
        if !openImageMenu(with: event) { super.rightMouseDown(with: event) }
    }

    public override func mouseDown(with event: NSEvent) {
        if !event.isContextClick || !openImageMenu(with: event) { super.mouseDown(with: event) }
    }

    /// Opens the image's menu at the pointer; false when there is no image to act on.
    private func openImageMenu(with event: NSEvent) -> Bool {
        let items = imageMenuItems()
        guard !items.isEmpty, let presenter = MarkdownPopups.presenter else { return false }
        presenter.openMenu(items, at: event, in: self)
        return true
    }

    func imageMenuItems() -> [MarkdownMenuItem] {
        guard attachment?.kind == .image, isImageAvailable, imageURL != nil else { return [] }
        var items = link == nil ? [] : [
            imageMenuItem("link", title: "Open link", icon: .link01) { _ = $0.openLink() },
        ]
        items += [
            imageMenuItem("open", title: "Open preview", icon: .squareArrowUpRight) { _ = $0.openImagePreview() },
            imageMenuItem("copy", title: "Copy image", icon: .copy01) { $0.copyAvailableImage() },
            imageMenuItem("save", title: "Save Image…", icon: .download04) { $0.saveAvailableImage() },
        ]
        if onAnnotate != nil {
            items.append(.divider("annotate.divider"))
            items.append(imageMenuItem("annotate", title: "Annotate…", icon: .pencilEdit02) { $0.annotateImage() })
        }
        if let item = imageActionMenuItem() {
            items.append(.divider("action.divider"))
            items.append(item)
        }
        return items
    }

    /// A row that does nothing once the view shows something else than when the menu opened.
    func imageMenuItem(
        _ id: String, title: String, icon: Hugeicon?, isEnabled: Bool = true,
        perform: @escaping @MainActor @Sendable (MarkdownMediaView) -> Void
    ) -> MarkdownMenuItem {
        let expectedRevision = revision
        return MarkdownMenuItem(id: id, title: title, icon: icon, isEnabled: isEnabled) { [weak self] in
            guard let self, revision == expectedRevision else { return }
            perform(self)
        }
    }

    private func annotateImage() {
        guard let attachment, isImageAvailable, let imageURL else { return }
        onAnnotate?(attachment, imageURL)
    }

    func copyAvailableImage() {
        guard isImageAvailable, let image = imageView.image else { return }
        NSPasteboard.general.clearContents()
        guard NSPasteboard.general.writeObjects([image]) else { return }
        NotificationCenter.default.post(name: .markdownDidCopyImage, object: window)
    }

    func saveAvailableImage() {
        guard let attachment, attachment.kind == .image, isImageAvailable, let imageURL else { return }
        let contentType = attachment.mimeType.flatMap { UTType(mimeType: $0) }
            ?? UTType(filenameExtension: imageURL.pathExtension)
        let filename = attachment.name.isEmpty ? imageURL.lastPathComponent : attachment.name
        let expectedRevision = revision
        imageExporter.save(filename: filename, contentType: contentType, window: window,
                           provideData: { [weak self] in
            guard let self else { throw CancellationError() }
            return try await imageExportData()
        }, onError: { [weak self] error in
            guard let self, revision == expectedRevision else { return }
            MarkdownPopups.presenter?.showFailure("Could not save the image", error: error, beside: self)
        })
    }

    func imageExportData() async throws -> Data {
        guard attachment?.kind == .image, isImageAvailable, let imageURL else { throw CancellationError() }
        let expectedRevision = revision
        let data = try await Self.readImageData(from: imageURL)
        try Task.checkCancellation()
        guard revision == expectedRevision, self.imageURL == imageURL else { throw CancellationError() }
        return data
    }

    private nonisolated static func readImageData(from url: URL) async throws -> Data {
        let read = Task.detached(priority: .utility) {
            try Task.checkCancellation()
            let data = try Data(contentsOf: url)
            try Task.checkCancellation()
            return data
        }
        return try await withTaskCancellationHandler {
            try await read.value
        } onCancel: { read.cancel() }
    }

    @objc private func open() {
        guard let attachment else { return }
        if attachment.kind == .image { _ = openImagePreview() } else { onOpen?() }
    }
}

private enum MarkdownMediaError: Error { case invalidImage }

@MainActor
final class MarkdownPreviewImageView: NSImageView {
    var onOpen: (() -> Bool)?
    var onFocusChanged: (() -> Void)?
    /// Offered each click that asks for a menu; true takes it.
    var onContextClick: ((NSEvent) -> Bool)?
    /// Whether a click leads elsewhere rather than to a larger view.
    var isLink = false
    var isPreviewEnabled = false {
        didSet {
            guard oldValue != isPreviewEnabled else { return }
            setAccessibilityRole(isPreviewEnabled ? isLink ? .link : .button : .image)
            setAccessibilityEnabled(isPreviewEnabled)
            if !isPreviewEnabled, window?.firstResponder === self {
                window?.makeFirstResponder(nil)
            }
            window?.invalidateCursorRects(for: self)
            needsDisplay = true
        }
    }

    override var acceptsFirstResponder: Bool { isPreviewEnabled }

    override func rightMouseDown(with event: NSEvent) {
        if onContextClick?(event) != true { super.rightMouseDown(with: event) }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        focusRingType = .none
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
        setAccessibilityEnabled(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func accessibilityPerformPress() -> Bool {
        guard isPreviewEnabled else { return false }
        return onOpen?() ?? false
    }

    override func isAccessibilitySelectorAllowed(_ selector: Selector) -> Bool {
        if selector == #selector(NSAccessibilityProtocol.accessibilityPerformPress) { return isPreviewEnabled }
        return super.isAccessibilitySelectorAllowed(selector)
    }

    override func mouseDown(with event: NSEvent) {
        if event.isContextClick, onContextClick?(event) == true { return }
        guard isPreviewEnabled else { return }
        window?.makeFirstResponder(self)
        _ = accessibilityPerformPress()
    }

    override func keyDown(with event: NSEvent) {
        let commandModifiers: NSEvent.ModifierFlags = [.command, .control, .option]
        if isPreviewEnabled, event.modifierFlags.intersection(commandModifiers).isEmpty,
           [" ", "\r", "\n"].contains(event.charactersIgnoringModifiers ?? "") {
            guard !event.isARepeat else { return }
            _ = accessibilityPerformPress()
            return
        }
        super.keyDown(with: event)
    }

    override func becomeFirstResponder() -> Bool {
        guard isPreviewEnabled else { return false }
        needsDisplay = true
        onFocusChanged?()
        return true
    }

    override func resignFirstResponder() -> Bool {
        needsDisplay = true
        onFocusChanged?()
        return true
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        guard isPreviewEnabled, let rect = MarkdownVisibility.cursorRect(for: self) else { return }
        let cursor: NSCursor
        if #available(macOS 15, *), !isLink { cursor = .zoomIn } else { cursor = .pointingHand }
        addCursorRect(rect, cursor: cursor)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard isPreviewEnabled, window?.isKeyWindow == true, window?.firstResponder === self else { return }
        NSGraphicsContext.saveGraphicsState()
        NSFocusRingPlacement.only.set()
        drawFocusRingMask()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func drawFocusRingMask() {
        NSBezierPath(roundedRect: bounds.insetBy(dx: 3, dy: 3), xRadius: 6, yRadius: 6).fill()
    }
}

public extension Notification.Name {
    /// An image was copied; the object is the window it is in.
    static let markdownDidCopyImage = Notification.Name("app.nora.markdown.didCopyImage")
}
