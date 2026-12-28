import Foundation

/// The look of streamed text as it arrives, as pure functions of time, so the Mac and
/// iPhone draw it alike. Lengths are in em, so they follow the text's size.
public enum StreamEffect {
    public enum Kind: String, CaseIterable, Sendable {
        /// Text shows at once, unit after unit.
        case none
        /// A unit fades in while a slight blur clears.
        case blurIn
        /// The newest letters are faint and tinted, from coral to blue.
        case softEdge
        /// The newest letters show changing stand-ins.
        case decode
        /// The newest letters are coarse pixels that shed a few of their blocks.
        case pixelTrail
        /// A unit rises into place while it fades in.
        case rise

        /// Whether a letter's look comes from how far it is behind the front of the text, rather
        /// than from how long ago it appeared.
        public var followsFront: Bool {
            switch self {
            case .softEdge, .decode, .pixelTrail: true
            case .none, .blurIn, .rise: false
            }
        }
    }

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
        /// The share of the time a unit takes to fade in that the blur takes to clear.
        public static let clearing = 0.6
        public static let reducedDuration = 0.15

        public struct Appearance: Equatable, Sendable {
            public var opacity: Double
            /// The blur radius, in em; zero once it has cleared.
            public var blur: Double
        }

        public static func appearance(age: Double, reducedMotion: Bool = false, style: StreamStyle = StreamTuning.current.answer) -> Appearance {
            if reducedMotion {
                return Appearance(opacity: min(1, max(0, age / reducedDuration)), blur: 0)
            }
            let progress = age / style.blurDuration
            let remaining = 1 - easeOut(progress / clearing)
            return Appearance(opacity: easeOut(progress), blur: remaining > 0.001 ? style.blurPoints / 16 * remaining : 0)
        }

