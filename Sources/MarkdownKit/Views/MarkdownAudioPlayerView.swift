import AppKit
import Hugeicons
import ThemeKit
import UniformTypeIdentifiers
@preconcurrency import AVFoundation

@MainActor
final class MarkdownAudioPlayerView: NSView {
    static let playbackRates: [Float] = [0.5, 1, 1.5, 2, 3]
    let playButton = MarkdownActionButton()
    let waveform = MarkdownAudioWaveformView()
    let timeLabel = NSTextField(labelWithString: "0:00 / 0:00")
    let speedButton = MarkdownActionButton()
    let saveButton = MarkdownActionButton()
    private let exporter = MarkdownFileExporter()
    private var observation: MarkdownAudioPlaybackObservation?
    private var metadataTask: Task<Void, Never>?
    private var waveformTask: Task<Void, Never>?
    private var hasWaveform = false
    private let waveformLoader: @MainActor @Sendable (URL) async throws -> [CGFloat]
    private var revision: UInt64 = 0
    private var seekRevision: UInt64 = 0
    private let seekPlayer: @MainActor @Sendable (AVPlayer, CMTime, @escaping @Sendable (Bool) -> Void) -> Void
    private var url: URL?
    private var name = ""
    private var onOpen: (() -> Void)?
    private(set) var player: AVPlayer?
    private(set) var playbackRate: Float = 1
    private(set) var isPlaying = false
    private var isSeeking = false
    private var wantsPlayback = false
    override var isFlipped: Bool { true }

    override convenience init(frame frameRect: NSRect) {
        self.init(frame: frameRect, waveformLoader: { try await MarkdownAudioWaveformStore.shared.peaks(for: $0) })
    }

