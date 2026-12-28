import AppKit
import ContentKit
import ThemeKit
import WebKit

@MainActor
final class MarkdownHTMLContentRenderer: NSObject, WKNavigationDelegate {
    private struct CacheKey: Hashable {
        let kind: String
        let source: String
        let width: Int
        let dark: Bool
        let inline: Bool
        let htmlPresentation: String
    }

    private struct ScriptResult {
        let size: NSSize
    }

    private(set) var webView: WKWebView
    private let renderWindow: NSWindow
    private var loading: CheckedContinuation<Void, Error>?
    private var scriptResult: CheckedContinuation<ScriptResult, Error>?
    private var snapshotResult: CheckedContinuation<NSImage, Error>?
    private var isLoaded = false
    private var isRendering = false
    private var operationID: UUID?
    private var navigation: WKNavigation?
    private var timeoutTask: Task<Void, Never>?
    private var waiters: [(id: UUID, continuation: CheckedContinuation<Void, Error>)] = []
    private var cache: [CacheKey: MarkdownRenderedRichContent] = [:]
    private var cacheOrder: [CacheKey] = []
    private var cacheByteCost = 0

    public override init() {
        _ = NSApplication.shared
        webView = Self.makeWebView()
        renderWindow = NSWindow(contentRect: webView.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        renderWindow.isReleasedWhenClosed = false
        renderWindow.contentView = webView
        renderWindow.isOpaque = false
        renderWindow.backgroundColor = .clear
        renderWindow.ignoresMouseEvents = true
        super.init()
        webView.navigationDelegate = self
    }

    private static func makeWebView() -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        return WKWebView(frame: NSRect(x: 0, y: 0, width: 760, height: 800), configuration: configuration)
    }

    isolated deinit {
        webView.navigationDelegate = nil
        timeoutTask?.cancel()
        renderWindow.close()
    }

