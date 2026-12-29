import Foundation


extension String {
    /// The text an HTML attribute stands for.
    var decodingHTMLEntities: String {
        guard contains("&") else { return self }
        var result = self
        for (entity, replacement) in [("&quot;", "\""), ("&apos;", "'"), ("&#39;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&")] {
            result = result.replacingOccurrences(of: entity, with: replacement)
        }
        return result
    }
}
