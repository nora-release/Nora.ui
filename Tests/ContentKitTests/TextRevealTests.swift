import Foundation
import Testing
import ContentKit

private func run(_ reveal: inout TextReveal, from start: Double, to end: Double) {
    var time = start
    while time < end {
        time += 1.0 / 60
        reveal.advance(at: time)
    }
}

@Test func correctionReplacesPendingText() {
    var stream = TextReveal()
    stream.receive("Initial", animate: false, at: 0)
    stream.receive("Initial appended text", animate: true, at: 1)
    #expect(stream.hasPending)
    stream.receive("Corrected", animate: true, at: 1.01)
    #expect(stream.shown == "Corrected")
    #expect(!stream.hasPending)
}

@Test func unicodeAppendAndFinishPreserveExactContent() {
    let text = "👩🏽‍💻 café\nمرحبا 世界"
    var stream = TextReveal(unit: .letter)
    stream.receive(text, animate: true, at: 1)
    stream.advance(at: 1.02)
    #expect(text.hasPrefix(stream.shown))
    stream.finish()
    #expect(stream.shown == text)
    #expect(!stream.hasPending)
}

@Test func unevenStreamKeepsASteadyPaceAndEndsSoon() {
    var stream = TextReveal(unit: .letter)
    var text = ""
    var time = 0.0
    var lags: [Double] = []
    // A burst of 120 characters every 0.6 s, for 3 s: 200 characters a second on average.
    for burst in 0 ..< 5 {
        text += String(repeating: "a", count: 120)
        stream.receive(text, animate: true, final: burst == 4, at: time)
        for _ in 0 ..< 36 {
            time += 1.0 / 60
            stream.advance(at: time)
            if burst > 0 { lags.append(Double(text.count - stream.shown.count) / 200) }
        }
    }
    let average = lags.reduce(0, +) / Double(lags.count)
    #expect(average > 0.2 && average < 0.6)
    #expect(!stream.hasPending)

    var ending = TextReveal(unit: .letter)
    ending.receive(String(repeating: "b", count: 300), animate: true, at: 0)
    ending.receive(String(repeating: "b", count: 300), animate: true, final: true, at: 0.01)
    run(&ending, from: 0.01, to: 0.33)
    #expect(!ending.hasPending)
}

@Test func wordsShowWhole() {
    var stream = TextReveal(unit: .word)
    stream.receive("Hello wor", animate: true, at: 0)
    run(&stream, from: 0, to: 1)
    #expect(stream.shown == "Hello ")
    stream.receive("Hello world", animate: true, final: true, at: 1)
    run(&stream, from: 1, to: 1.5)
    #expect(stream.shown == "Hello world")
}

@Test func chineseRevealsByCharacterWithItsPunctuation() {
    let units = StreamUnit.word
    let text = Array("你好，世界。")
    #expect(units.end(in: text, from: 0, final: false) == 1)
    #expect(units.end(in: text, from: 1, final: false) == 3)
    #expect(units.end(in: text, from: 3, final: false) == 4)
    #expect(units.end(in: text, from: 4, final: false) == 6)
}

@Test func aPhraseShowsOnlyOnceAllOfItHasArrived() {
    var stream = TextReveal(unit: .phrase)
    stream.receive("First part, second", animate: true, at: 0)
    run(&stream, from: 0, to: 2)
    #expect(stream.shown == "First part, ")
    stream.receive("First part, second part.", animate: true, at: 2)
    run(&stream, from: 2, to: 4)
    #expect(stream.shown == "First part, second part.")
}

@Test func codeRevealsByLetter() {
    var stream = TextReveal(unit: .word, lettersInCode: true)
    stream.receive("Run:\n```\nlet value = 3.14", animate: true, at: 0)
    run(&stream, from: 0, to: 3)
    #expect(stream.shown == "Run:\n```\nlet value = 3.14")
}