    init(frame frameRect: NSRect, waveformLoader: @escaping @MainActor @Sendable (URL) async throws -> [CGFloat],
         seekPlayer: @escaping @MainActor @Sendable (AVPlayer, CMTime, @escaping @Sendable (Bool) -> Void) -> Void = { player, time, completion in
             player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero, completionHandler: completion)
         }) {
        self.waveformLoader = waveformLoader
        self.seekPlayer = seekPlayer
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 12
        layer?.borderWidth = 1
        for button in [playButton, speedButton, saveButton] {
            button.target = self
            addSubview(button)
        }
        playButton.variant = .primary
        playButton.action = #selector(togglePlay)
        playButton.setAccessibilityIdentifier("markdown.media.audio.play")
        saveButton.image = .hugeiconTemplate(.download04, size: 14)
        saveButton.imagePosition = .imageOnly
        saveButton.action = #selector(saveAudio)
        saveButton.toolTip = "Download audio"
        saveButton.setAccessibilityLabel("Download audio")
        speedButton.action = #selector(showSpeeds)
        speedButton.setAccessibilityLabel("Playback speed")
        speedButton.setAccessibilityIdentifier("markdown.media.audio.speed")
        speedButton.image = .hugeiconTemplate(.arrowDown01, size: 10)
        speedButton.imagePosition = .imageRight
        timeLabel.font = .appMonospacedDigit(ofSize: 11, weight: .regular)
        timeLabel.textColor = MarkdownStyle.secondaryText
        timeLabel.alignment = .right
        addSubview(waveform)
        waveform.isEnabled = false
        addSubview(timeLabel)
        waveform.onSeekStart = { [weak self] in self?.beginSeek() }
        waveform.onSeekPreview = { [weak self] time in self?.updateTime(time) }
        waveform.onSeekCommit = { [weak self] time in self?.commitSeek(time) }
        updateControls()
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(player: AVPlayer, url: URL, name: String, onOpen: @escaping () -> Void) {
        invalidate()
        self.player = player
        self.url = url
        self.name = name
        self.onOpen = onOpen
        setAccessibilityLabel(name)
        let expected = revision
        observation = MarkdownAudioPlaybackObservation(player: player, onUpdate: { [weak self, weak player] time, playing, failed in
            guard let self, self.player === player, revision == expected else { return }
            isPlaying = playing
            if !isSeeking { updateTime(time) }
            waveform.isEnabled = !failed && waveform.duration > 0
            if failed {
                if isSeeking || wantsPlayback { cancelPendingSeek() }
                isPlaying = false
                timeLabel.stringValue = "Media unavailable"
            } else if !playing, !isSeeking, waveform.duration > 0, time >= waveform.duration - 0.001 {
                wantsPlayback = false
            }
            updateControls()
        })
        metadataTask = Task { [weak self] in
            do {
                guard let asset = player.currentItem?.asset else { return }
                let duration = try await asset.load(.duration).seconds
                try Task.checkCancellation()
                guard let self, revision == expected, duration.isFinite, duration > 0 else { return }
                waveform.duration = duration
                waveform.isEnabled = true
                updateTime(player.currentTime().seconds)
            } catch {}
        }
        updateControls()
        if window != nil { ensureWaveform() }
    }

    func invalidate() {
        revision &+= 1
        cancelPendingSeek()
        player?.pause()
        observation = nil
        metadataTask?.cancel()
        metadataTask = nil
        waveformTask?.cancel()
        waveformTask = nil
        hasWaveform = false
        exporter.cancel()
        player = nil
        url = nil
        onOpen = nil
        playbackRate = 1
        isPlaying = false
        isSeeking = false
        wantsPlayback = false
        waveform.peaks = [CGFloat](repeating: 0.08, count: MarkdownAudioWaveformStore.barCount)
        waveform.duration = 0
        waveform.currentTime = 0
        waveform.isEnabled = false
        updateTime(0)
        updateControls()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            cancelPendingSeek()
            player?.pause()
            isPlaying = false
            updateControls()
            waveformTask?.cancel()
            waveformTask = nil
        } else {
            ensureWaveform()
        }
    }

    override func layout() {
        super.layout()
        let compact = bounds.width < 300
        playButton.frame = NSRect(x: 12, y: (bounds.height - 36) / 2, width: 36, height: 36)
        saveButton.frame = NSRect(x: max(0, bounds.width - 36), y: (bounds.height - 24) / 2, width: 24, height: 24)
        let speedWidth = ThemeTypography.scaled(52)
        speedButton.frame = NSRect(x: max(0, saveButton.frame.minX - speedWidth - 4), y: (bounds.height - 24) / 2, width: speedWidth, height: 24)
        let timeWidth = ThemeTypography.scaled(compact ? 40 : 82), timeHeight = ThemeTypography.scaled(16)
        timeLabel.frame = NSRect(x: max(0, speedButton.frame.minX - timeWidth - 8), y: (bounds.height - timeHeight) / 2, width: timeWidth, height: timeHeight)
        waveform.frame = NSRect(x: 60, y: (bounds.height - 32) / 2, width: max(0, timeLabel.frame.minX - 72), height: 32)
        updateTime(waveform.currentTime)
    }

    static func formatTime(_ value: Double) -> String {
        guard value.isFinite, value >= 0 else { return "0:00" }
        let seconds = min(Int.max / 2, Int(min(value, Double(Int.max / 2))))
        return "\(seconds / 60):" + String(format: "%02d", seconds % 60)
    }

    private func updateTime(_ seconds: Double) {
        waveform.currentTime = seconds.isFinite ? max(0, min(max(waveform.duration, seconds), seconds)) : 0
        let elapsed = Self.formatTime(waveform.currentTime)
        let total = Self.formatTime(waveform.duration)
        timeLabel.stringValue = bounds.width > 0 && bounds.width < 300 ? (waveform.currentTime > 0 ? elapsed : total) : elapsed + " / " + total
        timeLabel.setAccessibilityLabel(elapsed + " / " + total)
    }

    private func updateControls() {
        let showsPlayback = isSeeking ? wantsPlayback : isPlaying
        playButton.image = .hugeiconTemplate(showsPlayback ? .pause : .play, size: 16)
        playButton.imagePosition = .imageOnly
        playButton.toolTip = showsPlayback ? "Pause" : "Play"
        playButton.setAccessibilityLabel(playButton.toolTip)
        playButton.setAccessibilityValue(showsPlayback)
        playButton.isEnabled = player != nil && player?.currentItem?.status != .failed
        speedButton.title = "\(playbackRate.formatted())×"
        speedButton.isEnabled = player != nil
        saveButton.isEnabled = url != nil
    }

    @objc func togglePlay() {
        guard let player, player.currentItem?.status != .failed else { return }
        ensureWaveform()
        if isSeeking {
            wantsPlayback.toggle()
            if !wantsPlayback { player.pause() }
        } else {
            wantsPlayback = !(player.rate > 0 || player.timeControlStatus == .waitingToPlayAtSpecifiedRate)
            if !wantsPlayback { player.pause() }
            else if waveform.duration > 0, player.currentTime().seconds >= waveform.duration - 0.05 {
                completeSeek(player: player, time: .zero)
            } else { player.playImmediately(atRate: playbackRate) }
        }
        updateControls()
    }

    private func beginSeek() {
        guard !isSeeking else { return }
        isSeeking = true
        wantsPlayback = player.map { $0.rate > 0 || $0.timeControlStatus == .waitingToPlayAtSpecifiedRate } ?? false
        player?.pause()
        updateControls()
        ensureWaveform()
    }
    private func commitSeek(_ time: Double) {
        guard let player else { isSeeking = false; return }
        completeSeek(player: player, time: CMTime(seconds: time, preferredTimescale: 600))
    }

    private func completeSeek(player: AVPlayer, time: CMTime) {
        isSeeking = true
        updateControls()
        seekRevision &+= 1
        let expected = revision
        let expectedSeek = seekRevision
        seekPlayer(player, time) { [weak self, weak player] finished in
            Task { @MainActor in
                guard let self, self.player === player, self.revision == expected,
                      self.seekRevision == expectedSeek else { return }
                self.isSeeking = false
                if finished, self.wantsPlayback { player?.playImmediately(atRate: self.playbackRate) }
                self.updateControls()
            }
        }
    }

    private func cancelPendingSeek() {
        seekRevision &+= 1
        isSeeking = false
        wantsPlayback = false
        player?.currentItem?.cancelPendingSeeks()
    }

    private func ensureWaveform() {
        guard !hasWaveform, waveformTask == nil, let url else { return }
        let expected = revision
        let loader = waveformLoader
        waveformTask = Task { [weak self] in
            defer {
                if !Task.isCancelled, self?.revision == expected { self?.waveformTask = nil }
            }
            do {
                let peaks = try await loader(url)
                try Task.checkCancellation()
                guard let self, revision == expected else { return }
                waveform.peaks = peaks
                hasWaveform = true
            } catch {}
        }
    }

    func selectPlaybackRate(_ rate: Float) {
        guard Self.playbackRates.contains(rate) else { return }
        playbackRate = rate
        if let player, player.rate > 0 { player.rate = rate }
        updateControls()
    }
    @objc private func showSpeeds() {
        MarkdownPopups.presenter?.toggleMenu(speedMenuItems(), under: speedButton)
    }
    func speedMenuItems() -> [MarkdownMenuItem] {
        Self.playbackRates.map { rate in
            MarkdownMenuItem(id: "speed.\(rate)", kind: .choice(isChosen: rate == playbackRate), title: "\(rate.formatted())×") { [weak self] in
                self?.selectPlaybackRate(rate)
            }
        }
    }
    func menuItems() -> [MarkdownMenuItem] {
        [
            MarkdownMenuItem(id: "open", title: "Open preview", icon: .squareArrowUpRight) { [weak self] in self?.openPreview() },
            MarkdownMenuItem(id: "speed", kind: .submenu(speedMenuItems()), title: "Playback speed", icon: .dashboardSpeed01),
        ]
    }
    override func rightMouseDown(with event: NSEvent) {
        MarkdownPopups.presenter?.openMenu(menuItems(), at: event, in: self)
    }
    override func mouseDown(with event: NSEvent) {
        guard event.isContextClick else { return super.mouseDown(with: event) }
        rightMouseDown(with: event)
    }
    @objc private func openPreview() { onOpen?() }
    @objc private func saveAudio() {
        guard let url else { return }
        exporter.save(filename: name, contentType: UTType(filenameExtension: url.pathExtension), window: window, provideData: {
            let read = Task.detached(priority: .utility) { try Task.checkCancellation(); return try Data(contentsOf: url) }
            return try await withTaskCancellationHandler { try await read.value } onCancel: { read.cancel() }
        }, onError: { [weak self] error in
            guard let self else { return }
            MarkdownPopups.presenter?.showFailure("Could not save the audio", error: error, beside: saveButton)
        })
    }
    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = MarkdownStyle.controlBackground.cgColor
            layer?.borderColor = MarkdownStyle.border.cgColor
        }
    }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); updateAppearance() }
}

private final class MarkdownAudioPlaybackObservation {
    private let player: AVPlayer
    private let timeObserver: Any
    private let endedObserver: any NSObjectProtocol
    private var observations: [NSKeyValueObservation] = []

    @MainActor
    init(player: AVPlayer, onUpdate: @escaping @MainActor @Sendable (Double, Bool, Bool) -> Void) {
        self.player = player
        let publish: @Sendable () -> Void = { [weak player] in
            Task { @MainActor in
                guard let player else { return }
                onUpdate(player.currentTime().seconds, player.rate > 0 || player.timeControlStatus == .waitingToPlayAtSpecifiedRate, player.currentItem?.status == .failed)
            }
        }
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.1, preferredTimescale: 600), queue: .main) { _ in publish() }
        endedObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: player.currentItem, queue: .main) { _ in publish() }
        observations = [player.observe(\.rate, options: [.initial, .new]) { _, _ in publish() }]
        if let item = player.currentItem { observations.append(item.observe(\.status, options: [.initial, .new]) { _, _ in publish() }) }
    }

    deinit {
        player.removeTimeObserver(timeObserver)
        NotificationCenter.default.removeObserver(endedObserver)
        observations.forEach { $0.invalidate() }
    }
}
