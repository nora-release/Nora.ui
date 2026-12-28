import SwiftUI
import ThemeKit

public enum AvatarShape: String, CaseIterable, Sendable {
    case circle, square
}

public enum AvatarVariant: String, CaseIterable, Sendable {
    /// No fill or border of its own.
    case borderless
    /// A faint fill behind the content.
    case filled
    /// A hairline border on the container background.
    case outlined
}

/// How an avatar with no image, emoji or custom content shows its name.
public enum AvatarFallbackVariant: String, CaseIterable, Sendable {
    /// Soft clouds of colour the name makes.
    case marble
    /// A face.
    case beam
    /// A grid of squares.
    case pixel
    /// Two bands that fade.
    case sunset
    /// Circles in one another, in halves.
    case ring
    /// A bar, a circle and a line.
    case bauhaus
    /// The text in capitals, cut to two characters unless `sliceText` is off.
    case text
    /// The first letters of the name's first and last words, on a tint the name picks.
    case initials

    /// Drawn as a picture the name makes, the same each time.
    var isPicture: Bool { self != .text && self != .initials }
}

/// What an avatar's string is, and how the size drives its shape and type, after LobeHub UI's
/// Avatar utilities.
public enum AvatarMetrics {
    /// A string that starts like a path, a web address or a data URI is an image.
    nonisolated static func isImage(_ avatar: String) -> Bool {
        ["/", "http", "data:"].contains { avatar.hasPrefix($0) }
    }

    /// A string that is a single emoji.
    nonisolated static func isEmoji(_ avatar: String) -> Bool {
        let trimmed = avatar.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count == 1, let first = trimmed.unicodeScalars.first else { return false }
        return first.properties.isEmojiPresentation
            || (first.properties.isEmoji && trimmed.unicodeScalars.count > 1)
    }

    nonisolated static func text(_ text: String?, slice: Bool) -> String {
        guard let text, !text.isEmpty else { return "" }
        let upper = text.uppercased()
        return slice ? String(upper.prefix(2)) : upper
    }

    nonisolated static func initials(_ name: String) -> String {
        let parts = name.split(whereSeparator: \.isWhitespace)
        let first = parts.first?.first.map(String.init) ?? ""
        let last = parts.count > 1 ? parts.last?.first.map(String.init) ?? "" : ""
        let initials = (first + last).uppercased()
        return initials.isEmpty ? "?" : initials
    }

    /// The preset palette a name picks for its initials, by the hash LobeHub UI uses.
    nonisolated static func initialsPalette(_ name: String) -> TagColor {
        let palettes: [TagColor] = [.red, .volcano, .orange, .gold, .lime, .green, .cyan, .blue, .geekblue, .purple, .magenta]
        var hue = 0
        for unit in name.utf16 {
            hue = (hue * 31 + Int(unit)) % 360
        }
        return palettes[hue % palettes.count]
    }

    public nonisolated static func radius(size: CGFloat, shape: AvatarShape) -> CGFloat {
        if shape == .circle { return size / 2 }
        return size < 24 ? size * 0.33 : max(size / 6, 2)
    }

    /// The emoji's side: the full avatar, or 85% of it on a background.
    nonisolated static func emojiSize(size: CGFloat, hasBackground: Bool, scaleWithBackground: Bool) -> CGFloat {
        if scaleWithBackground {
            return hasBackground ? size * 0.85 : size
        }
        return size * 0.85
    }
}
