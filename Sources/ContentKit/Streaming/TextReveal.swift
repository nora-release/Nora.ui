import Foundation

/// Display pacing for one block of streamed text. Chunks go to a buffer as they land;
/// each frame moves whole units from it to the screen at a steady rate that follows the
/// backlog, so the text stays about `lag` behind what has arrived. The host keeps the
/// authoritative content and says when it is complete.
public struct TextReveal {
    /// Characters a second the text moves at with no backlog to catch up on.
    public static var speed: Double { StreamTuning.current.speed }
    /// How far behind what has arrived the text stays.
    public static let lag = 0.4
    /// How soon what is left shows once the stream has ended.
    public static let closing = 0.3

    public var unit: StreamUnit
    /// Reveals by letter inside a fenced code block, whatever `unit` is: phrases and
    /// words break inside code, numbers and paths.
    public var lettersInCode: Bool

    public private(set) var source = ""
    public private(set) var shown = ""
    private var characters: [Character] = []
    private var shownCount = 0
    private var ended = false
    /// When what is left must have shown, once the stream has ended.
    private var deadline: Double?
    private var rate = TextReveal.speed
    private var budget = 0.0
    private var lastAdvance: Double?
    private var lineStart = 0
    private var inFence = false

    public init(unit: StreamUnit = .word, lettersInCode: Bool = false) {
        self.unit = unit
        self.lettersInCode = lettersInCode
    }

    public var hasPending: Bool { shownCount < characters.count }

    /// Takes the whole text so far. `animate` false shows it at once; `final` says it is
    /// complete, so what is left shows within `closing`. Text that no longer starts
    /// with what came before replaces it at once.
    public mutating func receive(_ text: String, animate: Bool, final: Bool = false, at time: Double) {
        if final, !ended { deadline = time + Self.closing }
        ended = final
        guard text != source else {
            if !animate { finish() }
            return
        }
        guard animate, text.hasPrefix(source) else {
            source = text
            characters = Array(text)
            finish()
            return
        }
        if !hasPending {
            if !final { deadline = nil }
            lastAdvance = time
            rate = Self.speed
            budget = 0
        }
        characters.append(contentsOf: text.dropFirst(source.count))
        source = text
    }

    public mutating func advance(at time: Double) {
        guard hasPending else { return }
        let elapsed = min(0.1, max(0, time - (lastAdvance ?? time)))
        lastAdvance = time
        let backlog = Double(characters.count - shownCount)
        let target = max(Self.lag * Self.speed, backlog / Self.lag)
        rate += (target - rate) * min(1, elapsed * 5)
        if ended, let deadline { rate = max(rate, backlog / max(elapsed, deadline - time)) }
        budget += rate * elapsed
        while shownCount < characters.count {
            let unit = lettersInCode && inFence ? .letter : unit
            guard let end = unit.end(in: characters, from: shownCount, final: ended) else {
                // A unit still arriving starts its own count once it is all there.
                budget = 0
                return
            }
            let length = Double(end - shownCount)
            // A unit longer than a frame's budget waits for it, then shows as one.
            guard length <= budget else { return }
            budget -= length
            show(through: end)
        }
        budget = 0
    }

    public mutating func finish() {
        shown = source
        shownCount = characters.count
        lineStart = 0
        inFence = false
        budget = 0
        updateFence(from: 0)
    }

    private mutating func show(through end: Int) {
        let start = shownCount
        shown.append(contentsOf: characters[start ..< end])
        shownCount = end
        updateFence(from: start)
    }

    private mutating func updateFence(from start: Int) {
        guard lettersInCode else { return }
        for index in start ..< shownCount where characters[index] == "\n" {
            let line = String(characters[lineStart ..< index]).trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("```") || line.hasPrefix("~~~") { inFence.toggle() }
            lineStart = index + 1
        }
    }
}
