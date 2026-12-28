public extension Theme {
    /// Gabriel Moreno's Vercel (vscode-vercel), after Vercel's Geist: black on white or white on
    /// black, a monochrome accent, Geist blue only for links, and the theme's code colours.
    static let vercel = Theme(
        id: "vercel", name: "Vercel", light: .vercelLight, dark: .vercelDark,
        code: ThemeCodeThemes(light: "vercel-light", dark: "vercel-dark")
    )
}

extension ThemePalette {
    static let vercelLight = ThemePalette(
        ink: ThemeInkColors(ink: ThemeColor(0x171717), white: ThemeColor(0xFFFFFF), black: ThemeColor(0x000000)),
        label: ThemeLabelColors(
            primary: ThemeColor(0x171717),
            secondary: ThemeColor(0x666666),
            tertiary: ThemeColor(0x8F8F8F),
            quaternary: ThemeColor(0x171717, alpha: 0.094),
            placeholder: ThemeColor(0x8F8F8F),
            separator: ThemeColor(0xEBEBEB)
        ),
        accent: ThemeAccentColors(accent: ThemeColor(0x171717), selection: ThemeColor(0x171717), onAccent: ThemeColor(0xFFFFFF)),
        hue: ThemeHueColors(
            red: ThemeColor(0xC62128), orange: ThemeColor(0xAA4D00), yellow: ThemeColor(0x9E5200),
            green: ThemeColor(0x397C3B), mint: ThemeColor(0x3F8F46), teal: ThemeColor(0x027D70),
            cyan: ThemeColor(0x0A7EA4), blue: ThemeColor(0x005EE9), indigo: ThemeColor(0x4F46E5),
            purple: ThemeColor(0x7200C4), pink: ThemeColor(0xB32C62), brown: ThemeColor(0x8A5A2B),
            gray: ThemeColor(0x666666),
            volcano: ThemeColor(0xB83A14), gold: ThemeColor(0xA86F00), lime: ThemeColor(0x5C8A00),
            geekblue: ThemeColor(0x2D45C8), magenta: ThemeColor(0xA3237F)
        ),
        window: ThemeWindowColors(
            background: .gray(0xFF),
            panel: .gray(0xFF),
            textBackground: .gray(0xFF),
            chrome: .gray(0xFA, alpha: 0.55),
            sidebar: .gray(0xFA, alpha: 0.6),
            sidebarRowHighlight: .ink(white: false, alpha: 0.06),
            cardStroke: .gray(0xEB),
            formSection: .gray(0xFA),
            composerFill: .gray(0xFF),
            composerContextFill: .gray(0xFA),
            composerStroke: .gray(0xEB),
            composerShadow: .ink(white: false, alpha: 0.06),
            toastBackground: .gray(0xFF),
            toastStroke: .gray(0xEB),
            updatePreview: .gray(0xFA)
        ),
        content: ThemeContentColors(
            surface: .gray(0xFF),
            layoutBackground: .gray(0xFA),
            text: ThemeColor(0x171717),
            secondaryText: ThemeColor(0x666666),
            tertiaryText: ThemeColor(0x8F8F8F),
            disabledText: .gray(0xC7),
            border: .gray(0xEB),
            strongBorder: .gray(0xCC),
            alertBorder: .gray(0xEB),
            detailRule: .gray(0xEB),
            divider: .gray(0xEB),
            primary: ThemeColor(0x171717),
            primaryHover: ThemeColor(0x383838),
            primaryActive: ThemeColor(0x000000),
            primaryBackground: .gray(0xF2),
            primaryText: .gray(0xFF),
            controlBackground: .gray(0xFA),
            controlHover: .gray(0xF2),
            controlActive: .gray(0xEB),
            userBubble: .gray(0xF2),
            keywordChip: .ink(white: false, alpha: 0.06),
            inlineCodeBorder: .ink(white: false, alpha: 0.04),
            codeHeader: .ink(white: false, alpha: 0.02),
            tableBorder: .gray(0xEB),
            tableHeader: .gray(0xFA),
            mediaPlaceholder: .gray(0xFA),
            mediaPlaceholderStroke: .gray(0xEB),
            richTrack: .gray(0xF2),
            richSelected: .gray(0xFF)
        ),
        status: ThemeStatusColors(
            focusRing: ThemeColor(0x171717, alpha: 0.5),
            link: ThemeColor(0x005EE9),
            linkHover: ThemeColor(0x0050C8),
            success: ThemeColor(0x397C3B),
            warning: ThemeColor(0xAA4D00),
            error: ThemeColor(0xC62128),
            errorActive: ThemeColor(0xA01A20),
            errorBackground: ThemeColor(0xFFEBEC),
            purple: ThemeColor(0x7200C4),
            confirmation: ThemeColor(0x397C3B),
            fast: ThemeColor(0xF5A300),
            caution: ThemeColor(0xAA4D00),
            traceSuccess: ThemeColor(0x397C3B),
            traceWarning: ThemeColor(0x9E5200),
            traceTool: ThemeColor(0x005EE9),
            traceRefusal: ThemeColor(0xAA4D00),
            traceError: ThemeColor(0xC62128)
        ),
        notch: .standard,
        notification: ThemeNotificationColors(
            surface: .gray(0xFA),
            card: .gray(0xFF),
            primaryText: ThemeColor(0x171717),
            secondaryText: ThemeColor(0x666666),
            tertiaryText: ThemeColor(0x8F8F8F)
        ),
        git: ThemeGitColors.standard(
            added: ThemeColor(0x397C3B), untracked: ThemeColor(0x397C3B),
            modified: ThemeColor(0x9E5200), deleted: ThemeColor(0xC62128)
        ),
        terminal: ThemeTerminalColors(
            foreground: ThemeColor(0x171717),
            selection: .gray(0xCC),
            ansi: [
                ThemeColor(0x171717), ThemeColor(0xC62128), ThemeColor(0x397C3B), ThemeColor(0x9E5200),
                ThemeColor(0x005EE9), ThemeColor(0x7200C4), ThemeColor(0x027D70), ThemeColor(0xCCCCCC),
                ThemeColor(0x666666), ThemeColor(0xC62128), ThemeColor(0x397C3B), ThemeColor(0x9E5200),
                ThemeColor(0x005EE9), ThemeColor(0x7200C4), ThemeColor(0x027D70), ThemeColor(0xFAFAFA),
            ]
        ),
        decor: ThemeDecorColors.standard(
            pluginHeroGradient: [.gray(0xF2), .gray(0xFA)]
        ),
        base16: ThemeBase16(
            base00: ThemeColor(0xFFFFFF),
            base01: ThemeColor(0xFAFAFA),
            base02: ThemeColor(0xEBEBEB),
            base03: ThemeColor(0x8F8F8F),
            base04: ThemeColor(0x666666),
            base05: ThemeColor(0x171717),
            base06: ThemeColor(0x171717),
            base07: ThemeColor(0x171717),
            base08: ThemeColor(0xC62128),
            base09: ThemeColor(0xAA4D00),
            base0A: ThemeColor(0x9E5200),
            base0B: ThemeColor(0x397C3B),
            base0C: ThemeColor(0x027D70),
            base0D: ThemeColor(0x005EE9),
            base0E: ThemeColor(0x7200C4),
            base0F: ThemeColor(0xB32C62)
        ),
        chart: [
            ThemeColor(0x005EE9), ThemeColor(0x397C3B), ThemeColor(0x9E5200), ThemeColor(0xB32C62),
            ThemeColor(0x7200C4), ThemeColor(0x027D70), ThemeColor(0xC62128),
        ]
    )

