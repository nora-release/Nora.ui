import AppKit
import Hugeicons
import ThemeKit
@preconcurrency import AVKit
import ThemeKit

final class MarkdownMediaWindowObservation {
    private let token: any NSObjectProtocol

    @MainActor
    init(window: NSWindow, onUpdate: @escaping @MainActor @Sendable () -> Void) {
        token = NotificationCenter.default.addObserver(forName: NSWindow.didUpdateNotification, object: window, queue: .main) { _ in
            Task { @MainActor in onUpdate() }
        }
    }

    deinit { NotificationCenter.default.removeObserver(token) }
}

@MainActor
final class MarkdownVideoPreviewMaskView: NSView {
    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setAccessibilityElement(false)
        alphaValue = 0
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.inkBlack.withAlphaComponent(0.44).setFill()
        bounds.fill()
        let button = NSRect(x: bounds.midX - 18, y: bounds.midY - 18, width: 36, height: 36)
        MarkdownStyle.controlBackground.setFill()
        NSBezierPath(roundedRect: button, xRadius: 6, yRadius: 6).fill()
        Hugeicon.play.draw(in: button.insetBy(dx: 8, dy: 8), color: .inkWhite)
    }
}

@MainActor
final class MarkdownMediaPlayerObservation {
    private weak var player: AVPlayer?
    private var observations: [NSKeyValueObservation] = []
    private var metadataTask: Task<Void, Never>?
    private var revision: UInt64 = 0
    private var videoSize: NSSize?
    private var onPlaybackChanged: ((Bool) -> Void)?
    private var onVideoSizeChanged: ((NSSize) -> Void)?
    private var onFailure: (() -> Void)?

    func configure(
        player: AVPlayer,
        onPlaybackChanged: @escaping (Bool) -> Void,
        onVideoSizeChanged: @escaping (NSSize) -> Void,
        onFailure: @escaping () -> Void
    ) {
        invalidate()
        self.player = player
        self.onPlaybackChanged = onPlaybackChanged
        self.onVideoSizeChanged = onVideoSizeChanged
        self.onFailure = onFailure
        let currentRevision = revision
        observations = [
            player.observe(\.rate, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor [weak self] in self?.publishPlayback(revision: currentRevision) }
            },
            player.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor [weak self] in self?.publishPlayback(revision: currentRevision) }
            },
        ]
        guard let item = player.currentItem else { return }
        observations += [
            item.observe(\.presentationSize, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor [weak self] in self?.publishPresentation(revision: currentRevision) }
            },
            item.observe(\.status, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor [weak self] in
                    guard let self, revision == currentRevision, self.player?.currentItem?.status == .failed else { return }
                    self.onFailure?()
                }
            },
        ]
        let asset = item.asset
        metadataTask = Task { [weak self] in
            do {
                guard let track = try await asset.loadTracks(withMediaType: .video).first else { return }
                let naturalSize = try await track.load(.naturalSize)
                let transform = try await track.load(.preferredTransform)
                try Task.checkCancellation()
                let size = CGRect(origin: .zero, size: naturalSize).applying(transform).standardized.size
                self?.publishSize(size, revision: currentRevision)
            } catch {}
        }
    }

    func invalidate() {
        revision &+= 1
        observations.forEach { $0.invalidate() }
        observations.removeAll()
        metadataTask?.cancel()
        metadataTask = nil
        player?.currentItem?.asset.cancelLoading()
        player = nil
        videoSize = nil
        onPlaybackChanged = nil
        onVideoSizeChanged = nil
        onFailure = nil
    }

    private func publishPlayback(revision currentRevision: UInt64) {
        guard revision == currentRevision, let player else { return }
        onPlaybackChanged?(player.rate > 0 || player.timeControlStatus == .waitingToPlayAtSpecifiedRate)
    }

    private func publishPresentation(revision currentRevision: UInt64) {
        guard revision == currentRevision, let size = player?.currentItem?.presentationSize else { return }
        publishSize(size, revision: currentRevision)
    }

    private func publishSize(_ size: NSSize, revision currentRevision: UInt64) {
        guard revision == currentRevision, size.width.isFinite, size.height.isFinite,
              size.width > 0, size.height > 0, videoSize != size else { return }
        videoSize = size
        onVideoSizeChanged?(size)
    }
}
