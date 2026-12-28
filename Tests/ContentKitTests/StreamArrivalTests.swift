import ContentKit
import Foundation
import Testing

@Suite("Letters arriving with an effect")
struct StreamArrivalTests {
    private static let kinds = StreamEffect.Kind.allCases

    /// Whatever arrives and whenever, only the text's end is in flight, what has settled stays so,
    /// and all of it settles soon after the last of it came.
    @Test("what has settled never moves again", arguments: kinds)
    func settlesOnce(kind: StreamEffect.Kind) throws {
        var random = Seeded(state: 7)
        for _ in 0 ..< 120 {
            var arrival = StreamArrival()
            var text = ""
            var time = 0.0
            var settled = 0
            arrival.update("", style: StreamStyle(kind, by: .word), animate: false, at: time, reset: true)
            func check() {
                // The line break a text ends with has nothing to draw.
                let length = text.utf16.count - (text.hasSuffix("\n") ? 1 : 0)
                let range = arrival.range ?? NSRange(location: length, length: 0)
                #expect(range.location >= settled && NSMaxRange(range) <= length)
                #expect(arrival.isAnimating == (arrival.range != nil))
                settled = max(settled, range.location)
                for position in 0 ..< settled {
                    #expect(arrival.distance(of: position) == nil && arrival.age(of: position, at: time) == nil)
                }
            }
            for _ in 0 ..< Int.random(in: 1 ... 12, using: &random) {
                text += ["word ", "你好，", "a", "one two three. ", "\n", "👩🏽‍💻 "].randomElement(using: &random)!
                arrival.update(text, style: StreamStyle(kind, by: .word), animate: true, at: time)
                check()
                // Now and then the stream stalls long enough for all of it to settle.
                for _ in 0 ..< Int.random(in: 0 ... 40, using: &random) {
                    time += 1.0 / 60
                    arrival.advance(to: time)
                    check()
                }
            }
            for _ in 0 ..< 90 {
                time += 1.0 / 60
                arrival.advance(to: time)
            }
            #expect(!arrival.isAnimating && arrival.range == nil)
        }
    }

    @Test("the newest letter is the nearest to the front")
    func distances() {
        var arrival = StreamArrival()
        arrival.update("", style: StreamStyle(.decode, by: .letter), animate: false, at: 0, reset: true)
        arrival.update("abcdefghij", style: StreamStyle(.decode, by: .letter), animate: true, at: 0)
        #expect(arrival.distance(of: 9) == 1)
        #expect(arrival.distance(of: 3) == 7)
        #expect(arrival.distance(of: 2) == nil)
    }

    @Test("an effect changed midway ends the one before it")
    func changesEffect() {
        var arrival = StreamArrival()
        arrival.update("", style: StreamStyle(.softEdge, by: .word), animate: false, at: 0, reset: true)
        arrival.update("one two ", style: StreamStyle(.softEdge, by: .word), animate: true, at: 0)
        arrival.update("one two three ", style: StreamStyle(.rise, by: .word), animate: true, at: 0.01)
        #expect(arrival.range == NSRange(location: 8, length: 6))
    }

    @Test("under reduced motion every effect is a short fade", arguments: kinds.filter { $0 != .none })
    func reducedMotion(kind: StreamEffect.Kind) {
        var arrival = StreamArrival()
        arrival.update("", style: StreamStyle(kind, by: .word), animate: false, reducedMotion: true, at: 0, reset: true)
        arrival.update("one ", style: StreamStyle(kind, by: .word), animate: true, reducedMotion: true, at: 0)
        #expect(arrival.effect == .blurIn && arrival.isAnimating && arrival.distance(of: 0) == nil)
        arrival.advance(to: 0.2)
        #expect(!arrival.isAnimating)
    }

    @Test("a soft edge goes from clear and tinted to the text's own colour")
    func softEdge() {
        let ink = StreamColor(red: 0.2, green: 0.25, blue: 0.3)
        func color(_ distance: Double) -> StreamColor { StreamEffect.SoftEdge.color(ink, distance: distance, dark: false, style: StreamStyle()) }
        let alphas = (0 ... 20).map { color(Double($0)).alpha }
        #expect(alphas.first == 0 && alphas.last == 1 && alphas == alphas.sorted())
        #expect(color(1).red > 0.6)
        let settled = color(Double(StreamEffect.SoftEdge.reach(StreamStyle())))
        #expect(abs(settled.red - ink.red) < 0.001 && abs(settled.green - ink.green) < 0.001 && abs(settled.blue - ink.blue) < 0.001)
    }

    @Test("pixels go from coarse to fine to the letter, and what they shed is soon gone")
    func pixels() {
        let scales = (1 ... 13).map { StreamEffect.PixelTrail.scale(distance: $0, style: StreamStyle()) }
        #expect(scales == Array(repeating: 1, count: 8) + Array(repeating: 0.5, count: 4) + [nil])
        for position in 0 ..< 200 {
            for age in stride(from: 0, to: StreamEffect.PixelTrail.shedding, by: 0.02) {
                let shed = StreamEffect.PixelTrail.particles(position: position, blocks: 9, age: age, style: StreamStyle())
                #expect(shed.count == 2)
                #expect(shed.allSatisfy { (0 ..< 9).contains($0.block) && (0 ... 5).contains($0.back) && (0 ... 3).contains($0.up) })
            }
        }
        #expect(StreamEffect.PixelTrail.particles(position: 1, blocks: 9, age: 0.24, style: StreamStyle()).isEmpty)
        #expect(StreamEffect.PixelTrail.particles(position: 1, blocks: 0, age: 0, style: StreamStyle()).isEmpty)
    }

    @Test("a unit rises into place")
    func rise() {
        let looks = stride(from: 0, through: 0.5, by: 0.05).map { StreamEffect.Rise.appearance(age: $0, style: StreamStyle()) }
        #expect(looks.map(\.opacity).first == 0 && looks.map(\.opacity).last == 1)
        #expect(looks.map(\.blur).first == 1.0 / 16 && looks.map(\.blur).last == 0)
        #expect(looks.map(\.drop).first == 2.0 / 16 && looks.map(\.drop).last == 0)
        #expect(looks.map(\.drop) == looks.map(\.drop).sorted(by: >))
    }
}
