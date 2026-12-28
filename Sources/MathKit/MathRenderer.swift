import AppKit
import SwiftMath

/// A TeX formula typeset as an image.
@MainActor
public struct RenderedFormula {
    /// The formula on a transparent canvas, drawn again at whatever scale shows it.
    public let image: NSImage
    public let size: NSSize
    /// Where the image's bottom edge goes from the baseline of the text around it: below it, so
    /// never above zero.
    public let baselineOffset: CGFloat
}

public enum MathRenderingError: Error {
    /// The source is empty, too long, nested too deep, or holds a letter SwiftMath would drop.
    case invalidSource
    case invalidSize
    case emptyImage
}

/// Typesets TeX with SwiftMath.
@MainActor
public enum MathRenderer {
    private static let unicodeAliases: [Unicode.Scalar: String] = [
        "α": "alpha", "β": "beta", "γ": "gamma", "δ": "delta", "θ": "theta", "λ": "lambda",
        "μ": "mu", "π": "pi", "σ": "sigma", "ω": "omega", "Δ": "Delta", "Σ": "Sigma", "Ω": "Omega",
        "∞": "infty", "≤": "leq", "≥": "geq", "≠": "neq", "×": "times", "÷": "div",
        "∈": "in", "∉": "notin", "∑": "sum", "∫": "int", "→": "rightarrow", "↔": "leftrightarrow",
    ]

    /// Typesets `source`, throwing when it is not TeX that SwiftMath can set in full.
    /// - Parameters:
    ///   - isInline: Sets it as part of a line of text, with small limits and fractions.
    ///   - maximumWidth: A wider formula is scaled down to this, or keeps its size without one.
    ///   - padding: The room around it on its canvas, for a letter that leans past its own width.
    public static func render(
        _ source: String,
        isInline: Bool,
        fontSize: CGFloat,
        color: NSColor,
        maximumWidth: CGFloat? = nil,
        padding: CGFloat = 3
    ) throws -> RenderedFormula {
        guard let latex = normalizedLatex(source) else { throw MathRenderingError.invalidSource }
        if let maximumWidth, !maximumWidth.isFinite || maximumWidth <= 0 { throw MathRenderingError.invalidSize }

        var formula = MathImage(latex: latex, fontSize: fontSize, textColor: color,
                                labelMode: isInline ? .text : .display,
                                textAlignment: .left)
        formula.contentInsets = NSEdgeInsets(top: padding, left: padding, bottom: padding, right: padding)
        let (error, sourceImage, layout) = formula.asImage()
        if let error { throw error }
        guard let sourceImage, let layout else { throw MathRenderingError.emptyImage }
        let naturalSize = sourceImage.size
        guard naturalSize.width.isFinite, naturalSize.height.isFinite,
              naturalSize.width > padding * 2, naturalSize.height > padding * 2,
              layout.ascent + layout.descent > 0,
              naturalSize.width <= 16_384, naturalSize.height <= 8_192,
              naturalSize.width * naturalSize.height <= 16_000_000
        else { throw MathRenderingError.invalidSize }

        let scale = maximumWidth.map { min(1, $0 / naturalSize.width) } ?? 1
        let size = NSSize(width: naturalSize.width * scale, height: naturalSize.height * scale)
        let image = NSImage(size: size, flipped: false) { bounds in
            sourceImage.draw(in: bounds, from: .zero, operation: .sourceOver, fraction: 1)
            return true
        }
        // MathImage centers the display within its rounded canvas, including a
        // minimum half-em height. Keep that actual baseline when text places it.
        let lineHeight = max(layout.ascent + layout.descent, fontSize / 2)
        let baseline = (naturalSize.height - padding * 2 - lineHeight) / 2 + layout.descent + padding
        return RenderedFormula(image: image, size: size, baselineOffset: -baseline * scale)
    }

    /// SwiftMath numbers no equations: `equation` around a formula changes nothing in it, and a
    /// `\tag` is set after it.
    private static func withoutNumbering(_ source: String) -> String {
        source
            .replacingOccurrences(of: #"\\(begin|end)\s*\{equation\*?\}"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\\tag\*?\s*\{([^{}]*)\}"#, with: #"\\qquad\\text{($1)}"#, options: .regularExpression)
    }

    private static func normalizedLatex(_ source: String) -> String? {
        guard !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              source.utf8.count <= 32_768 else { return nil }
        let source = withoutNumbering(source)
        var latex = ""
        latex.reserveCapacity(source.utf8.count)
        for scalar in source.unicodeScalars {
            if scalar.isASCII { latex.unicodeScalars.append(scalar); continue }
            guard let command = unicodeAliases[scalar] else { return nil }
            // The separator prevents an adjacent variable from becoming part
            // of the command name, while leaving existing LaTeX untouched.
            latex += "\\" + command + " "
        }
        guard latex.utf8.count <= 32_768 else { return nil }
        // SwiftMath 1.7.3 skips other Unicode instead of reporting an error;
        // unknown characters retain the original formula in the source fallback.
        var depth = 0
        var escaped = false
        for character in latex {
            if escaped { escaped = false; continue }
            if character == "\\" { escaped = true; continue }
            if character == "{" { depth += 1 }
            if character == "}" { depth -= 1 }
            if depth < 0 || depth > 64 { return nil }
        }
        return depth == 0 ? latex : nil
    }
}