        public static func isSettled(age: Double, reducedMotion: Bool = false, style: StreamStyle = StreamTuning.current.answer) -> Bool {
            age >= (reducedMotion ? reducedDuration : style.blurDuration)
        }
    }

    /// A unit rises a little into place while it fades in and a slight blur clears.
    public enum Rise {
        public struct Appearance: Equatable, Sendable {
            public var opacity: Double
            /// The blur radius, in em.
            public var blur: Double
            /// How far below its place the unit is, in em.
            public var drop: Double
        }

        public static func appearance(age: Double, style: StreamStyle) -> Appearance {
            let progress = easeOut(age / style.riseDuration)
            let left = 1 - progress > 0.001 ? 1 - progress : 0
            return Appearance(opacity: progress, blur: style.riseBlur / 16 * left, drop: style.riseDistance / 16 * left)
        }
    }

    /// The newest letters are faint and tinted: coral at the front, through violet to blue, then
    /// the text's own colour.
    public enum SoftEdge {
        /// How many letters behind the front the tint reaches, in edges.
        private static let tintReach = 2.4

        public static func reach(_ style: StreamStyle) -> Int {
            Int((Double(style.edgeLetters) * tintReach).rounded(.up))
        }

        /// The colour of a letter `distance` letters behind the front whose own colour is `ink`.
        public static func color(_ ink: StreamColor, distance: Double, dark: Bool, style: StreamStyle) -> StreamColor {
            let edge = Double(style.edgeLetters)
            let u = min(1, max(0, distance / (tintReach * edge)))
            let tint = StreamColor.oklch(lightness: dark ? 0.8 : 0.62, chroma: dark ? 0.15 : 0.21,
                                         hue: 300 + style.edgeHues * (0.5 - u))
            var color = ink.mixed(with: tint, amount: style.edgeTint * (1 - u * u))
            color.alpha = ink.alpha * min(1, max(0, distance / edge))
            return color
        }
    }

    /// The newest letters are coarse pixels, those before them finer ones, and each sheds a few of
    /// its blocks as it appears.
    public enum PixelTrail {
        /// How long a shed block takes to drift off.
        public static let shedding = 0.24

        public static func reach(_ style: StreamStyle) -> Int {
            style.pixelLetters + (style.pixelLetters + 1) / 2
        }

        /// How large the pixels of a letter `distance` letters behind the front are, as a share of
        /// the coarse ones; `nil` once the letter shows as it is.
        public static func scale(distance: Int, style: StreamStyle) -> Double? {
            if distance <= style.pixelLetters { return 1 }
            return distance <= reach(style) ? 0.5 : nil
        }

        public struct Particle: Equatable, Sendable {
            /// Which of the letter's blocks it was.
            public var block: Int
            /// How far it has drifted back and up, in blocks.
            public var back: Double
            public var up: Double
            /// Its side, in blocks.
            public var side: Double
        }

        /// The blocks the letter at `position`, made of `blocks`, has shed `age` seconds after it appeared.
        public static func particles(position: Int, blocks: Int, age: Double, style: StreamStyle) -> [Particle] {
            guard blocks > 0, age >= 0, age < shedding else { return [] }
            let progress = age / shedding
            let drift = easeOut(progress)
            return (0 ..< style.pixelParticles).map { index in
                let seed = Decode.hash(position, index)
                return Particle(block: seed % blocks, back: Double(2 + seed / 7 % 4) * drift, up: Double(1 + seed / 31 % 3) * drift,
                                side: progress < 0.5 ? 1 : 0.5)
            }
        }
    }

    /// The last letters behind the front of the text show changing stand-ins, so the
    /// writing shows.
    public enum Decode {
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
        /// pink at the front, bluer behind, faint.
        public static func color(distance: Int, dark: Bool, style: StreamStyle) -> StreamColor {
            let t = min(1, max(0, Double(distance) / Double(style.decodeTail)))
            let hue = 300 + 120 * (0.5 - t)
            let color = StreamColor.oklch(lightness: dark ? 0.8 : 0.62, chroma: dark ? 0.15 : 0.21, hue: hue)
            return StreamColor(red: color.red, green: color.green, blue: color.blue, alpha: style.decodeStrength * (0.55 + 0.45 * t))
        }

        public static func tick(at time: Double, style: StreamStyle) -> Int {
            Int((time / style.decodeFlicker).rounded(.down))
        }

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
        return oklab(lightness: lightness, a: chroma * cos(angle), b: chroma * sin(angle))
    }

    /// This colour with `amount`, from 0 to 1, of another, mixed in OKLab. It keeps its own alpha.
    public func mixed(with other: StreamColor, amount: Double) -> StreamColor {
        let (from, to) = (oklab, other.oklab)
        func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * amount }
        var color = Self.oklab(lightness: mix(from.lightness, to.lightness), a: mix(from.a, to.a), b: mix(from.b, to.b))
        color.alpha = alpha
        return color
    }

    private var oklab: (lightness: Double, a: Double, b: Double) {
        func decode(_ value: Double) -> Double {
            value <= 0.040_45 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let (red, green, blue) = (decode(red), decode(green), decode(blue))
        let l = cbrt(0.412_221_470_8 * red + 0.536_332_536_3 * green + 0.051_445_994_5 * blue)
        let m = cbrt(0.211_903_498_2 * red + 0.680_699_545_1 * green + 0.107_396_956_6 * blue)
        let s = cbrt(0.088_302_461_9 * red + 0.281_718_837_6 * green + 0.629_978_700_5 * blue)
        return (0.210_454_255_3 * l + 0.793_617_785_0 * m - 0.004_072_046_8 * s,
                1.977_998_495_1 * l - 2.428_592_205_0 * m + 0.450_593_709_9 * s,
                0.025_904_037_1 * l + 0.782_771_766_2 * m - 0.808_675_766_0 * s)
    }

    private static func oklab(lightness: Double, a: Double, b: Double) -> StreamColor {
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
