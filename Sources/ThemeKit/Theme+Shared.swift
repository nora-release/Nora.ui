extension ThemeNotchColors {
    /// The notch is always dark, in either appearance.
    static let standard = ThemeNotchColors(
        background: ThemeColor(0x000000),
        foreground: ThemeColor(0xFFFFFF),
        surfaceTop: ThemeColor(0x1F212E),
        surfaceBottom: ThemeColor(0x0A0D14),
        runningCard: ThemeColor(0x3D3614),
        completedCard: ThemeColor(0x123D1F),
        failedCard: ThemeColor(0x421414),
        taskRunning: ThemeColor(0x1F1F1F),
        taskWaiting: ThemeColor(0x222222),
        taskCompleted: ThemeColor(0x25D083),
        taskFailed: ThemeColor(0x421515),
        taskCancelled: ThemeColor(0x463619),
        computerUse: ThemeColor(0xF2A23D),
        computerUseCard: ThemeColor(0x2B2620),
        startedCard: ThemeColor(0x1D1F22),
        listCard: ThemeColor(0x1D1D1F)
    )
}

extension ThemeGitColors {
    /// A theme's change colours, with the authors' colours every theme shares.
    static func standard(added: ThemeColor, untracked: ThemeColor, modified: ThemeColor, deleted: ThemeColor) -> ThemeGitColors {
        ThemeGitColors(
            added: added,
            untracked: untracked,
            modified: modified,
            deleted: deleted,
            authors: [
                ThemeColor(0x536C87), ThemeColor(0x48676D), ThemeColor(0x476755), ThemeColor(0x6D5A7A),
                ThemeColor(0x7A5F52),
            ]
        )
    }
}

extension ThemeDecorColors {
    /// The decorations every theme shares, with the theme's own background for a plugin's header.
    static func standard(pluginHeroGradient: [ThemeColor]) -> ThemeDecorColors {
        ThemeDecorColors(
            aiGradient: [ThemeColor(0x6699FF), ThemeColor(0x9966FF), ThemeColor(0xCC66E6)],
            pluginHeroGradient: pluginHeroGradient,
            shareGradient: [ThemeColor(0xDBE6FA), ThemeColor(0xF2E0F2)],
            soundCopy: [ThemeColor(0xFEC748), ThemeColor(0xF67700), ThemeColor(0xF564F0)],
            soundTaskComplete: [ThemeColor(0x45DC3D), ThemeColor(0x44AD10)],
            soundTaskCreated: [ThemeColor(0x04CDFF), ThemeColor(0x2900F6), ThemeColor(0x3F004E)],
            soundPermission: [ThemeColor(0x34D399), ThemeColor(0x059669)],
            soundSchedule: [ThemeColor(0x60A5FA), ThemeColor(0x7C3AED)],
            soundError: [ThemeColor(0x393939), ThemeColor(0x535353), ThemeColor(0x000000)],
            labelBlue: ThemeColor(0x3B82F6),
            labelGreen: ThemeColor(0x22A55B),
            labelOrange: ThemeColor(0xF08C2E),
            labelRed: ThemeColor(0xE5484D),
            labelPurple: ThemeColor(0x8E5CD9),
            labelPink: ThemeColor(0xE2559C),
            labelTeal: ThemeColor(0x14A3A3),
            labelYellow: ThemeColor(0xD6A616),
            avatar: [
                ThemeColor(0x383838), ThemeColor(0x7858F9), ThemeColor(0xF8F7BF), ThemeColor(0xFFDD1F),
                ThemeColor(0xF88C13),
            ]
        )
    }
}
