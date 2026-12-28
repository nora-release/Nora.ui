import CoreGraphics

public extension Theme {
    /// Anthony Fu's Vitesse (vitesse-light and vitesse-dark): warm ink on white or near-black, deep
    /// green for what leads, and Vitesse's own colours for code and the terminal.
    static let vitesse = Theme(
        id: "vitesse", name: "Vitesse", light: .vitesseLight, dark: .vitesseDark,
        code: ThemeCodeThemes(light: "vitesse-light", dark: "vitesse-dark")
    )
}

extension ThemePalette {
    static let vitesseLight = ThemePalette(
        ink: ThemeInkColors(ink: ThemeColor(0x393A34), white: ThemeColor(0xFFFFFF), black: ThemeColor(0x000000)),
        label: ThemeLabelColors(
            primary: ThemeColor(0x393A34),
            secondary: ThemeColor(0x393A34, alpha: 0.565),
            tertiary: ThemeColor(0x393A34, alpha: 0.314),
            quaternary: ThemeColor(0x393A34, alpha: 0.094),
            placeholder: ThemeColor(0x393A34, alpha: 0.565),
            separator: .ink(white: false, alpha: 0.06)
        ),
        accent: ThemeAccentColors(accent: ThemeColor(0x1C6B48), selection: ThemeColor(0x1C6B48), onAccent: ThemeColor(0xFFFFFF)),
        hue: ThemeHueColors(
            red: ThemeColor(0xAB5959), orange: ThemeColor(0xA65E2B), yellow: ThemeColor(0xBDA437),
            green: ThemeColor(0x1E754F), mint: ThemeColor(0x59873A), teal: ThemeColor(0x2F798A),
            cyan: ThemeColor(0x2993A3), blue: ThemeColor(0x296AA3), indigo: ThemeColor(0x6D5BB0),
            purple: ThemeColor(0x9F6DA3), pink: ThemeColor(0xA13865), brown: ThemeColor(0xB07D48),
            gray: ThemeColor(0x6A737D),
            volcano: ThemeColor(0xB0573A), gold: ThemeColor(0xB58A2E), lime: ThemeColor(0x7A8F2C),
            geekblue: ThemeColor(0x4A5DB0), magenta: ThemeColor(0xA3467F)
        ),
        window: ThemeWindowColors(
            background: .gray(0xFF),
            panel: .gray(0xFF),
            textBackground: .gray(0xFF),
            chrome: .gray(0xF7, alpha: 0.55),
            sidebar: .gray(0xF7, alpha: 0.6),
            sidebarRowHighlight: ThemeColor(0x393A34, alpha: 0.06),
            cardStroke: .gray(0xF0),
            formSection: .gray(0xF7),
            composerFill: .gray(0xFF),
            composerContextFill: .gray(0xF7),
            composerStroke: ThemeColor(0x393A34, alpha: 0.10),
            composerShadow: .ink(white: false, alpha: 0.07),
            toastBackground: .gray(0xFF),
            toastStroke: .ink(white: false, alpha: 0.05),
            updatePreview: .gray(0xF7)
        ),
        content: ThemeContentColors(
            surface: .gray(0xFF),
            layoutBackground: .gray(0xF7),
            text: ThemeColor(0x393A34),
            secondaryText: ThemeColor(0x6A737D),
            tertiaryText: .gray(0x99),
            disabledText: ThemeColor(0xC4C4C0),
            border: .gray(0xF0),
            strongBorder: ThemeColor(0xE1E4E8),
            alertBorder: .ink(white: false, alpha: 17.0 / 255.0),
            detailRule: ThemeColor(0xE1E4E8),
            divider: .ink(white: false, alpha: 0.06),
            primary: ThemeColor(0x1C6B48),
            primaryHover: ThemeColor(0x1E754F),
            primaryActive: ThemeColor(0x155238),
            primaryBackground: .gray(0xF7),
            primaryText: .gray(0xFF),
            controlBackground: ThemeColor(0x393A34, alpha: 0.03),
            controlHover: ThemeColor(0x393A34, alpha: 0.06),
            controlActive: ThemeColor(0x393A34, alpha: 0.12),
            userBubble: ThemeColor(0x393A34, alpha: 0.04),
            keywordChip: ThemeColor(0x393A34, alpha: 0.06),
            inlineCodeBorder: .ink(white: false, alpha: 0.015),
            codeHeader: .ink(white: false, alpha: 0.015),
            tableBorder: .ink(white: false, alpha: 17.0 / 255.0),
            tableHeader: .ink(white: false, alpha: 0.015),
            mediaPlaceholder: .gray(0xF7),
            mediaPlaceholderStroke: ThemeColor(0xE1E4E8),
            richTrack: .gray(0xF7),
            richSelected: .gray(0xFF)
        ),
        status: ThemeStatusColors(
            focusRing: ThemeColor(0x1C6B48, alpha: 0.6),
            link: ThemeColor(0x1C6B48),
            linkHover: ThemeColor(0x1E754F),
            success: ThemeColor(0x1E754F),
            warning: ThemeColor(0xA65E2B),
            error: ThemeColor(0xAB5959),
            errorActive: ThemeColor(0x8F4545),
            errorBackground: ThemeColor(0xFBF2F2),
            purple: ThemeColor(0x9F6DA3),
            confirmation: ThemeColor(0x1E754F),
            fast: ThemeColor(0xBDA437),
            caution: ThemeColor(0xA65E2B),
            traceSuccess: ThemeColor(0x1E754F),
            traceWarning: ThemeColor(0xBDA437),
            traceTool: ThemeColor(0x296AA3),
            traceRefusal: ThemeColor(0xA65E2B),
            traceError: ThemeColor(0xAB5959)
        ),
        notch: .standard,
        notification: ThemeNotificationColors(
            surface: .gray(0xF7),
            card: .gray(0xFF),
            primaryText: ThemeColor(0x393A34),
            secondaryText: ThemeColor(0x6A737D),
            tertiaryText: .gray(0x99)
        ),
        git: ThemeGitColors.standard(
            added: ThemeColor(0x1E754F), untracked: ThemeColor(0x2993A3),
            modified: ThemeColor(0x296AA3), deleted: ThemeColor(0xAB5959)
        ),
        terminal: ThemeTerminalColors(
            foreground: ThemeColor(0x393A34),
            selection: .gray(0xE9),
            ansi: [
                ThemeColor(0x121212), ThemeColor(0xAB5959), ThemeColor(0x1E754F), ThemeColor(0xBDA437),
                ThemeColor(0x296AA3), ThemeColor(0xA13865), ThemeColor(0x2993A3), ThemeColor(0xDBD7CA),
                ThemeColor(0xAAAAAA), ThemeColor(0xAB5959), ThemeColor(0x1E754F), ThemeColor(0xBDA437),
                ThemeColor(0x296AA3), ThemeColor(0xA13865), ThemeColor(0x2993A3), ThemeColor(0xDDDDDD),
            ]
        ),
        decor: ThemeDecorColors.standard(
            pluginHeroGradient: [ThemeColor(0xF1F5F2), .gray(0xF7)]
        ),
        base16: ThemeBase16(
            base00: ThemeColor(0xFFFFFF),
            base01: ThemeColor(0xF1F5F2),
            base02: ThemeColor(0xCBD8CE),
            base03: ThemeColor(0xA0ADA0),
            base04: ThemeColor(0x77786F),
            base05: ThemeColor(0x393A34),
            base06: ThemeColor(0x393A34),
            base07: ThemeColor(0x393A34),
            base08: ThemeColor(0xB56959),
            base09: ThemeColor(0xA65E2B),
            base0A: ThemeColor(0xA8862E),
            base0B: ThemeColor(0x1E754F),
            base0C: ThemeColor(0x65A38F),
            base0D: ThemeColor(0x2E6EAC),
            base0E: ThemeColor(0x9F6DA3),
            base0F: ThemeColor(0xAB5959)
        ),
        chart: [
            ThemeColor(0x2E6EAC), ThemeColor(0x1E754F), ThemeColor(0xA8862E), ThemeColor(0xA13865),
            ThemeColor(0x6D5BB0), ThemeColor(0x2F8A89), ThemeColor(0xB5542C),
        ]
    )

