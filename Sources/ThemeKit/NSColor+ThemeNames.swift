#if canImport(AppKit)
import AppKit

/// The theme's colours most AppKit views reach for, by the same names SwiftUI uses.
extension NSColor {
    public static let textPrimary = NSColor.themed { $0.label.primary }
    public static let textSecondary = NSColor.themed { $0.label.secondary }
    public static let textTertiary = NSColor.themed { $0.label.tertiary }
    public static let textQuaternary = NSColor.themed { $0.label.quaternary }
    public static let textPlaceholder = NSColor.themed { $0.label.placeholder }
    public static let separatorLine = NSColor.themed { $0.label.separator }

    public static let themeAccent = NSColor.themed { $0.accent.accent }
    public static let onAccent = NSColor.themed { $0.accent.onAccent }
    public static let themeSelection = NSColor.themed { $0.accent.selection }
    public static let ink = NSColor.themed { $0.ink.ink }
    public static let inkWhite = NSColor.themed { $0.ink.white }
    public static let inkBlack = NSColor.themed { $0.ink.black }
    public static let windowPanel = NSColor.themed { $0.window.panel }
    public static let windowTextBackground = NSColor.themed { $0.window.textBackground }

    public static let hueRed = NSColor.themed { $0.hue.red }
    public static let hueOrange = NSColor.themed { $0.hue.orange }
    public static let hueGreen = NSColor.themed { $0.hue.green }
    public static let hueGray = NSColor.themed { $0.hue.gray }
}
#endif
