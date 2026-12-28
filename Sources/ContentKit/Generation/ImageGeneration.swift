import Foundation

/// One of the nine loading patterns a generated picture breathes with.
public enum ImagePattern: Int, CaseIterable, Sendable, Codable {
    case ripple, fbmBreath, doubleHelix, staticGrain, spiralArms, domainWarp, sinePlasma, lightBand, snowflakes

    public var title: String {
        switch self {
        case .ripple: "Ripple"
        case .fbmBreath: "fBm breath"
        case .doubleHelix: "Double helix"
        case .staticGrain: "Static grain"
        case .spiralArms: "Spiral arms"
        case .domainWarp: "Domain warp"
        case .sinePlasma: "Sine plasma"
        case .lightBand: "Light band"
        case .snowflakes: "Snowflakes"
        }
    }

    /// The reveal this pattern is paired with.
    public var reveal: ImageReveal {
        switch self {
        case .ripple: .fisheye
        case .fbmBreath: .halftone
        case .doubleHelix: .unzip
        case .staticGrain: .denoise
        case .spiralArms: .spiralWipe
        case .domainWarp: .noiseDissolve
        case .sinePlasma: .interference
        case .lightBand: .topDown
        case .snowflakes: .cellBloom
        }
    }
}

/// One of the nine ways a finished picture comes in.
public enum ImageReveal: Int, CaseIterable, Sendable, Codable {
    case fisheye, halftone, unzip, denoise, spiralWipe, noiseDissolve, interference, topDown, cellBloom

    public var title: String {
        switch self {
        case .fisheye: "Fisheye lens"
        case .halftone: "Halftone grow"
        case .unzip: "Unzip"
        case .denoise: "Denoise"
        case .spiralWipe: "Spiral wipe"
        case .noiseDissolve: "Noise dissolve"
        case .interference: "Interference wipe"
        case .topDown: "Top-down stream"
        case .cellBloom: "Cell bloom"
        }
    }

    public var sendsShockwave: Bool {
        self == .halftone || self == .denoise || self == .cellBloom
    }

    /// Halftone and Denoise blur on their own.
    public var skipsSharedBlur: Bool {
        self == .halftone || self == .denoise
    }
}

/// A pattern and the reveal it is shown with. Any pattern still works with any reveal.
public struct ImageRevealPair: Equatable, Sendable, Codable {
    public var pattern: ImagePattern
    public var reveal: ImageReveal

    public init(pattern: ImagePattern, reveal: ImageReveal) {
        self.pattern = pattern
        self.reveal = reveal
    }

    public static func matched(_ pattern: ImagePattern) -> Self {
        .init(pattern: pattern, reveal: pattern.reveal)
    }
}

/// Where a generated picture is in its wait and arrival.
public struct ImageGeneration: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case waiting
        case ready
        case failed(String)
        /// Already shown; draw the picture with no wait and no reveal.
        case settled
    }

    public var callID: String
    public var index: Int
    public var aspectWidth: Double
    public var aspectHeight: Double
    public var phase: Phase
    public var pair: ImageRevealPair
    /// Milliseconds since the epoch when this drawing started.
    public var startedAt: Double
    /// Extra wait before this picture of a batch comes in, in milliseconds.
    public var arrivalDelayMs: Double

    public init(
        callID: String, index: Int, aspectWidth: Double, aspectHeight: Double,
        phase: Phase, pair: ImageRevealPair, startedAt: Double, arrivalDelayMs: Double
    ) {
        self.callID = callID
        self.index = index
        self.aspectWidth = aspectWidth
        self.aspectHeight = aspectHeight
        self.phase = phase
        self.pair = pair
        self.startedAt = startedAt
        self.arrivalDelayMs = arrivalDelayMs
    }

    public var aspectRatio: Double {
        let width = aspectWidth > 0 ? aspectWidth : 1
        let height = aspectHeight > 0 ? aspectHeight : 1
        return width / height
    }
}