    static let vitesseDark = ThemePalette(
        ink: ThemeInkColors(ink: ThemeColor(0xDEDCD5), white: ThemeColor(0xFFFFFF), black: ThemeColor(0x000000)),
        label: ThemeLabelColors(
            primary: ThemeColor(0xDBD7CA, alpha: 0.933),
            secondary: ThemeColor(0xDEDCD5, alpha: 0.565),
            tertiary: ThemeColor(0xDEDCD5, alpha: 0.314),
            quaternary: ThemeColor(0xDEDCD5, alpha: 0.094),
            placeholder: ThemeColor(0xDEDCD5, alpha: 0.565),
            separator: .ink(white: true, alpha: 0.05)
        ),
        accent: ThemeAccentColors(accent: ThemeColor(0x4D9375), selection: ThemeColor(0x4D9375), onAccent: ThemeColor(0xFFFFFF)),
        hue: ThemeHueColors(
            red: ThemeColor(0xCB7676), orange: ThemeColor(0xD4976C), yellow: ThemeColor(0xE6CC77),
            green: ThemeColor(0x4D9375), mint: ThemeColor(0x80A665), teal: ThemeColor(0x4C9A91),
            cyan: ThemeColor(0x5EAAB5), blue: ThemeColor(0x6394BF), indigo: ThemeColor(0x9D8BE0),
            purple: ThemeColor(0xA988B0), pink: ThemeColor(0xD9739F), brown: ThemeColor(0xBD976A),
            gray: ThemeColor(0x959DA5),
            volcano: ThemeColor(0xD98468), gold: ThemeColor(0xD9B060), lime: ThemeColor(0xB0C26A),
            geekblue: ThemeColor(0x8596D9), magenta: ThemeColor(0xC97AB4)
        ),
        window: ThemeWindowColors(
            background: .gray(0x12),
            panel: .gray(0x12),
            textBackground: .gray(0x12),
            chrome: .gray(0x18, alpha: 0.55),
            sidebar: .gray(0x18, alpha: 0.6),
            sidebarRowHighlight: ThemeColor(0xDEDCD5, alpha: 0.06),
            cardStroke: .gray(0x23),
            formSection: .gray(0x18),
            composerFill: .gray(0x18),
            composerContextFill: .gray(0x1E),
            composerStroke: ThemeColor(0xDEDCD5, alpha: 0.06),
            composerShadow: .ink(white: false, alpha: 0.25),
            toastBackground: .gray(0x18),
            toastStroke: .ink(white: true, alpha: 0.08),
            updatePreview: .gray(0x18)
        ),
        content: ThemeContentColors(
            surface: .gray(0x12),
            layoutBackground: .gray(0x0E),
            text: ThemeColor(0xDBD7CA),
            secondaryText: ThemeColor(0x959DA5),
            tertiaryText: .gray(0x66),
            disabledText: .gray(0x4A),
            border: .gray(0x22),
            strongBorder: ThemeColor(0x2F363D),
            alertBorder: .ink(white: true, alpha: 13.0 / 242.0),
            detailRule: ThemeColor(0x2F363D),
            divider: .ink(white: true, alpha: 0.054),
            primary: ThemeColor(0x4D9375),
            primaryHover: ThemeColor(0x5DA994),
            primaryActive: ThemeColor(0x3F7B61),
            primaryBackground: .gray(0x18),
            primaryText: .gray(0x12),
            controlBackground: ThemeColor(0xDEDCD5, alpha: 0.06),
            controlHover: ThemeColor(0xDEDCD5, alpha: 0.10),
            controlActive: ThemeColor(0xDEDCD5, alpha: 0.16),
            userBubble: ThemeColor(0xDEDCD5, alpha: 0.06),
            keywordChip: ThemeColor(0xDEDCD5, alpha: 0.10),
            inlineCodeBorder: .ink(white: true, alpha: 0.02),
            codeHeader: .ink(white: true, alpha: 0.02),
            tableBorder: .ink(white: true, alpha: 13.0 / 242.0),
            tableHeader: .ink(white: true, alpha: 0.02),
            mediaPlaceholder: .gray(0x18),
            mediaPlaceholderStroke: ThemeColor(0x2F363D),
            richTrack: .gray(0x0E),
            richSelected: .gray(0x22)
        ),
        status: ThemeStatusColors(
            focusRing: ThemeColor(0x4D9375, alpha: 0.6),
            link: ThemeColor(0x4D9375),
            linkHover: ThemeColor(0x5DA994),
            success: ThemeColor(0x4D9375),
            warning: ThemeColor(0xD4976C),
            error: ThemeColor(0xCB7676),
            errorActive: ThemeColor(0xE08A8A),
            errorBackground: ThemeColor(0x2A1717),
            purple: ThemeColor(0xA988B0),
            confirmation: ThemeColor(0x4D9375),
            fast: ThemeColor(0xE6CC77),
            caution: ThemeColor(0xD4976C),
            traceSuccess: ThemeColor(0x4D9375),
            traceWarning: ThemeColor(0xE6CC77),
            traceTool: ThemeColor(0x6394BF),
            traceRefusal: ThemeColor(0xD4976C),
            traceError: ThemeColor(0xCB7676)
        ),
        notch: .standard,
        notification: ThemeNotificationColors(
            surface: .gray(0x12),
            card: .gray(0x18),
            primaryText: ThemeColor(0xDBD7CA),
            secondaryText: ThemeColor(0x959DA5),
            tertiaryText: .gray(0x66)
        ),
        git: ThemeGitColors.standard(
            added: ThemeColor(0x4D9375), untracked: ThemeColor(0x5EAAB5),
            modified: ThemeColor(0x6394BF), deleted: ThemeColor(0xCB7676)
        ),
        terminal: ThemeTerminalColors(
            foreground: ThemeColor(0xDBD7CA),
            selection: .gray(0x25),
            ansi: [
                ThemeColor(0x393A34), ThemeColor(0xCB7676), ThemeColor(0x4D9375), ThemeColor(0xE6CC77),
                ThemeColor(0x6394BF), ThemeColor(0xD9739F), ThemeColor(0x5EAAB5), ThemeColor(0xDBD7CA),
                ThemeColor(0x777777), ThemeColor(0xCB7676), ThemeColor(0x4D9375), ThemeColor(0xE6CC77),
                ThemeColor(0x6394BF), ThemeColor(0xD9739F), ThemeColor(0x5EAAB5), ThemeColor(0xFFFFFF),
            ]
        ),
        decor: ThemeDecorColors.standard(
            pluginHeroGradient: [ThemeColor(0x1B211D), .gray(0x12)]
        ),
        base16: ThemeBase16(
            base00: ThemeColor(0x121212),
            base01: ThemeColor(0x1B211D),
            base02: ThemeColor(0x48574D),
            base03: ThemeColor(0x758575),
            base04: ThemeColor(0xA6A69D),
            base05: ThemeColor(0xDBD7CA),
            base06: ThemeColor(0xDBD7CA),
            base07: ThemeColor(0xDBD7CA),
            base08: ThemeColor(0xC98A7D),
            base09: ThemeColor(0xC99076),
            base0A: ThemeColor(0xD8B566),
            base0B: ThemeColor(0x4D9375),
            base0C: ThemeColor(0x80B5A4),
            base0D: ThemeColor(0x6394BF),
            base0E: ThemeColor(0xA988B0),
            base0F: ThemeColor(0xCB7676)
        ),
        chart: [
            ThemeColor(0x6394BF), ThemeColor(0x4D9375), ThemeColor(0xD8B566), ThemeColor(0xD9739F),
            ThemeColor(0x9D8BE0), ThemeColor(0x5DA9A7), ThemeColor(0xE08A5F),
        ]
    )
}