    static let vercelDark = ThemePalette(
        ink: ThemeInkColors(ink: ThemeColor(0xEDEDED), white: ThemeColor(0xFFFFFF), black: ThemeColor(0x000000)),
        label: ThemeLabelColors(
            primary: ThemeColor(0xEDEDED),
            secondary: ThemeColor(0xA1A1A1),
            tertiary: ThemeColor(0x878787),
            quaternary: ThemeColor(0xEDEDED, alpha: 0.094),
            placeholder: ThemeColor(0x878787),
            separator: .gray(0x24)
        ),
        accent: ThemeAccentColors(accent: ThemeColor(0xEDEDED), selection: ThemeColor(0xEDEDED), onAccent: ThemeColor(0x0A0A0A)),
        hue: ThemeHueColors(
            red: ThemeColor(0xF56464), orange: ThemeColor(0xFF990A), yellow: ThemeColor(0xF5B800),
            green: ThemeColor(0x58C760), mint: ThemeColor(0x6CD47A), teal: ThemeColor(0x14CBB7),
            cyan: ThemeColor(0x3FC5D9), blue: ThemeColor(0x62A6FF), indigo: ThemeColor(0x8F8CFF),
            purple: ThemeColor(0xB675F1), pink: ThemeColor(0xF05B8D), brown: ThemeColor(0xC8996A),
            gray: ThemeColor(0x878787),
            volcano: ThemeColor(0xFF7A45), gold: ThemeColor(0xFFC53D), lime: ThemeColor(0xA0D911),
            geekblue: ThemeColor(0x7C8CFF), magenta: ThemeColor(0xF25FC4)
        ),
        window: ThemeWindowColors(
            background: .gray(0x0A),
            panel: .gray(0x0A),
            textBackground: .gray(0x0A),
            chrome: .gray(0x00, alpha: 0.55),
            sidebar: .gray(0x00, alpha: 0.6),
            sidebarRowHighlight: .ink(white: true, alpha: 0.08),
            cardStroke: .gray(0x24),
            formSection: .gray(0x11),
            composerFill: .gray(0x11),
            composerContextFill: .gray(0x1A),
            composerStroke: .gray(0x2E),
            composerShadow: .ink(white: false, alpha: 0.3),
            toastBackground: .gray(0x11),
            toastStroke: .gray(0x2E),
            updatePreview: .gray(0x11)
        ),
        content: ThemeContentColors(
            surface: .gray(0x0A),
            layoutBackground: .gray(0x00),
            text: ThemeColor(0xEDEDED),
            secondaryText: ThemeColor(0xA1A1A1),
            tertiaryText: ThemeColor(0x878787),
            disabledText: .gray(0x45),
            border: .gray(0x24),
            strongBorder: .gray(0x33),
            alertBorder: .gray(0x24),
            detailRule: .gray(0x2E),
            divider: .gray(0x24),
            primary: ThemeColor(0xEDEDED),
            primaryHover: .gray(0xD4),
            primaryActive: .gray(0xFF),
            primaryBackground: .gray(0x1A),
            primaryText: .gray(0x0A),
            controlBackground: .gray(0x1A),
            controlHover: .gray(0x24),
            controlActive: .gray(0x33),
            userBubble: .gray(0x1A),
            keywordChip: .ink(white: true, alpha: 0.10),
            inlineCodeBorder: .ink(white: true, alpha: 0.04),
            codeHeader: .ink(white: true, alpha: 0.03),
            tableBorder: .gray(0x24),
            tableHeader: .gray(0x11),
            mediaPlaceholder: .gray(0x11),
            mediaPlaceholderStroke: .gray(0x2E),
            richTrack: .gray(0x00),
            richSelected: .gray(0x24)
        ),
        status: ThemeStatusColors(
            focusRing: ThemeColor(0xEDEDED, alpha: 0.5),
            link: ThemeColor(0x62A6FF),
            linkHover: ThemeColor(0x8FBFFF),
            success: ThemeColor(0x58C760),
            warning: ThemeColor(0xFF990A),
            error: ThemeColor(0xF56464),
            errorActive: ThemeColor(0xFF8585),
            errorBackground: ThemeColor(0x2A1314),
            purple: ThemeColor(0xB675F1),
            confirmation: ThemeColor(0x58C760),
            fast: ThemeColor(0xF5B800),
            caution: ThemeColor(0xFF990A),
            traceSuccess: ThemeColor(0x58C760),
            traceWarning: ThemeColor(0xF99902),
            traceTool: ThemeColor(0x62A6FF),
            traceRefusal: ThemeColor(0xFF990A),
            traceError: ThemeColor(0xF56464)
        ),
        notch: .standard,
        notification: ThemeNotificationColors(
            surface: .gray(0x0A),
            card: .gray(0x11),
            primaryText: ThemeColor(0xEDEDED),
            secondaryText: ThemeColor(0xA1A1A1),
            tertiaryText: ThemeColor(0x878787)
        ),
        git: ThemeGitColors.standard(
            added: ThemeColor(0x58C760), untracked: ThemeColor(0x58C760),
            modified: ThemeColor(0xF99902), deleted: ThemeColor(0xF56464)
        ),
        terminal: ThemeTerminalColors(
            foreground: ThemeColor(0xEDEDED),
            selection: .gray(0x33),
            ansi: [
                ThemeColor(0x000000), ThemeColor(0xF56464), ThemeColor(0x58C760), ThemeColor(0xF99902),
                ThemeColor(0x62A6FF), ThemeColor(0xB675F1), ThemeColor(0x14CBB7), ThemeColor(0xA1A1A1),
                ThemeColor(0x676767), ThemeColor(0xF56464), ThemeColor(0x58C760), ThemeColor(0xF99902),
                ThemeColor(0x62A6FF), ThemeColor(0xB675F1), ThemeColor(0x14CBB7), ThemeColor(0xEDEDED),
            ]
        ),
        decor: ThemeDecorColors.standard(
            pluginHeroGradient: [.gray(0x1A), .gray(0x0A)]
        ),
        base16: ThemeBase16(
            base00: ThemeColor(0x0A0A0A),
            base01: ThemeColor(0x1A1A1A),
            base02: ThemeColor(0x333333),
            base03: ThemeColor(0x878787),
            base04: ThemeColor(0xA1A1A1),
            base05: ThemeColor(0xEDEDED),
            base06: ThemeColor(0xEDEDED),
            base07: ThemeColor(0xEDEDED),
            base08: ThemeColor(0xF56464),
            base09: ThemeColor(0xFF990A),
            base0A: ThemeColor(0xF99902),
            base0B: ThemeColor(0x58C760),
            base0C: ThemeColor(0x14CBB7),
            base0D: ThemeColor(0x62A6FF),
            base0E: ThemeColor(0xB675F1),
            base0F: ThemeColor(0xF05B8D)
        ),
        chart: [
            ThemeColor(0x62A6FF), ThemeColor(0x58C760), ThemeColor(0xF99902), ThemeColor(0xF05B8D),
            ThemeColor(0xB675F1), ThemeColor(0x14CBB7), ThemeColor(0xF56464),
        ]
    )
}
