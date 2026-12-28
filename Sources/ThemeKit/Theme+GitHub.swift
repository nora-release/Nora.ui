public extension Theme {
    /// Primer's GitHub Light Default and GitHub Dark Default (github-vscode-theme): GitHub's own
    /// greys, its blue for what leads, and the theme's colours for code and the terminal.
    static let github = Theme(
        id: "github", name: "GitHub", light: .githubLight, dark: .githubDark,
        code: ThemeCodeThemes(light: "github-light-default", dark: "github-dark-default")
    )
}

extension ThemePalette {
    static let githubLight = ThemePalette(
        ink: ThemeInkColors(ink: ThemeColor(0x1F2328), white: ThemeColor(0xFFFFFF), black: ThemeColor(0x000000)),
        label: ThemeLabelColors(
            primary: ThemeColor(0x1F2328),
            secondary: ThemeColor(0x656D76),
            tertiary: ThemeColor(0x8C959F),
            quaternary: ThemeColor(0x1F2328, alpha: 0.094),
            placeholder: ThemeColor(0x6E7781),
            separator: ThemeColor(0x1F2328, alpha: 0.08)
        ),
        accent: ThemeAccentColors(accent: ThemeColor(0x0969DA), selection: ThemeColor(0x0969DA), onAccent: ThemeColor(0xFFFFFF)),
        hue: ThemeHueColors(
            red: ThemeColor(0xCF222E), orange: ThemeColor(0xBC4C00), yellow: ThemeColor(0x9A6700),
            green: ThemeColor(0x1A7F37), mint: ThemeColor(0x2DA44E), teal: ThemeColor(0x1B7C83),
            cyan: ThemeColor(0x3192AA), blue: ThemeColor(0x0969DA), indigo: ThemeColor(0x6639BA),
            purple: ThemeColor(0x8250DF), pink: ThemeColor(0xBF3989), brown: ThemeColor(0x953800),
            gray: ThemeColor(0x6E7781),
            volcano: ThemeColor(0xC53B16), gold: ThemeColor(0xB07A00), lime: ThemeColor(0x5A8A00),
            geekblue: ThemeColor(0x2F4FD6), magenta: ThemeColor(0xB0298F)
        ),
        window: ThemeWindowColors(
            background: .gray(0xFF),
            panel: .gray(0xFF),
            textBackground: .gray(0xFF),
            chrome: ThemeColor(0xF6F8FA, alpha: 0.55),
            sidebar: ThemeColor(0xF6F8FA, alpha: 0.6),
            sidebarRowHighlight: ThemeColor(0x818B98, alpha: 0.15),
            cardStroke: ThemeColor(0xD8DEE4),
            formSection: ThemeColor(0xF6F8FA),
            composerFill: .gray(0xFF),
            composerContextFill: ThemeColor(0xF6F8FA),
            composerStroke: ThemeColor(0xD0D7DE),
            composerShadow: ThemeColor(0x1F2328, alpha: 0.06),
            toastBackground: .gray(0xFF),
            toastStroke: ThemeColor(0xD0D7DE),
            updatePreview: ThemeColor(0xF6F8FA)
        ),
        content: ThemeContentColors(
            surface: .gray(0xFF),
            layoutBackground: ThemeColor(0xF6F8FA),
            text: ThemeColor(0x1F2328),
            secondaryText: ThemeColor(0x656D76),
            tertiaryText: ThemeColor(0x8C959F),
            disabledText: ThemeColor(0xAFB8C1),
            border: ThemeColor(0xD8DEE4),
            strongBorder: ThemeColor(0xD0D7DE),
            alertBorder: ThemeColor(0xD0D7DE),
            detailRule: ThemeColor(0xD8DEE4),
            divider: ThemeColor(0x1F2328, alpha: 0.08),
            primary: ThemeColor(0x0969DA),
            primaryHover: ThemeColor(0x0860CA),
            primaryActive: ThemeColor(0x0757BA),
            primaryBackground: ThemeColor(0xDDF4FF),
            primaryText: .gray(0xFF),
            controlBackground: ThemeColor(0xF6F8FA),
            controlHover: ThemeColor(0xEAEEF2),
            controlActive: ThemeColor(0xD0D7DE),
            userBubble: ThemeColor(0xF6F8FA),
            keywordChip: ThemeColor(0xAFB8C1, alpha: 0.2),
            inlineCodeBorder: ThemeColor(0x1F2328, alpha: 0.04),
            codeHeader: ThemeColor(0x1F2328, alpha: 0.03),
            tableBorder: ThemeColor(0xD0D7DE),
            tableHeader: ThemeColor(0xF6F8FA),
            mediaPlaceholder: ThemeColor(0xF6F8FA),
            mediaPlaceholderStroke: ThemeColor(0xD0D7DE),
            richTrack: ThemeColor(0xEAEEF2),
            richSelected: .gray(0xFF)
        ),
        status: ThemeStatusColors(
            focusRing: ThemeColor(0x0969DA, alpha: 0.6),
            link: ThemeColor(0x0969DA),
            linkHover: ThemeColor(0x0550AE),
            success: ThemeColor(0x1A7F37),
            warning: ThemeColor(0x9A6700),
            error: ThemeColor(0xCF222E),
            errorActive: ThemeColor(0xA40E26),
            errorBackground: ThemeColor(0xFFEBE9),
            purple: ThemeColor(0x8250DF),
            confirmation: ThemeColor(0x1A7F37),
            fast: ThemeColor(0xBF8700),
            caution: ThemeColor(0xBC4C00),
            traceSuccess: ThemeColor(0x1A7F37),
            traceWarning: ThemeColor(0x9A6700),
            traceTool: ThemeColor(0x0969DA),
            traceRefusal: ThemeColor(0xBC4C00),
            traceError: ThemeColor(0xCF222E)
        ),
        notch: .standard,
        notification: ThemeNotificationColors(
            surface: ThemeColor(0xF6F8FA),
            card: .gray(0xFF),
            primaryText: ThemeColor(0x1F2328),
            secondaryText: ThemeColor(0x656D76),
            tertiaryText: ThemeColor(0x8C959F)
        ),
        git: ThemeGitColors.standard(
            added: ThemeColor(0x1A7F37), untracked: ThemeColor(0x1A7F37),
            modified: ThemeColor(0x9A6700), deleted: ThemeColor(0xCF222E)
        ),
        terminal: ThemeTerminalColors(
            foreground: ThemeColor(0x1F2328),
            selection: ThemeColor(0xDDF4FF),
            ansi: [
                ThemeColor(0x24292F), ThemeColor(0xCF222E), ThemeColor(0x116329), ThemeColor(0x4D2D00),
                ThemeColor(0x0969DA), ThemeColor(0x8250DF), ThemeColor(0x1B7C83), ThemeColor(0x6E7781),
                ThemeColor(0x57606A), ThemeColor(0xA40E26), ThemeColor(0x1A7F37), ThemeColor(0x633C01),
                ThemeColor(0x218BFF), ThemeColor(0xA475F9), ThemeColor(0x3192AA), ThemeColor(0x8C959F),
            ]
        ),
        decor: ThemeDecorColors.standard(
            pluginHeroGradient: [ThemeColor(0xDDF4FF), ThemeColor(0xF6F8FA)]
        ),
        base16: ThemeBase16(
            base00: ThemeColor(0xFFFFFF),
            base01: ThemeColor(0xF6F8FA),
            base02: ThemeColor(0xD0D7DE),
            base03: ThemeColor(0x8C959F),
            base04: ThemeColor(0x57606A),
            base05: ThemeColor(0x1F2328),
            base06: ThemeColor(0x1F2328),
            base07: ThemeColor(0x1F2328),
            base08: ThemeColor(0xCF222E),
            base09: ThemeColor(0x953800),
            base0A: ThemeColor(0x9A6700),
            base0B: ThemeColor(0x1A7F37),
            base0C: ThemeColor(0x1B7C83),
            base0D: ThemeColor(0x0550AE),
            base0E: ThemeColor(0x8250DF),
            base0F: ThemeColor(0x82071E)
        ),
        chart: [
            ThemeColor(0x0969DA), ThemeColor(0x1A7F37), ThemeColor(0x9A6700), ThemeColor(0xCF222E),
            ThemeColor(0x8250DF), ThemeColor(0xBF3989), ThemeColor(0x1B7C83),
        ]
    )

