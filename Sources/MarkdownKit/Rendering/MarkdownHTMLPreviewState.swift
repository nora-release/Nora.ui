import Foundation

/// HtmlPreview 5.51.2's auto streaming gate. A fragment forces the displayed mode,
/// without changing the user's selection for a document that arrives later.
struct MarkdownHTMLPreviewState {
    enum Mode { case preview, source }

    private(set) var mode: Mode = .preview
    private(set) var isStreaming = false
    private(set) var source = ""
    private(set) var scriptLocked = false
    private(set) var headClosed = false
    private(set) var liveCommitted = false
    private(set) var lastCommit: TimeInterval?

    var isFragment: Bool { !Self.isFullDocument(source) }
    var effectiveMode: Mode { isFragment ? .source : mode }
    var isStable: Bool { !isStreaming || source.suffix(1024).lowercased().contains("</html>") || liveCommitted }
    var isLoadingPreview: Bool { effectiveMode == .preview && !isStable }

    mutating func update(source: String, isStreaming: Bool) {
        if isStreaming && !self.isStreaming {
            scriptLocked = false
            headClosed = false
            liveCommitted = false
            lastCommit = nil
        }
        self.source = source.trimmingCharacters(in: .whitespacesAndNewlines)
        self.isStreaming = isStreaming
        guard isStreaming else { return }
        if self.source.range(of: "<script\\b", options: [.regularExpression, .caseInsensitive]) != nil {
            scriptLocked = true
        }
        let lowered = self.source.lowercased()
        if lowered.contains("</head>") || lowered.contains("</style>") { headClosed = true }
        if headClosed && !scriptLocked { liveCommitted = true }
    }

    mutating func select(_ mode: Mode) { self.mode = mode }

    func commitDelay(at time: TimeInterval) -> TimeInterval {
        guard isStreaming, let lastCommit else { return 0 }
        return max(0, 0.25 - (time - lastCommit))
    }

    mutating func didCommit(at time: TimeInterval) { lastCommit = time }

    static func isFullDocument(_ source: String) -> Bool {
        let start = source.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1024).lowercased()
        return start.contains("<!doctype html") || start.contains("<html")
    }
}
