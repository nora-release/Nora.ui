import AppKit
@preconcurrency import AVFoundation

actor MarkdownAudioWaveformStore {
    static let shared = MarkdownAudioWaveformStore()
    static let barCount = 56
    private struct Key: Hashable, Sendable {
        let url: URL
        let size: Int
        let modified: Date?
    }
    private var cache: [Key: [CGFloat]] = [:]
    private var order: [Key] = []

    func peaks(for url: URL) async throws -> [CGFloat] {
        try Task.checkCancellation()
        guard url.isFileURL else { throw CocoaError(.fileReadUnsupportedScheme) }
        let values = try FileManager.default.attributesOfItem(atPath: url.path)
        let key = Key(url: url, size: (values[.size] as? NSNumber)?.intValue ?? 0, modified: values[.modificationDate] as? Date)
        if let peaks = cache[key] { return peaks }
        let decode = Task.detached(priority: .utility) { try Self.decode(url: url, size: key.size) }
        let peaks = try await withTaskCancellationHandler {
            try await decode.value
        } onCancel: { decode.cancel() }
        try Task.checkCancellation()
        cache[key] = peaks
        order.removeAll { $0 == key }
        order.append(key)
        while order.count > 32 { cache.removeValue(forKey: order.removeFirst()) }
        return peaks
    }

    nonisolated static func decode(url: URL, size: Int) throws -> [CGFloat] {
        guard url.isFileURL, size <= 20 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        guard file.length > 0, file.processingFormat.sampleRate > 0,
              Double(file.length) / file.processingFormat.sampleRate <= 600,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4096) else {
            throw CocoaError(.fileReadTooLarge)
        }
        var sums = [Double](repeating: 0, count: barCount)
        var counts = [Int](repeating: 0, count: barCount)
        let channels = Int(file.processingFormat.channelCount)
        var offset: Int64 = 0
        while file.framePosition < file.length {
            try Task.checkCancellation()
            try file.read(into: buffer)
            guard let samples = buffer.floatChannelData, buffer.frameLength > 0 else { break }
            for frame in 0 ..< Int(buffer.frameLength) {
                let bin = min(barCount - 1, Int((offset + Int64(frame)) * Int64(barCount) / file.length))
                var amplitude = 0.0
                for channel in 0 ..< channels { amplitude += Double(abs(samples[channel][frame])) }
                sums[bin] += amplitude / Double(max(1, channels))
                counts[bin] += 1
            }
            offset += Int64(buffer.frameLength)
        }
        let averages = zip(sums, counts).map { $0.0 / Double(max(1, $0.1)) }
        let maximum = max(0.0001, averages.max() ?? 0)
        return averages.map { CGFloat(max(0.08, min(1, $0 / maximum))) }
    }
}

@MainActor
final class MarkdownAudioWaveformView: NSControl {
    var peaks = [CGFloat](repeating: 0.08, count: MarkdownAudioWaveformStore.barCount) { didSet { needsDisplay = true } }
    var duration: Double = 0 { didSet { updateAccessibility() } }
    var currentTime: Double = 0 { didSet { needsDisplay = true; updateAccessibility() } }
    var onSeekStart: (() -> Void)?
    var onSeekPreview: ((Double) -> Void)?
    var onSeekCommit: ((Double) -> Void)?
    override var acceptsFirstResponder: Bool { isEnabled && MarkdownPointerFocus.acceptsFocus() }
    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        focusRingType = .none
        setAccessibilityElement(true)
        setAccessibilityRole(.slider)
        setAccessibilityLabel("Audio position")
        setAccessibilityIdentifier("markdown.media.audio.position")
        updateAccessibility()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func updateAccessibility() {
        setAccessibilityValue(currentTime)
        setAccessibilityMinValue(0)
        setAccessibilityMaxValue(duration)
        setAccessibilityValueDescription(MarkdownAudioPlayerView.formatTime(currentTime))
    }

    override func draw(_ dirtyRect: NSRect) {
        guard !peaks.isEmpty else { return }
        let count = max(1, min(peaks.count, Int(max(1, bounds.width / 4))))
        let step = bounds.width / CGFloat(count)
        let progress = duration > 0 ? max(0, min(1, currentTime / duration)) : 0
        for index in 0 ..< count {
            let start = index * peaks.count / count
            let end = max(start + 1, (index + 1) * peaks.count / count)
            let peak = peaks[start ..< min(end, peaks.count)].max() ?? 0.08
            let height = max(3, min(bounds.height, peak * bounds.height))
            let rect = NSRect(x: CGFloat(index) * step, y: (bounds.height - height) / 2, width: max(1, step - 2), height: height)
            (CGFloat(index) / CGFloat(count) < progress ? MarkdownStyle.text : MarkdownStyle.controlActive).setFill()
            NSBezierPath(roundedRect: rect, xRadius: 1.5, yRadius: 1.5).fill()
        }
        if window?.isKeyWindow == true, window?.firstResponder === self {
            NSGraphicsContext.saveGraphicsState()
            NSFocusRingPlacement.only.set()
            NSBezierPath(roundedRect: bounds, xRadius: 4, yRadius: 4).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled, duration > 0 else { return }
        window?.makeFirstResponder(self)
        onSeekStart?()
        seekPreview(event)
    }
    override func mouseDragged(with event: NSEvent) { guard isEnabled else { return }; seekPreview(event) }
    override func mouseUp(with event: NSEvent) {
        guard isEnabled, duration > 0 else { return }
        seekPreview(event)
        onSeekCommit?(currentTime)
    }
    private func seekPreview(_ event: NSEvent) {
        let x = convert(event.locationInWindow, from: nil).x
        currentTime = max(0, min(1, x / max(1, bounds.width))) * duration
        onSeekPreview?(currentTime)
    }
    func seek(to seconds: Double) {
        guard isEnabled, duration > 0, seconds.isFinite else { return }
        onSeekStart?()
        currentTime = max(0, min(duration, seconds))
        onSeekPreview?(currentTime)
        onSeekCommit?(currentTime)
    }
    override func accessibilityPerformIncrement() -> Bool { guard isEnabled else { return false }; seek(to: currentTime + 5); return true }
    override func accessibilityPerformDecrement() -> Bool { guard isEnabled else { return false }; seek(to: currentTime - 5); return true }
    override func setAccessibilityValue(_ value: Any?) {
        if let value = value as? NSNumber, value.doubleValue != currentTime { seek(to: value.doubleValue) }
        else { super.setAccessibilityValue(value) }
    }
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: seek(to: currentTime - 5)
        case 124: seek(to: currentTime + 5)
        case 115: seek(to: 0)
        case 119: seek(to: duration)
        default: super.keyDown(with: event)
        }
    }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resetCursorRects() {
        super.resetCursorRects()
        if isEnabled, let rect = MarkdownVisibility.cursorRect(for: self) { addCursorRect(rect, cursor: .pointingHand) }
    }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsDisplay = true }
}
