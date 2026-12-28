import AppKit
import CodeKit
import SwiftUI
import ThemeKit

/// A status Badge's dot colour; processing also pulses.
public enum BadgeStatus: String, CaseIterable, Sendable {
    case success
    case processing
    case `default`
    case error
    case warning

    var color: Color {
        switch self {
        case .success: .themed { $0.status.success }
        case .processing: .hueBlue
        case .default: .textQuaternary
        case .error: .themed { $0.status.error }
        case .warning: .themed { $0.status.warning }
        }
    }
}

/// A count pill's height: 18 points, 14, or 12 for the corner of an icon, which LobeHub UI has no
/// size for: it starts at the corner and grows away from the icon, so a long label leaves it in sight.
public enum BadgeSize: String, CaseIterable, Sendable {
    case `default`
    case small
    case mini

    var height: CGFloat {
        switch self {
        case .default: 18
        case .small: 14
        case .mini: 12
        }
    }

    /// The label's font, its figures an even number of points high as the pill is, so as much room is
    /// left above them as below.
    @MainActor var font: NSFont {
        let font = CodeFont.code(ofSize: self == .mini ? 9 : 11, weight: self == .mini ? .semibold : .medium)
        let height = (font.capHeight / 2).rounded() * 2
        return NSFont(descriptor: font.fontDescriptor, size: font.pointSize * height / font.capHeight) ?? font
    }

    var padding: CGFloat {
        self == .mini ? 3 : 5
    }
}

/// What a count pill shows: a number, hidden at zero and capped, or any text.
public enum BadgeCount: Sendable, Hashable, ExpressibleByIntegerLiteral, ExpressibleByStringLiteral {
    case number(Int)
    case text(String)

    public init(integerLiteral value: Int) {
        self = .number(value)
    }

    public init(stringLiteral value: String) {
        self = .text(value)
    }

    /// The pill's label, or nil when there is no pill.
    func label(overflowCount: Int, showZero: Bool) -> String? {
        switch self {
        case let .number(number):
            if number == 0, !showZero { return nil }
            return number > overflowCount ? "\(overflowCount)+" : "\(number)"
        case let .text(text):
            return text
        }
    }
}
