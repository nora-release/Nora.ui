import os

/// A colour theme for Nora on the Mac and the iPhone, shaped as Base46 shapes one: the interface's
/// own colours, and Base16's sixteen for code, charts and diagrams. Each appearance has a palette.
///
/// Every colour the apps draw comes from a palette; a view may still lay its own opacity over one.
public struct Theme: Sendable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var light: ThemePalette
    public var dark: ThemePalette
    /// The VS Code themes code is highlighted with, by the names Shiki knows them by.
    public var code: ThemeCodeThemes

    public func palette(isDark: Bool) -> ThemePalette {
        isDark ? dark : light
    }

    /// Every theme a person can pick.
    public static let all: [Theme] = [.vitesse, .github, .vercel]

    /// The theme the apps draw with. Themed colours read it each time they are drawn, so after
    /// `select(_:)` a view only has to redraw.
    public static var current: Theme {
        selection.withLock { $0 }
    }

    /// Draws with the theme `id` names, or with the first theme when no theme has that id.
    public static func select(_ id: String) {
        let theme = all.first { $0.id == id } ?? all[0]
        selection.withLock { $0 = theme }
    }

    private static let selection = OSAllocatedUnfairLock(initialState: Theme.vitesse)
}

/// A theme's code highlighting: a VS Code theme for each appearance.
public struct ThemeCodeThemes: Sendable, Equatable {
    public var light: String
    public var dark: String

    public func name(isDark: Bool) -> String {
        isDark ? dark : light
    }
}

/// Every colour one appearance of a theme draws with.
public struct ThemePalette: Sendable, Equatable {
    public var ink: ThemeInkColors
    public var label: ThemeLabelColors
    public var accent: ThemeAccentColors
    public var hue: ThemeHueColors
    public var window: ThemeWindowColors
    public var content: ThemeContentColors
    public var status: ThemeStatusColors
    public var notch: ThemeNotchColors
    public var notification: ThemeNotificationColors
    public var git: ThemeGitColors
    public var terminal: ThemeTerminalColors
    public var decor: ThemeDecorColors
    public var base16: ThemeBase16
    /// The series a chart draws, in order; a chart with more series starts again from the first.
    public var chart: [ThemeColor]
}

/// Base46's `white` and `black`, and the ink that is black in light and white in dark.
public struct ThemeInkColors: Sendable, Equatable {
    /// The colour of the foreground's own ink: hover washes, hairlines and fills laid at an opacity.
    public var ink: ThemeColor
    public var white: ThemeColor
    public var black: ThemeColor
}

/// Text, from the strongest to the faintest, and the line between rows.
public struct ThemeLabelColors: Sendable, Equatable {
    public var primary: ThemeColor
    public var secondary: ThemeColor
    public var tertiary: ThemeColor
    public var quaternary: ThemeColor
    public var placeholder: ThemeColor
    public var separator: ThemeColor
}

public struct ThemeAccentColors: Sendable, Equatable {
    /// Selected controls, focus, and the one action a view leads with.
    public var accent: ThemeColor
    /// A selected row of a list or menu.
    public var selection: ThemeColor
    /// Text and glyphs drawn on the accent or on a selected row.
    public var onAccent: ThemeColor
}

/// Named hues for what a colour means on its own: red for danger, green for done, and so on.
public struct ThemeHueColors: Sendable, Equatable {
    public var red: ThemeColor
    public var orange: ThemeColor
    public var yellow: ThemeColor
    public var green: ThemeColor
    public var mint: ThemeColor
    public var teal: ThemeColor
    public var cyan: ThemeColor
    public var blue: ThemeColor
    public var indigo: ThemeColor
    public var purple: ThemeColor
    public var pink: ThemeColor
    public var brown: ThemeColor
    public var gray: ThemeColor
    /// LobeHub UI's preset hues that the ones above do not cover: a fiery red-orange, an amber
    /// gold, a yellow-green lime, a deep blue between blue and indigo, and a purple-red magenta.
    public var volcano: ThemeColor
    public var gold: ThemeColor
    public var lime: ThemeColor
    public var geekblue: ThemeColor
    public var magenta: ThemeColor
}

/// The main window around the conversation: its background, sidebar, title bar and composer.
public struct ThemeWindowColors: Sendable, Equatable {
    public var background: ThemeColor
    /// A floating panel's or a sheet's background.
    public var panel: ThemeColor
    /// Behind a document, a diff or a file's text.
    public var textBackground: ThemeColor
    public var chrome: ThemeColor
    public var sidebar: ThemeColor
    public var sidebarRowHighlight: ThemeColor
    public var cardStroke: ThemeColor
    public var formSection: ThemeColor
    public var composerFill: ThemeColor
    public var composerContextFill: ThemeColor
    public var composerStroke: ThemeColor
    public var composerShadow: ThemeColor
    public var toastBackground: ThemeColor
    public var toastStroke: ThemeColor
    /// The small window an update notice draws to show what changed.
    public var updatePreview: ThemeColor
}

/// What the conversation and documents draw on that background: text, lines, buttons and code.
public struct ThemeContentColors: Sendable, Equatable {
    public var surface: ThemeColor
    public var layoutBackground: ThemeColor

    public var text: ThemeColor
    public var secondaryText: ThemeColor
    public var tertiaryText: ThemeColor
    public var disabledText: ThemeColor

    public var border: ThemeColor
    public var strongBorder: ThemeColor
    public var alertBorder: ThemeColor
    public var detailRule: ThemeColor
    /// The line between a reply's folded work and its answer.
    public var divider: ThemeColor

    public var primary: ThemeColor
    public var primaryHover: ThemeColor
    public var primaryActive: ThemeColor
    public var primaryBackground: ThemeColor
    public var primaryText: ThemeColor

