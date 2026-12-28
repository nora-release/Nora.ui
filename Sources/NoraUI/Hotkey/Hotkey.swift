import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Hotkey (MIT, see LICENSE).

public enum HotkeyVariant: String, CaseIterable, Sendable {
    case filled, outlined, borderless
}

/// A keyboard shortcut, or a mouse button, drawn as key caps: `Hotkey("mod+k")`.
public struct Hotkey: View {
    private let keys: String
    private let variant: HotkeyVariant
    private let compact: Bool
    private let inverseTheme: Bool
    private let isApple: Bool
    private var ink: Color?

    @Environment(\.colorScheme) private var colorScheme

    /// - Parameters:
    ///   - keys: Key names joined by `+`; `mod` is Command. `KeyMapEnum` names the common ones.
    ///   - variant: Filled, outlined, or no cap at all.
    ///   - compact: Puts every key in one cap.
    ///   - inverseTheme: For a surface in the text's colour, dark in a light appearance.
    ///   - isApple: Draws the Mac's key symbols; false names the keys as Windows does.
    public init(
        _ keys: String,
        variant: HotkeyVariant = .filled,
        compact: Bool = false,
        inverseTheme: Bool = false,
        isApple: Bool = true
    ) {
        self.keys = keys
        self.variant = variant
        self.compact = compact
        self.inverseTheme = inverseTheme
        self.isApple = isApple
    }

    public var body: some View {
        let names = HotkeyKeys.split(keys)
        HStack(spacing: 2) {
            if compact || variant == .borderless {
                HStack(spacing: 6) {
                    ForEach(Array(names.enumerated()), id: \.offset) { glyph($0.element) }
                }
                .modifier(cap)
            } else {
                ForEach(Array(names.enumerated()), id: \.offset) { glyph($0.element).modifier(cap) }
            }
        }
        .fixedSize()
        .accessibilityElement()
        .accessibilityLabel(names.map { HotkeyGlyph.spoken($0, isApple: isApple) }.joined(separator: " "))
    }

    /// The keys in a colour other than their own.
    func ink(_ color: Color) -> Self {
        var copy = self
        copy.ink = color
        return copy
    }

    private var cap: HotkeyCap {
        HotkeyCap(variant: variant, inverse: inverseTheme, isDark: colorScheme == .dark, ink: ink)
    }

    @ViewBuilder private func glyph(_ key: String) -> some View {
        switch HotkeyGlyph(key: key, isApple: isApple) {
        case let .icon(icon, scale):
            Icon(icon, size: .points(HotkeyMetrics.fontSize * scale))
        case let .twice(icon):
            HStack(spacing: 2) {
                Icon(icon, size: .points(HotkeyMetrics.fontSize * 1.2))
                SwiftUI.Text(verbatim: "×2")
            }
        case let .text(text):
            SwiftUI.Text(verbatim: text)
        }
    }
}

private enum HotkeyMetrics {
    static let fontSize: CGFloat = 12
    static let side: CGFloat = 1.8 * fontSize
}

/// The cap a key, or a whole compact hotkey, sits on.
private struct HotkeyCap: ViewModifier {
    let variant: HotkeyVariant
    let inverse: Bool
    let isDark: Bool
    let ink: Color?

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        content
            .font(.app(size: HotkeyMetrics.fontSize))
            .lineLimit(1)
            .foregroundStyle(ink ?? (inverse ? Color.themed { $0.content.surface }.opacity(0.7) : .textSecondary))
            .padding(.horizontal, variant == .borderless ? 4 : 8)
            .frame(minWidth: HotkeyMetrics.side, minHeight: HotkeyMetrics.side, maxHeight: HotkeyMetrics.side)
            .background { shape.fill(fill) }
            .overlay {
                if variant == .outlined {
                    shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1)
                }
            }
    }

    private var fill: Color {
        if inverse { return .themed { $0.content.surface }.opacity(isDark ? 0.08 : 0.16) }
        return switch variant {
        case .filled: .themed { $0.content.controlBackground }
        case .outlined: .themed { $0.content.surface }
        case .borderless: .clear
        }
    }
}