    func render(_ content: RichContent, width: CGFloat, appearance: NSAppearance) async throws -> MarkdownRenderedRichContent {
        guard width.isFinite, width > 0 else { throw MarkdownRichRenderingError.invalidSize }
        try Task.checkCancellation()
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let boundedWidth = Int(min(1600, max(24, width.rounded(.up))))
        let kind = content.kind == .artifact && ["html", "text/html", "svg", "image/svg+xml"].contains(content.language?.lowercased() ?? "") ? "html" : content.kind.rawValue
        let key = CacheKey(kind: kind, source: content.source, width: boundedWidth, dark: dark, inline: content.isInline,
                           htmlPresentation: content.htmlPresentation.rawValue)
        if let rendered = cache[key] { return rendered }
        try await acquireRenderer()
        defer { releaseRenderer() }
        try Task.checkCancellation()
        if let rendered = cache[key] { return rendered }
        let id = UUID()
        operationID = id
        timeoutTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(12)) } catch { return }
            self?.cancelOperation(id: id, error: MarkdownRichRenderingError.timedOut)
        }
        defer { timeoutTask?.cancel(); timeoutTask = nil; operationID = nil }
        return try await withTaskCancellationHandler {
            let rendered = try await performRender(content, key: key, id: id)
            try Task.checkCancellation()
            if rendered.estimatedByteCost <= 32_000_000 {
                cache[key] = rendered
                cacheOrder.append(key)
                cacheByteCost += rendered.estimatedByteCost
                while cacheOrder.count > 32 || cacheByteCost > 32_000_000 {
                    if let removed = cache.removeValue(forKey: cacheOrder.removeFirst()) { cacheByteCost -= removed.estimatedByteCost }
                }
            }
            return rendered
        } onCancel: {
            Task { @MainActor [weak self] in self?.cancelOperation(id: id, error: CancellationError()) }
        }
    }

    private func acquireRenderer() async throws {
        try Task.checkCancellation()
        guard isRendering else { isRendering = true; return }
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                if Task.isCancelled { continuation.resume(throwing: CancellationError()) }
                else { waiters.append((id, continuation)) }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                guard let self, let index = waiters.firstIndex(where: { $0.id == id }) else { return }
                waiters.remove(at: index).continuation.resume(throwing: CancellationError())
            }
        }
    }

    private func releaseRenderer() {
        guard !waiters.isEmpty else { isRendering = false; return }
        waiters.removeFirst().continuation.resume()
    }

    private func cancelOperation(id: UUID, error: Error) {
        guard operationID == id else { return }
        loading?.resume(throwing: error)
        loading = nil
        scriptResult?.resume(throwing: error)
        scriptResult = nil
        snapshotResult?.resume(throwing: error)
        snapshotResult = nil
        isLoaded = false
        navigation = nil
        webView.navigationDelegate = nil
        webView.stopLoading()
        // A blank-page navigation can revoke WebKit's file access while the
        // next bundled-resource navigation is starting. A new view also
        // isolates unfinished JavaScript and snapshots from the next render.
        webView = Self.makeWebView()
        webView.navigationDelegate = self
        renderWindow.contentView = webView
    }

    private func performRender(_ content: RichContent, key: CacheKey, id: UUID) async throws -> MarkdownRenderedRichContent {
        guard !content.source.isEmpty, content.source.utf8.count <= 256_000 else { throw MarkdownRichRenderingError.invalidSource }
        try await loadResources()
        try Task.checkCancellation()
        let fragment = key.kind == "html" && key.htmlPresentation == RichContent.HTMLPresentation.fragment.rawValue
        let darkCanvas = key.dark && (key.kind != "html" || fragment)
        let background = fragment ? NSColor.clear : NSColor(Theme.current.palette(isDark: darkCanvas).content.surface)
        // The scroll-bounce canvas alone does not make macOS WebKit snapshots transparent.
        webView.setValue(!fragment, forKey: "drawsBackground")
        webView.underPageBackgroundColor = background
        webView.appearance = NSAppearance(named: darkCanvas ? .darkAqua : .aqua)
        renderWindow.backgroundColor = background
        webView.frame = NSRect(x: 0, y: 0, width: key.width, height: 2000)
        let script: ScriptResult = try await withCheckedThrowingContinuation { continuation in
            scriptResult = continuation
            webView.callAsyncJavaScript(
                "return await window.renderMarkdownHTMLContent(request)",
                arguments: ["request": ["kind": key.kind, "source": content.source, "width": key.width, "dark": key.dark,
                                        "inline": key.inline, "htmlPresentation": key.htmlPresentation]],
                in: nil,
                in: .page
            ) { [weak self] result in
                guard let self, operationID == id, let continuation = scriptResult else { return }
                scriptResult = nil
                switch result {
                case let .success(value):
                    guard let dimensions = value as? [String: Any], let width = dimensions["width"] as? NSNumber, let height = dimensions["height"] as? NSNumber else {
                        continuation.resume(throwing: MarkdownRichRenderingError.invalidSize)
                        return
                    }
                    continuation.resume(returning: ScriptResult(size: NSSize(width: width.doubleValue, height: height.doubleValue)))
                case let .failure(error): continuation.resume(throwing: error)
                }
            }
        }
        let size = script.size
        guard size.width.isFinite, size.height.isFinite,
              size.width > 0, size.height > 0, size.height <= 8000,
              size.width * size.height <= 4_000_000
        else { throw MarkdownRichRenderingError.invalidSize }
        webView.frame.size = NSSize(width: max(size.width, CGFloat(key.width)), height: size.height)
        renderWindow.setContentSize(webView.frame.size)
        try Task.checkCancellation()
        let configuration = WKSnapshotConfiguration()
        configuration.rect = NSRect(origin: .zero, size: size)
        configuration.snapshotWidth = NSNumber(value: size.width * 2)
        configuration.afterScreenUpdates = true
        let image = try await withCheckedThrowingContinuation { continuation in
            snapshotResult = continuation
            webView.takeSnapshot(with: configuration) { [weak self] image, error in
                guard let self, operationID == id, let continuation = snapshotResult else { return }
                snapshotResult = nil
                if let error { continuation.resume(throwing: error) }
                else if let image { continuation.resume(returning: image) }
                else { continuation.resume(throwing: MarkdownRichRenderingError.emptyImage) }
            }
        }
        guard image.size.width > 0, image.size.height > 0 else { throw MarkdownRichRenderingError.emptyImage }
        return MarkdownRenderedRichContent(image: image, size: size)
    }

    private func loadResources() async throws {
        guard !isLoaded else { return }
        guard let page = Bundle.module.url(forResource: "renderer", withExtension: "html", subdirectory: "RichContent") else { throw MarkdownRichRenderingError.missingResources }
        try await withCheckedThrowingContinuation { continuation in
            loading = continuation
            navigation = webView.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
        isLoaded = true
    }

    public func webView(_: WKWebView, didFinish navigation: WKNavigation!) {
        guard self.navigation === navigation else { return }
        loading?.resume()
        loading = nil
    }

    public func webView(_: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard self.navigation === navigation else { return }
        loading?.resume(throwing: error)
        loading = nil
    }

    public func webView(_: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard self.navigation === navigation else { return }
        loading?.resume(throwing: error)
        loading = nil
    }

    public func webView(_: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        let scheme = navigationAction.request.url?.scheme?.lowercased()
        return scheme == "file" || scheme == "about" || scheme == "data" ? .allow : .cancel
    }
}