/// Timing, copy and layout the wait and the arrival share.
public enum ImageGenerationTiming {
    public static let dotsFadeMs = 500.0
    public static let refineAfterMs = 1300.0
    public static let skipDotsWithinMs = 300.0
    public static let revealMs = 1400.0
    public static let reducedFadeMs = 200.0
    public static let sheenPeriodMs = 1700.0
    public static let sheenWindow = 96.0
    /// The most a picture in the conversation takes, and the box of one being drawn.
    public static let maxBoxWidth = 320.0
    public static let maxBoxHeight = 480.0
    public static let firstDraft = "Making the first draft…"
    public static let refining = "Refining the details…"
    public static let done = "Done"
    public static let retry = "Retry"

    /// Uneven delays so a batch arrives at different moments, not together.
    public static let batchDelaysMs: [Double] = [0, 560, 220, 820, 380, 1040, 120, 700, 300]

    public static func arrivalDelayMs(index: Int) -> Double {
        batchDelaysMs[index % batchDelaysMs.count]
    }

    public static func status(elapsedMs: Double, decoded: Bool, failed: String?) -> String {
        if let failed, !failed.isEmpty { return failed }
        if decoded { return done }
        return elapsedMs >= refineAfterMs ? refining : firstDraft
    }

    /// cubic-bezier(0.16, 1, 0.3, 1), fast in and a long settle.
    public static func easeReveal(_ t: Double) -> Double {
        let x = min(1, max(0, t))
        return unitBezier(x, 0.16, 1, 0.3, 1)
    }

    public static func aspect(from ratio: String?) -> (width: Double, height: Double) {
        let raw = (ratio ?? "1:1").trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = raw.split(separator: ":")
        guard parts.count == 2, let width = Double(parts[0]), let height = Double(parts[1]), width > 0, height > 0 else {
            return (1, 1)
        }
        return (width, height)
    }

    /// Waiting, arriving and failed drawings keep a line above the box. A settled picture does not.
    public static func statusHeight(_ phase: ImageGeneration.Phase) -> Double {
        phase == .settled ? 0 : 28
    }

    public static func boxSize(aspectWidth: Double, aspectHeight: Double, maxWidth: Double, maxHeight: Double = maxBoxHeight) -> (width: Double, height: Double) {
        let ratio = max(0.2, min(5, (aspectWidth > 0 ? aspectWidth : 1) / (aspectHeight > 0 ? aspectHeight : 1)))
        var width = max(1, min(maxWidth, maxBoxWidth))
        var height = width / ratio
        if height > maxHeight {
            height = maxHeight
            width = height * ratio
        }
        return (width, height)
    }

    private static func unitBezier(_ x: Double, _ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Double {
        var guess = x
        for _ in 0 ..< 8 {
            let current = bezier(guess, x1, x2) - x
            let slope = bezierDerivative(guess, x1, x2)
            if abs(current) < 1e-5 || abs(slope) < 1e-6 { break }
            guess -= current / slope
        }
        return bezier(min(1, max(0, guess)), y1, y2)
    }

    private static func bezier(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
    }

    private static func bezierDerivative(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * a + 6 * u * t * (b - a) + 3 * t * t * (1 - b)
    }
}

/// Numbers the settings panel tunes. Each pattern keeps its own copy.
public struct ImageRevealSettings: Equatable, Sendable, Codable {
    public var breathing: Double
    public var revealMs: Double
    public var pitch: Double
    public var dotSize: Double
    public var noiseScale: Double
    public var zoom: Double
    public var blur: Double
    public var dispersion: Double
    public var bend: Double
    public var edgeGlow: Double
    public var dotGlow: Double

    public init(
        breathing: Double = 100, revealMs: Double = 1400, pitch: Double = 20, dotSize: Double = 15,
        noiseScale: Double = 180, zoom: Double = 10, blur: Double = 50, dispersion: Double = 30,
        bend: Double = 6, edgeGlow: Double = 10, dotGlow: Double = 40
    ) {
        self.breathing = breathing
        self.revealMs = revealMs
        self.pitch = pitch
        self.dotSize = dotSize
        self.noiseScale = noiseScale
        self.zoom = zoom
        self.blur = blur
        self.dispersion = dispersion
        self.bend = bend
        self.edgeGlow = edgeGlow
        self.dotGlow = dotGlow
    }

