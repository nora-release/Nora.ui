import Foundation

/// How large a picture is asked to be, as the `width` and `height` of an HTML `<img>` say it.
public struct MediaSize: Equatable, Sendable {
    public enum Length: Equatable, Sendable {
        case points(Double)
        /// A part of the width there is.
        case fraction(Double)
    }

    public var width: Length?
    public var height: Double?

    public init(width: Length? = nil, height: Double? = nil) {
        self.width = width
        self.height = height
    }

    /// Reads the two attributes; nil when neither asks for anything.
    public init?(width: String?, height: String?) {
        let width = width.flatMap(Self.length)
        var points: Double?
        if case let .points(value)? = height.flatMap(Self.length) { points = value }
        guard width != nil || points != nil else { return nil }
        self.init(width: width, height: points)
    }

    private static func length(_ text: String) -> Length? {
        guard let match = text.firstMatch(of: /^\s*([0-9]{1,5}(?:\.[0-9]+)?)\s*(%|px|\s*$)/.ignoresCase()),
              let value = Double(match.output.1), value > 0 else { return nil }
        return match.output.2 == "%" ? .fraction(min(1, value / 100)) : .points(value)
    }

    /// The size in a place `available` wide: what is asked for, in the picture's own proportions once these
    /// are known, and no wider than the place. Nil when nothing is asked for.
    public func fitted(aspectRatio: Double?, in available: Double) -> CGSize? {
        let asked: Double? = switch width {
        case let .points(value): value
        case let .fraction(value): available * value
        case nil: nil
        }
        let size: CGSize
        switch (asked, height) {
        case (nil, nil): return nil
        case let (width?, height?):
            guard let aspectRatio else { size = CGSize(width: width, height: height); break }
            let fitting = min(width, height * aspectRatio)
            size = CGSize(width: fitting, height: fitting / aspectRatio)
        case let (width?, nil): size = CGSize(width: width, height: width / (aspectRatio ?? Self.guessedRatio))
        case let (nil, height?): size = CGSize(width: height * (aspectRatio ?? Self.guessedRatio), height: height)
        }
        let scale = min(1, available / max(1, size.width))
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    /// The proportions of a picture that has not loaded.
    private static let guessedRatio = 5.0 / 3
}
