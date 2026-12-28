import AppKit
import ContentKit
import ThemeKit
import WebKit

@MainActor
final class MarkdownRichPreviewController: NSWindowController, WKNavigationDelegate, NSWindowDelegate {
    var onClose: (() -> Void)?
    private let webView: WKWebView

    init(content: RichContent, appearance: NSAppearance? = nil) {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 900, height: 650), configuration: configuration)
        webView.underPageBackgroundColor = .inkWhite
        webView.appearance = NSAppearance(named: .aqua)
        let window = NSWindow(contentRect: webView.frame, styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.collectionBehavior.insert(.fullScreenPrimary)
        window.title = content.title ?? "Preview"
        window.contentView = webView
        window.center()
        super.init(window: window)
        window.delegate = self
        webView.navigationDelegate = self
        let html = content.kind == .html || ["html", "text/html", "svg", "image/svg+xml"].contains(content.language?.lowercased() ?? "")
        let policy = "<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; font-src data:; media-src data:; connect-src 'none'; frame-src 'none'\">"
        let body = html ? content.source : "<pre>\(Self.escape(content.source))</pre>"
        webView.loadHTMLString("<!doctype html><html><head>\(policy)<meta charset=\"utf-8\"><style>html{color-scheme:light;background:#fff}body{font:14px -apple-system,sans-serif;margin:20px;color:#262626;background:#fff}pre{white-space:pre-wrap;font:13px Menlo,monospace}</style></head><body>\(body)</body></html>", baseURL: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func webView(_: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        navigationAction.request.url?.scheme == "about" ? .allow : .cancel
    }

    func windowWillClose(_: Notification) {
        webView.stopLoading()
        onClose?()
    }

    private static func escape(_ source: String) -> String {
        source.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
    }
}
