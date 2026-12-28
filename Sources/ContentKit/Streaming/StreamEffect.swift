import Foundation

/// The look of streamed text as it arrives, as pure functions of time, so the Mac and
/// iPhone draw it alike. Lengths are in em, so they follow the text's size.
public enum StreamEffect {
    /// Ease-out, cubic-bezier(0, 0, 0.2, 1).
    public static func easeOut(_ progress: Double) -> Double {
        let x = min(1, max(0, progress))
        guard x > 0, x < 1 else { return x }
        // Solve the curve's x(t) = x for t by Newton's method, then read y(t).
        let (x1, x2, y1, y2) = (0.0, 0.2, 0.0, 1.0)
        func coordinate(_ t: Double, _ a: Double, _ b: Double) -> Double {
            3 * (1 - t) * (1 - t) * t * a + 3 * (1 - t) * t * t * b + t * t * t
        }
        func slope(_ t: Double, _ a: Double, _ b: Double) -> Double {
            3 * (1 - t) * (1 - t) * a + 6 * (1 - t) * t * (b - a) + 3 * t * t * (1 - b)
        }
        var t = x
        for _ in 0 ..< 8 {
            let delta = coordinate(t, x1, x2) - x
            if abs(delta) < 1e-5 { break }
            let derivative = slope(t, x1, x2)
            guard abs(derivative) > 1e-6 else { break }
            t = min(1, max(0, t - delta / derivative))
        }
        return coordinate(t, y1, y2)
    }

    /// A unit fades in while a slight blur clears, sharp before it is fully opaque.
    public enum BlurIn {
        public static var duration: Double { StreamTuning.current.blurDuration }
        /// In em: points at 16-point text.
        public static var blur: Double { StreamTuning.current.blurPoints / 16 }
        /// The share of `duration` the blur takes to clear.
        public static let clearing = 0.6
        public static let reducedDuration = 0.15

        public struct Appearance: Equatable, Sendable {
            public var opacity: Double
            /// The blur radius, in em; zero once it has cleared.
            public var blur: Double
        }

        public static func appearance(age: Double, reducedMotion: Bool = false) -> Appearance {
            if reducedMotion {
                return Appearance(opacity: min(1, max(0, age / reducedDuration)), blur: 0)
            }
            let progress = age / duration
            let remaining = 1 - easeOut(progress / clearing)
            return Appearance(opacity: easeOut(progress), blur: remaining > 0.001 ? blur * remaining : 0)
        }

        public static func isSettled(age: Double, reducedMotion: Bool = false) -> Bool {
            age >= (reducedMotion ? reducedDuration : duration)
        }
    }

    /// The last letters behind the front of the text show changing stand-ins, so the
    /// writing shows.
    public enum Decode {
        public static var tail: Int { StreamTuning.current.decodeTail }
        /// How long a stand-in shows before it changes.
        public static var flicker: Double { StreamTuning.current.decodeFlicker }
        public static var strength: Double { StreamTuning.current.decodeStrength }

        private static let regular = Array("acenorsuvxz0235689=+*")
        private static let narrow = Array("il1!:;|.")
        private static let narrowLetters: Set<Character> = Set("ijlftrI1!.,;:'\"|()[]-")
        private static let cjk = Array("的一是不了人我在有他这中大来上国个到说们为子和你地出道也时年")

        /// The stand-in for the letter at `position` during flicker `tick`, as wide as the
        /// letter so it never crowds its neighbours; `nil` for a space.
        public static func standIn(for character: Character, position: Int, tick: Int) -> Character? {
            guard !character.isWhitespace else { return nil }
            let set = StreamUnit.isCJK(character) ? cjk : narrowLetters.contains(character) ? narrow : regular
            return set[hash(position, tick) % set.count]
        }

        /// The stand-in's colour for a letter `distance` letters behind the front, from 1:
        /// pink at the front, bluer behind, faint. `tail` is how many letters show stand-ins.
        public static func color(distance: Int, tail: Int = Decode.tail, dark: Bool) -> StreamColor {
            let t = min(1, max(0, Double(distance) / Double(tail)))
            let hue = 300 + 120 * (0.5 - t)
            let color = StreamColor.oklch(lightness: dark ? 0.8 : 0.62, chroma: dark ? 0.15 : 0.21, hue: hue)
            return StreamColor(red: color.red, green: color.green, blue: color.blue, alpha: strength * (0.55 + 0.45 * t))
        }

        public static func tick(at time: Double) -> Int { Int((time / flicker).rounded(.down)) }

        static func hash(_ position: Int, _ tick: Int) -> Int {
            var value = UInt64(truncatingIfNeeded: position) &* 0x9E37_79B9_7F4A_7C15 ^ UInt64(truncatingIfNeeded: tick) &* 0xC2B2_AE3D_27D4_EB4F
            value ^= value >> 31
            value &*= 0xBF58_476D_1CE4_E5B9
            value ^= value >> 29
            return Int(value % UInt64(Int.max))
        }
    }
}

public struct StreamColor: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// An OKLCH colour in sRGB, clamped to its gamut.
    public static func oklch(lightness: Double, chroma: Double, hue: Double) -> StreamColor {
        let angle = hue * .pi / 180
        let a = chroma * cos(angle)
        let b = chroma * sin(angle)
        let l = pow(lightness + 0.396_337_777_4 * a + 0.215_803_757_3 * b, 3)
        let m = pow(lightness - 0.105_561_345_8 * a - 0.063_854_172_8 * b, 3)
        let s = pow(lightness - 0.089_484_177_5 * a - 1.291_485_548_0 * b, 3)
        func encode(_ linear: Double) -> Double {
            let value = min(1, max(0, linear))
            return value <= 0.003_130_8 ? 12.92 * value : 1.055 * pow(value, 1 / 2.4) - 0.055
        }
        return StreamColor(
            red: encode(4.076_741_662_1 * l - 3.307_711_591_3 * m + 0.230_969_929_2 * s),
            green: encode(-1.268_438_004_6 * l + 2.609_757_401_1 * m - 0.341_319_396_5 * s),
            blue: encode(-0.004_196_086_3 * l - 0.703_418_614_7 * m + 1.707_614_701_0 * s)
        )
    }
}
