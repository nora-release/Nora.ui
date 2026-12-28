import Testing
@testable import NoraUI

/// SplitMix64: the same texts from the same seed, on every machine.
private struct Seeded: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

struct InputTests {
    @Test func aNumberIsReadIgnoringGroupingAndNothingForText() {
        #expect(InputNumberMath.parse("1,299.5") == 1299.5)
        #expect(InputNumberMath.parse(" 42 ") == 42)
        #expect(InputNumberMath.parse("") == nil)
        #expect(InputNumberMath.parse("abc") == nil)
    }

    @Test func aNumberIsKeptInBoundsAndRoundedToItsPrecision() {
        #expect(InputNumberMath.fit(120, min: 0, max: 100, precision: nil) == 100)
        #expect(InputNumberMath.fit(-3, min: 0, max: 100, precision: nil) == 0)
        #expect(InputNumberMath.fit(1.23456, min: nil, max: nil, precision: 2) == 1.23)
    }

    @Test func whateverIsTypedANumbersFieldKeepsANumberItMayHold() throws {
        var random = Seeded(state: 1)
        let pieces = ["nan", "NaN", "inf", "-inf", "infinity", "1e300", "1e400", "-1e19", "1.7976931348623157e308", "1e-400", "0x1p60", "-", ".", ",", " ", "1", "9", "0", "5", "e", "7e2", "∞", "٣", "½"]
        for _ in 0 ..< 5000 {
            let typed = (0 ..< Int.random(in: 1 ... 5, using: &random)).map { _ in pieces.randomElement(using: &random)! }.joined()
            guard let number = InputNumberMath.parse(typed) else { continue }
            let lowest = [0, 1, -50, 1000].randomElement(using: &random)!
            let kept = InputNumberMath.fit(number, min: Double(lowest), max: Double(lowest + 99), precision: 0)
            let whole = try #require(Int(exactly: kept), "\(typed) is kept as \(kept)")
            #expect((lowest ... lowest + 99).contains(whole), "\(typed) is kept as \(kept)")
            let precision = [nil, 0, 2, 20].randomElement(using: &random)!
            let free = InputNumberMath.fit(number, min: nil, max: nil, precision: precision)
            #expect(free.isFinite && !InputNumberMath.format(free, precision: precision).isEmpty, "\(typed) is kept as \(free)")
        }
    }

    @Test func steppingKeepsTheStepsDigitsAndStartsFromMin() {
        #expect(InputNumberMath.step(0.2, by: 1, step: 0.1, min: nil, max: nil, precision: nil) == 0.3)
        #expect(InputNumberMath.step(99, by: 5, step: 1, min: 0, max: 100, precision: nil) == 100)
        #expect(InputNumberMath.step(nil, by: 1, step: 5, min: 10, max: nil, precision: nil) == 10)
        #expect(InputNumberMath.step(nil, by: -1, step: 1, min: nil, max: nil, precision: nil) == 0)
    }

    @Test func aNumberReadsWithAsFewDigitsAsItNeedsUnlessPrecisionSaysOtherwise() {
        #expect(InputNumberMath.format(42, precision: nil) == "42")
        #expect(InputNumberMath.format(0.5, precision: nil) == "0.5")
        #expect(InputNumberMath.format(1299.5, precision: 2) == "1299.50")
        #expect(InputNumberMath.format(nil, precision: 2) == "")
    }

    @Test func aCodeKeepsLettersAndDigitsUpToItsLength() {
        #expect(InputOTP.code(from: "48-a9 1z7", length: 6) == "48a91z")
        #expect(InputOTP.code(from: "12", length: 4) == "12")
    }

    @Test func theCountTakesAnEmojiAsOneCharacter() {
        #expect(TextAreaCount.label("Hello 👋", maxLength: nil) == "7")
        #expect(TextAreaCount.label("👨‍👩‍👧", maxLength: 120) == "1 / 120")
    }

    @Test func autoSizeRowsDefaultToTwoAndNoMost() {
        let on: TextAreaAutoSize = true
        #expect(on.minRows == 2 && on.maxRows == nil)
        #expect(TextAreaAutoSize.rows(min: 3, max: 6).minRows == 3)
        #expect(TextAreaAutoSize.rows(min: nil, max: 6).maxRows == 6)
    }

    @Test func enumsCarryLobesSpellings() {
        #expect(InputVariant.allCases.map(\.rawValue) == ["filled", "outlined", "borderless"])
        #expect(InputSize.allCases.map(\.rawValue) == ["small", "middle", "large"])
    }
}
