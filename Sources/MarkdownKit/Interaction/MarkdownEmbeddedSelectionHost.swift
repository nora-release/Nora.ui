import AppKit

@MainActor
protocol MarkdownEmbeddedSelectionHost: AnyObject {
    func selectedRange() -> NSRange
    func copy(_ sender: Any?)
    func insertionIndex(atWindowPoint point: NSPoint) -> Int
    func setEmbeddedSelection(_ range: NSRange)
    func finishEmbeddedSelectionDrag()
    func handleFootnoteLink(_ url: URL) -> Bool
    func scrollRangeToVisible(_ range: NSRange)
}
