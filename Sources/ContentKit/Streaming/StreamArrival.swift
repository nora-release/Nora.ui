import Foundation

/// Which letters of one streamed text are still arriving, for whichever effect it arrives with.
/// The host tells it each new text and each frame's time, and draws the letters in ``range`` by
/// their distance behind the front or their age. A letter that has settled never moves again.
public struct StreamArrival {
    /// How long the text may pause before its front moves on past the end.
    private static let pause = 0.15

    /// What the text arrives with. Under reduced motion every effect is a short fade.
    public private(set) var effect = StreamEffect.Kind.none
    /// The values the letters in flight are drawn with, kept until they have settled.
    public private(set) var style = StreamStyle(.none)
    /// The units in flight, for the effects that go by age, and the letters that shed pixels.
    public private(set) var fade = TextFade(unit: .letter)
    /// How far the text has got, in UTF-16 units; past its end while the last letters settle.
    public private(set) var front = 0.0
    private var length = 0
    private var settled = 0
    private var lastGrowth = 0.0
    private var lastFrame = 0.0

    public init() {}

    public var reducedMotion: Bool { fade.reducedMotion }

    /// Takes the whole text so far. `animate` false, or `reset`, shows it as settled.
    public mutating func update(_ text: String, style: StreamStyle, animate: Bool, reducedMotion: Bool = false, at time: Double,
                                reset: Bool = false) {
        let effect = reducedMotion && style.effect != .none ? StreamEffect.Kind.blurIn : style.effect
        if effect != self.effect || reducedMotion != fade.reducedMotion { settle() }
        self.effect = effect
        if !isAnimating { self.style = style }
        fade.reducedMotion = reducedMotion
        fade.unit = effect.followsFront ? .letter : style.unit
        fade.duration = switch effect {
        case .none, .softEdge, .decode: 0
        case .blurIn: self.style.blurDuration
        case .pixelTrail: StreamEffect.PixelTrail.shedding
        case .rise: self.style.riseDuration
        }
        fade.update(text, animate: animate && effect != .none, at: time, reset: reset)
        let previous = length
        length = fade.length
        guard animate, !reset, effect.followsFront else {
            settled = length
            front = Double(length)
            return
        }
        guard length != previous else { return }
        if front >= Double(previous + reach) || settled >= previous {
            // What was there before has settled.
            settled = min(previous, length)
            front = Double(length)
        } else {
            settled = min(settled, length)
            front = length > previous ? max(front, Double(length)) : front - Double(previous - length)
        }
        lastGrowth = time
        lastFrame = time
    }

    /// Moves on to `time`: units settle by age, and the front passes the end once the text pauses.
    public mutating func advance(to time: Double) {
        defer { lastFrame = time }
        fade.prune(at: time)
        guard isFrontMoving, time - lastGrowth > Self.pause else { return }
        front += min(0.1, max(0, time - lastFrame)) * TextReveal.speed
        if front >= Double(length + reach) { settled = length }
    }

    /// Shows everything as settled.
    public mutating func settle() {
        fade.settle()
        settled = length
        front = Double(length)
    }

    public var isAnimating: Bool { isFrontMoving || !fade.active.isEmpty }

    /// The letters in flight, in UTF-16 units, or `nil` when all have settled.
    public var range: NSRange? {
        var range: NSRange?
        if isFrontMoving {
            let start = min(length, max(settled, Int(front) - reach))
            range = NSRange(location: start, length: length - start)
        }
        for item in fade.active { range = range.map { NSUnionRange($0, item.range) } ?? item.range }
        return range
    }

    /// How many letters behind the front the letter at `position` is, from 1; `nil` once it has settled.
    public func distance(of position: Int) -> Double? {
        guard isFrontMoving, position >= settled else { return nil }
        let distance = front - Double(position)
        return distance <= Double(reach) ? distance : nil
    }

    /// How long ago the letter at `position` appeared, while it is in flight by age.
    public func age(of position: Int, at time: Double) -> Double? {
        fade.active.first { NSLocationInRange(position, $0.range) }.map { time - $0.start }
    }

    private var isFrontMoving: Bool { effect.followsFront && settled < length && front < Double(length + reach) }

    /// How many letters behind the front the effect reaches.
    private var reach: Int {
        switch effect {
        case .softEdge: StreamEffect.SoftEdge.reach(style)
        case .decode: style.decodeTail
        case .pixelTrail: StreamEffect.PixelTrail.reach(style)
        case .none, .blurIn, .rise: 0
        }
    }
}
