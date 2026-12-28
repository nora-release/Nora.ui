#if canImport(UIKit)
import SwiftUI
import UIKit

extension UIImage {
    /// An icone drawn as a template image `size` points square, so the view showing it tints it.
    /// Line icones are stroked with the width Nora's icons use at that size (1.5 pt at 24 pt);
    /// pass `filled` for a solid one.
    public static func icone(_ icone: Icone, size: CGFloat = 20, filled: Bool = false) -> UIImage {
        let rect = CGRect(origin: .zero, size: CGSize(width: size, height: size))
        let image = UIGraphicsImageRenderer(size: rect.size).image { context in
            let cg = context.cgContext
            cg.addPath(icone.path(in: rect).cgPath)
            if filled {
                cg.setFillColor(UIColor.black.cgColor)
                cg.fillPath()
                return
            }
            cg.setStrokeColor(UIColor.black.cgColor)
            cg.setLineWidth(size / 16)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            cg.strokePath()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }
}
#endif