    public static let base = ImageRevealSettings()

    public static func defaults(for pattern: ImagePattern) -> ImageRevealSettings {
        var settings = base
        switch pattern {
        case .fbmBreath:
            settings.revealMs = 1600; settings.zoom = 8; settings.blur = 30; settings.bend = 8
        case .domainWarp:
            settings.noiseScale = 220; settings.breathing = 120; settings.revealMs = 1600; settings.blur = 70
        case .snowflakes:
            settings.pitch = 15; settings.dotSize = 14; settings.revealMs = 1800; settings.dispersion = 35; settings.bend = 8
        case .ripple:
            settings.breathing = 90; settings.revealMs = 1600; settings.zoom = 6; settings.dispersion = 35
        case .lightBand:
            settings.breathing = 110; settings.revealMs = 1300; settings.zoom = 8; settings.bend = 8
        case .sinePlasma:
            settings.noiseScale = 200; settings.revealMs = 1600
        case .doubleHelix:
            settings.pitch = 18; settings.breathing = 110; settings.dispersion = 25
        case .staticGrain:
            settings.pitch = 16; settings.dotSize = 13; settings.revealMs = 1800
            settings.zoom = 12; settings.blur = 30; settings.dispersion = 25; settings.bend = 8
        case .spiralArms:
            settings.breathing = 120; settings.revealMs = 1500; settings.dispersion = 35
        }
        return settings
    }
}

public enum ImageRevealTheme: String, CaseIterable, Sendable, Codable {
    case auto, dark, light
}

/// Live values the debug panel edits. Each pattern keeps its own numbers.
public final class ImageRevealTuning: @unchecked Sendable {
    public static let shared = ImageRevealTuning()
    private let lock = NSLock()
    private var stored: [ImagePattern: ImageRevealSettings] = [:]
    public var theme: ImageRevealTheme = .auto
    /// The tuning panel opens only when asked for, with
    /// `defaults write <bundle id> NoraImageRevealPanel -bool YES` or the launch argument
    /// `-NoraImageRevealPanel YES`, and only in development builds.
    public var showsDebugPanel: Bool = {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "NoraImageRevealPanel")
        #else
        false
        #endif
    }()

    public func settings(for pattern: ImagePattern) -> ImageRevealSettings {
        lock.lock(); defer { lock.unlock() }
        return stored[pattern] ?? .defaults(for: pattern)
    }

    public func set(_ settings: ImageRevealSettings, for pattern: ImagePattern) {
        lock.lock(); stored[pattern] = settings; lock.unlock()
    }

    public func reset(_ pattern: ImagePattern) {
        lock.lock(); stored[pattern] = nil; lock.unlock()
    }

    public func isChanged(_ pattern: ImagePattern) -> Bool {
        settings(for: pattern) != .defaults(for: pattern)
    }
}

/// Remembers which drawings started in this run, and the pair each picture keeps.
public final class ImageRevealMemory: @unchecked Sendable {
    public static let shared = ImageRevealMemory()
    private let lock = NSLock()
    private var live: [String: Double] = [:]
    private var pairs: [String: ImageRevealPair] = [:]
    private var settled: Set<String> = []

    public func noteLive(callID: String, startedAt: Double) {
        lock.lock()
        if live[callID] == nil { live[callID] = startedAt }
        lock.unlock()
    }

    public func startedAt(callID: String) -> Double? {
        lock.lock(); defer { lock.unlock() }
        return live[callID]
    }

    public func isLive(callID: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return live[callID] != nil
    }

    public func pair(callID: String, index: Int) -> ImageRevealPair {
        let key = "\(callID)#\(index)"
        lock.lock(); defer { lock.unlock() }
        if let pair = pairs[key] { return pair }
        let pattern = ImagePattern.allCases.randomElement() ?? .fbmBreath
        let pair = ImageRevealPair.matched(pattern)
        pairs[key] = pair
        return pair
    }

    public func markSettled(callID: String, index: Int) {
        lock.lock(); settled.insert("\(callID)#\(index)"); lock.unlock()
    }

    public func isSettled(callID: String, index: Int) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return settled.contains("\(callID)#\(index)")
    }
}
