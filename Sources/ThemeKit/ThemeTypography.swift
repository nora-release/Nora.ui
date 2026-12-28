#if os(macOS)
import AppKit
import Foundation
import Observation
import SwiftUI

/// The typeface and size the Mac app's text is drawn in, chosen in Settings → General (Nora for
/// iPhone draws in the system's fonts). Every font is asked for through
/// ``Font/app(size:weight:design:)``, ``Font/app(_:)`` or `NSFont.app(ofSize:weight:)`, which give
/// the system's own fonts until a change is made. A view that reads one in its body draws again
/// when the choice changes; AppKit views listen for ``didChange``.
public final class ThemeTypography: Observable, @unchecked Sendable {
    public struct Choice: Equatable, Sendable {
        /// A font family installed on this Mac, or none for the system font.
        public var family: String?
        /// The size body text is drawn at; every other size keeps its proportion to it.
        public var size: Double

        public init(family: String? = nil, size: Double = ThemeTypography.standardSize) {
            self.family = family.flatMap { $0.isEmpty ? nil : $0 }
            self.size = size
        }

        public var isStandard: Bool {
            family == nil && size == ThemeTypography.standardSize
        }

        /// How much larger than the system's sizes text is drawn.
        public var scale: CGFloat {
            CGFloat(size / ThemeTypography.standardSize)
        }
    }

    /// The system's body size on the Mac.
    public static let standardSize = 13.0
    public static let sizes: ClosedRange<Double> = 10 ... 20
    public static let shared = ThemeTypography()
    public static let didChange = Notification.Name("ThemeTypographyDidChange")

    private let registrar = ObservationRegistrar()
    private let lock = NSLock()
    private var stored = Choice()

    public var choice: Choice {
        registrar.access(self, keyPath: \.choice)
        return lock.withLock { stored }
    }

    /// A length that makes room for text, `points` at the standard size, at the chosen one.
    public static func scaled(_ points: CGFloat) -> CGFloat {
        let scale = shared.choice.scale
        return scale == 1 ? points : (points * scale).rounded(.up)
    }

    /// Draws text in `choice` from now on and tells every view to draw again.
    public func select(_ choice: Choice) {
        guard choice != lock.withLock({ stored }) else { return }
        registrar.withMutation(of: self, keyPath: \.choice) {
            lock.withLock { stored = choice }
        }
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }
}

public extension Font {
    /// The app's font at `size` in the system's terms: scaled with the chosen size and drawn in
    /// the chosen family, except monospaced, rounded and serif text, which keep the system's
    /// face.
    static func app(size: CGFloat, weight: Font.Weight? = nil, design: Font.Design? = nil) -> Font {
        let choice = ThemeTypography.shared.choice
        let scaled = size * choice.scale
        guard let family = choice.family, design == nil || design == .default else {
            return .system(size: scaled, weight: weight, design: design)
        }
        let font = Font.custom(family, fixedSize: scaled)
        return weight.map { font.weight($0) } ?? font
    }

    /// A text style in the app's font: the system's own style until a change is made.
    static func app(_ style: Font.TextStyle) -> Font {
        let choice = ThemeTypography.shared.choice
        guard !choice.isStandard else { return .system(style) }
        return app(size: style.macSize, weight: style == .headline ? .bold : nil)
    }
}

extension Font.TextStyle {
    /// The point size of each text style on the Mac.
    var macSize: CGFloat {
        switch self {
        case .largeTitle: 26
        case .title: 22
        case .title2: 17
        case .title3: 15
        case .headline, .body: 13
        case .subheadline: 11
        case .callout: 12
        case .footnote, .caption, .caption2: 10
        @unknown default: 13
        }
    }
}

public extension NSFont {
        /// The app's font at `size` in the system's terms, as ``SwiftUI/Font/app(size:weight:design:)``.
        static func app(ofSize size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
            let choice = ThemeTypography.shared.choice
            let scaled = size * choice.scale
            guard let family = choice.family else { return .systemFont(ofSize: scaled, weight: weight) }
            let descriptor = NSFontDescriptor(fontAttributes: [
                .family: family,
                .traits: [NSFontDescriptor.TraitKey.weight: weight.rawValue],
            ])
            return NSFont(descriptor: descriptor, size: scaled) ?? .systemFont(ofSize: scaled, weight: weight)
        }

        /// The system's monospaced font, scaled with the chosen size.
        static func appMonospaced(ofSize size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
            .monospacedSystemFont(ofSize: size * ThemeTypography.shared.choice.scale, weight: weight)
        }

        /// The app's font with figures of one width.
        static func appMonospacedDigit(ofSize size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
            let font = app(ofSize: size, weight: weight)
            let descriptor = font.fontDescriptor.addingAttributes([
                .featureSettings: [[
                    NSFontDescriptor.FeatureKey.typeIdentifier: kNumberSpacingType,
                    NSFontDescriptor.FeatureKey.selectorIdentifier: kMonospacedNumbersSelector,
                ]],
            ])
            return NSFont(descriptor: descriptor, size: font.pointSize) ?? font
        }

        /// Families installed on this Mac a person may pick, in name order.
        static var appFamilies: [String] {
            NSFontManager.shared.availableFontFamilies
                .filter { !$0.hasPrefix(".") }
                .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        }
    }
#endif
