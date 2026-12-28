import SwiftUI

// After LobeHub UI's AnimatedNumber (MIT, see LICENSE).

/// A number that counts up or down to its new value whenever that changes, such as a token total
/// while a reply streams. It first shows its value as it is.
///
/// It is plain text in the font and colour around it; `.monospacedDigit()` keeps its width steady.
public struct AnimatedNumber: View {
    private let value: Double
    private let duration: Duration
    private let formatter: (Double) -> String

    @State private var count: NumberCount
    @State private var isCounting = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - value: The number to show.
    ///   - duration: How long it takes to get to a new value.
    ///   - formatter: Writes the number on its way, which has a fraction while it moves; else it is
    ///     rounded, with its thousands apart.
    public init(_ value: Double, duration: Duration = .milliseconds(500), formatter: ((Double) -> String)? = nil) {
        self.value = value
        self.duration = duration
        self.formatter = formatter ?? NumberCount.text
        _count = State(initialValue: NumberCount(at: value))
    }

    public init(_ value: Int, duration: Duration = .milliseconds(500), formatter: ((Double) -> String)? = nil) {
        self.init(Double(value), duration: duration, formatter: formatter)
    }

    public var body: some View {
        TimelineView(.animation(paused: !isCounting)) { timeline in
            // Paused, the timeline's date is an old one.
            SwiftUI.Text(verbatim: formatter(isCounting ? count.value(at: timeline.date) : count.to))
        }
        .accessibilityRepresentation { SwiftUI.Text(verbatim: formatter(value)) }
        .onChange(of: value) { _, value in
            let now = Date.now
            let seconds = reduceMotion ? 0 : duration / .seconds(1)
            count = NumberCount(from: count.value(at: now), to: value, start: now, duration: seconds)
            isCounting = seconds > 0
        }
        .task(id: count) {
            guard isCounting else { return }
            try? await Task.sleep(for: .seconds(max(0, count.end.timeIntervalSinceNow)))
            if !Task.isCancelled { isCounting = false }
        }
    }
}

/// One way from a number to another.
struct NumberCount: Equatable {
    var from: Double
    var to: Double
    var start: Date
    /// In seconds.
    var duration: Double

    var end: Date { start.addingTimeInterval(duration) }

    init(from: Double, to: Double, start: Date, duration: Double) {
        (self.from, self.to, self.start, self.duration) = (from, to, start, duration)
    }

    /// Already there.
    init(at value: Double) {
        self.init(from: value, to: value, start: .distantPast, duration: 0)
    }

    /// Fast at first, then slower, and exactly the number at its end.
    func value(at date: Date) -> Double {
        let passed = date.timeIntervalSince(start)
        guard passed < duration else { return to }
        let left = 1 - max(0, passed) / duration
        return from + (to - from) * (1 - left * left * left)
    }

    static func text(_ value: Double) -> String {
        // Adding zero takes the sign off a rounded -0.
        (value.rounded() + 0).formatted(.number.precision(.fractionLength(0)))
    }
}