    public var controlBackground: ThemeColor
    public var controlHover: ThemeColor
    public var controlActive: ThemeColor

    public var userBubble: ThemeColor
    /// The chip behind a step's keyword and inline code.
    public var keywordChip: ThemeColor
    public var inlineCodeBorder: ThemeColor
    public var codeHeader: ThemeColor
    public var tableBorder: ThemeColor
    public var tableHeader: ThemeColor

    /// A picture that could not load: its fill and the outline of its glyph.
    public var mediaPlaceholder: ThemeColor
    public var mediaPlaceholderStroke: ThemeColor
    /// A rich preview's mode switch: its track and the selected mode.
    public var richTrack: ThemeColor
    public var richSelected: ThemeColor
}

/// Colours that say something: a link, focus, success, a warning, an error.
public struct ThemeStatusColors: Sendable, Equatable {
    public var focusRing: ThemeColor
    public var link: ThemeColor
    public var linkHover: ThemeColor
    public var success: ThemeColor
    public var warning: ThemeColor
    public var error: ThemeColor
    public var errorActive: ThemeColor
    public var errorBackground: ThemeColor
    public var purple: ThemeColor
    /// The check on a toast that confirms something was done.
    public var confirmation: ThemeColor
    /// The fast tier's bolt.
    public var fast: ThemeColor
    /// A model option that costs more or behaves differently.
    public var caution: ThemeColor
    /// A request's trace: a finished answer, a cut-off one, tool calls, a refusal, an error.
    public var traceSuccess: ThemeColor
    public var traceWarning: ThemeColor
    public var traceTool: ThemeColor
    public var traceRefusal: ThemeColor
    public var traceError: ThemeColor
}

/// The notch, which is always dark: its expanded surface and the cards of running tasks.
public struct ThemeNotchColors: Sendable, Equatable {
    public var background: ThemeColor
    public var foreground: ThemeColor
    public var surfaceTop: ThemeColor
    public var surfaceBottom: ThemeColor
    public var runningCard: ThemeColor
    public var completedCard: ThemeColor
    public var failedCard: ThemeColor
    /// A task card, by the task's state.
    public var taskRunning: ThemeColor
    public var taskWaiting: ThemeColor
    public var taskCompleted: ThemeColor
    public var taskFailed: ThemeColor
    public var taskCancelled: ThemeColor
    /// A task that asks to use the computer: its amber, its card, and the card once it has begun.
    public var computerUse: ThemeColor
    public var computerUseCard: ThemeColor
    public var startedCard: ThemeColor
    /// The card that lists what is waiting on the person.
    public var listCard: ThemeColor
}

/// A repository's changes and history.
public struct ThemeGitColors: Sendable, Equatable {
    public var added: ThemeColor
    public var untracked: ThemeColor
    public var modified: ThemeColor
    public var deleted: ThemeColor
    /// The colours an author without a picture is drawn in, picked from their name.
    public var authors: [ThemeColor]
}

/// The stack of notifications at a window's edge.
public struct ThemeNotificationColors: Sendable, Equatable {
    public var surface: ThemeColor
    public var card: ThemeColor
    public var primaryText: ThemeColor
    public var secondaryText: ThemeColor
    public var tertiaryText: ThemeColor
}

/// A terminal's own colours: its text, its selection, and the sixteen ANSI colours programs pick
/// from, `ansi[0]`–`ansi[7]` black to white and `ansi[8]`–`ansi[15]` their bright forms.
public struct ThemeTerminalColors: Sendable, Equatable {
    public var foreground: ThemeColor
    /// Opaque, since a terminal cannot lay a selection over its text at an opacity.
    public var selection: ThemeColor
    public var ansi: [ThemeColor]
}

/// Colours that decorate rather than mean: gradients and the colours a person picks for a label.
public struct ThemeDecorColors: Sendable, Equatable {
    /// The sparkle of settings that use AI.
    public var aiGradient: [ThemeColor]
    /// Behind a plugin's page header.
    public var pluginHeroGradient: [ThemeColor]
    /// Behind a message shared as a picture.
    public var shareGradient: [ThemeColor]
    /// The icon behind each of Nora's sounds.
    public var soundCopy: [ThemeColor]
    public var soundTaskComplete: [ThemeColor]
    public var soundTaskCreated: [ThemeColor]
    public var soundPermission: [ThemeColor]
    public var soundSchedule: [ThemeColor]
    public var soundError: [ThemeColor]
    /// The colours a browser environment can be labelled with.
    public var labelBlue: ThemeColor
    public var labelGreen: ThemeColor
    public var labelOrange: ThemeColor
    public var labelRed: ThemeColor
    public var labelPurple: ThemeColor
    public var labelPink: ThemeColor
    public var labelTeal: ThemeColor
    public var labelYellow: ThemeColor
    /// The pictures a name makes for an avatar that has none, five.
    public var avatar: [ThemeColor]
}

/// Base16's sixteen colours: `base00`–`base07` run from the background to the brightest text,
/// `base08`–`base0F` are the accents (red, orange, yellow, green, cyan, blue, purple, brown).
public struct ThemeBase16: Sendable, Equatable {
    public var base00: ThemeColor
    public var base01: ThemeColor
    public var base02: ThemeColor
    public var base03: ThemeColor
    public var base04: ThemeColor
    public var base05: ThemeColor
    public var base06: ThemeColor
    public var base07: ThemeColor
    public var base08: ThemeColor
    public var base09: ThemeColor
    public var base0A: ThemeColor
    public var base0B: ThemeColor
    public var base0C: ThemeColor
    public var base0D: ThemeColor
    public var base0E: ThemeColor
    public var base0F: ThemeColor
}