    static let githubDark = ThemePalette(
        ink: ThemeInkColors(ink: ThemeColor(0xE6EDF3), white: ThemeColor(0xFFFFFF), black: ThemeColor(0x000000)),
        label: ThemeLabelColors(
            primary: ThemeColor(0xE6EDF3),
            secondary: ThemeColor(0x7D8590),
            tertiary: ThemeColor(0x6E7681),
            quaternary: ThemeColor(0xE6EDF3, alpha: 0.094),
            placeholder: ThemeColor(0x6E7681),
            separator: ThemeColor(0xE6EDF3, alpha: 0.08)
        ),
        accent: ThemeAccentColors(accent: ThemeColor(0x1F6FEB), selection: ThemeColor(0x1F6FEB), onAccent: ThemeColor(0xFFFFFF)),
        hue: ThemeHueColors(
            red: ThemeColor(0xF85149), orange: ThemeColor(0xDB6D28), yellow: ThemeColor(0xD29922),
            green: ThemeColor(0x3FB950), mint: ThemeColor(0x56D364), teal: ThemeColor(0x39C5CF),
            cyan: ThemeColor(0x56D4DD), blue: ThemeColor(0x58A6FF), indigo: ThemeColor(0xA371F7),
            purple: ThemeColor(0xBC8CFF), pink: ThemeColor(0xDB61A2), brown: ThemeColor(0xFFA657),
            gray: ThemeColor(0x8B949E),
            volcano: ThemeColor(0xF0683F), gold: ThemeColor(0xE3B341), lime: ThemeColor(0xA6D44A),
            geekblue: ThemeColor(0x7A8CFF), magenta: ThemeColor(0xE85AC9)
        ),
        window: ThemeWindowColors(
            background: ThemeColor(0x0D1117),
            panel: ThemeColor(0x0D1117),
            textBackground: ThemeColor(0x0D1117),
            chrome: ThemeColor(0x010409, alpha: 0.55),
            sidebar: ThemeColor(0x010409, alpha: 0.6),
            sidebarRowHighlight: ThemeColor(0x6E7681, alpha: 0.15),
            cardStroke: ThemeColor(0x21262D),
            formSection: ThemeColor(0x161B22),
            composerFill: ThemeColor(0x161B22),
            composerContextFill: ThemeColor(0x21262D),
            composerStroke: ThemeColor(0x30363D),
            composerShadow: .ink(white: false, alpha: 0.3),
            toastBackground: ThemeColor(0x161B22),
            toastStroke: ThemeColor(0x30363D),
            updatePreview: ThemeColor(0x161B22)
        ),
        content: ThemeContentColors(
            surface: ThemeColor(0x0D1117),
            layoutBackground: ThemeColor(0x010409),
            text: ThemeColor(0xE6EDF3),
            secondaryText: ThemeColor(0x7D8590),
            tertiaryText: ThemeColor(0x6E7681),
            disabledText: ThemeColor(0x484F58),
            border: ThemeColor(0x21262D),
            strongBorder: ThemeColor(0x30363D),
            alertBorder: ThemeColor(0x30363D),
            detailRule: ThemeColor(0x30363D),
            divider: ThemeColor(0xE6EDF3, alpha: 0.08),
            primary: ThemeColor(0x1F6FEB),
            primaryHover: ThemeColor(0x388BFD),
            primaryActive: ThemeColor(0x1158C7),
            primaryBackground: ThemeColor(0x121D2F),
            primaryText: .gray(0xFF),
            controlBackground: ThemeColor(0x21262D),
            controlHover: ThemeColor(0x30363D),
            controlActive: ThemeColor(0x484F58),
            userBubble: ThemeColor(0x161B22),
            keywordChip: ThemeColor(0x6E7681, alpha: 0.4),
            inlineCodeBorder: ThemeColor(0xE6EDF3, alpha: 0.04),
            codeHeader: ThemeColor(0xE6EDF3, alpha: 0.03),
            tableBorder: ThemeColor(0x30363D),
            tableHeader: ThemeColor(0x161B22),
            mediaPlaceholder: ThemeColor(0x161B22),
            mediaPlaceholderStroke: ThemeColor(0x30363D),
            richTrack: ThemeColor(0x010409),
            richSelected: ThemeColor(0x21262D)
        ),
        status: ThemeStatusColors(
            focusRing: ThemeColor(0x1F6FEB, alpha: 0.7),
            link: ThemeColor(0x2F81F7),
            linkHover: ThemeColor(0x58A6FF),
            success: ThemeColor(0x3FB950),
            warning: ThemeColor(0xD29922),
            error: ThemeColor(0xF85149),
            errorActive: ThemeColor(0xFF7B72),
            errorBackground: ThemeColor(0x25171C),
            purple: ThemeColor(0xBC8CFF),
            confirmation: ThemeColor(0x3FB950),
            fast: ThemeColor(0xE3B341),
            caution: ThemeColor(0xDB6D28),
            traceSuccess: ThemeColor(0x3FB950),
            traceWarning: ThemeColor(0xD29922),
            traceTool: ThemeColor(0x58A6FF),
            traceRefusal: ThemeColor(0xDB6D28),
            traceError: ThemeColor(0xF85149)
        ),
        notch: .standard,
        notification: ThemeNotificationColors(
            surface: ThemeColor(0x0D1117),
            card: ThemeColor(0x161B22),
            primaryText: ThemeColor(0xE6EDF3),
            secondaryText: ThemeColor(0x7D8590),
            tertiaryText: ThemeColor(0x6E7681)
        ),
        git: ThemeGitColors.standard(
            added: ThemeColor(0x3FB950), untracked: ThemeColor(0x3FB950),
            modified: ThemeColor(0xD29922), deleted: ThemeColor(0xF85149)
        ),
        terminal: ThemeTerminalColors(
            foreground: ThemeColor(0xE6EDF3),
            selection: ThemeColor(0x264F78),
            ansi: [
                ThemeColor(0x484F58), ThemeColor(0xFF7B72), ThemeColor(0x3FB950), ThemeColor(0xD29922),
                ThemeColor(0x58A6FF), ThemeColor(0xBC8CFF), ThemeColor(0x39C5CF), ThemeColor(0xB1BAC4),
                ThemeColor(0x6E7681), ThemeColor(0xFFA198), ThemeColor(0x56D364), ThemeColor(0xE3B341),
                ThemeColor(0x79C0FF), ThemeColor(0xD2A8FF), ThemeColor(0x56D4DD), ThemeColor(0xFFFFFF),
            ]
        ),
        decor: ThemeDecorColors.standard(
            pluginHeroGradient: [ThemeColor(0x121D2F), ThemeColor(0x0D1117)]
        ),
        base16: ThemeBase16(
            base00: ThemeColor(0x0D1117),
            base01: ThemeColor(0x161B22),
            base02: ThemeColor(0x30363D),
            base03: ThemeColor(0x8B949E),
            base04: ThemeColor(0xB1BAC4),
            base05: ThemeColor(0xE6EDF3),
            base06: ThemeColor(0xE6EDF3),
            base07: ThemeColor(0xE6EDF3),
            base08: ThemeColor(0xFF7B72),
            base09: ThemeColor(0xFFA657),
            base0A: ThemeColor(0xE3B341),
            base0B: ThemeColor(0x7EE787),
            base0C: ThemeColor(0x56D4DD),
            base0D: ThemeColor(0x79C0FF),
            base0E: ThemeColor(0xD2A8FF),
            base0F: ThemeColor(0xFFA198)
        ),
        chart: [
            ThemeColor(0x58A6FF), ThemeColor(0x3FB950), ThemeColor(0xD29922), ThemeColor(0xF85149),
            ThemeColor(0xBC8CFF), ThemeColor(0xDB61A2), ThemeColor(0x39C5CF),
        ]
    )
}
