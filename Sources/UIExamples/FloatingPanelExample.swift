import AppKit
import SwiftUI
import ThemeKit
import NoraUI

/// FloatingPanel, laid out as LobeHub UI documents it: the basic panel, toast dodging, the notes,
/// then the parameters.
struct FloatingPanelExample: View {
    var body: some View {
        ExamplePage(
            title: "FloatingPanel",
            summary: "Window-anchored floating panel for contextual side conversations, task runs, inspectors, and other non-blocking auxiliary surfaces."
        ) {
            ExampleBlock(title: "Basic", code: FloatingPanelCode.basic) {
                FloatingPanelBasicDemo()
            }
            ExampleBlock(title: "Toast dodging", code: FloatingPanelCode.dodging) {
                FloatingPanelDodgeDemo()
            }
            FloatingPanelNotes()
            FloatingPanelAPIs()
        }
    }
}

private struct FloatingPanelBasicDemo: View {
    @State private var open = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    NoraUI.Text("Task Detail Workspace", fontSize: 18, weight: .value(.bold))
                    NoraUI.Text("Open a contextual run panel without leaving the active task.", type: .secondary)
                }
                Spacer()
                NoraUI.Button("Open Panel", variant: .primary, icon: .bubbleChatAdd) { open = true }
            }
            VStack(alignment: .leading, spacing: 8) {
                NoraUI.Text("Daily inbox check", strong: true)
                NoraUI.Text("The primary canvas remains readable while the floating panel hosts the follow-up thread.", type: .secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.themed { $0.content.surface }))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.themed { $0.label.separator }))
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.themed { $0.content.layoutBackground }))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.themed { $0.label.separator }))
        .background {
            FloatingPanel(
                open: open,
                onClose: { open = false },
                title: "Complete daily inbox review",
                width: 560,
                minWidth: 420,
                minHeight: 260,
                maxWidth: 720,
                maxHeight: 420
            ) {
                VStack(alignment: .leading, spacing: 12) {
                    NoraUI.Text("Urgent pending", strong: true)
                    NoraUI.Text("One invitation needs a reply before the scheduled event. Review the thread and confirm the next action.")
                    NoraUI.Text("News and references", strong: true)
                    NoraUI.Text(
                        "The panel is anchored to the window corner, has no mask by default, and exposes placement-aware resize handles along the free edges.",
                        type: .secondary
                    )
                }
                .padding(16)
            } actions: {
                NoraUI.Button(icon: .share08, variant: .ghost, size: .small)
            } footer: {
                NoraUI.Button("Send follow up message", block: true)
            }
        }
    }
}

private struct FloatingPanelDodgeDemo: View {
    /// Each case's size, from the window's, so it reaches the same verdict at any window size.
    private enum Case: String, CaseIterable {
        case left = "Left lane"
        case above = "Above"
        case narrowed = "Narrowed"
        case yields = "Panel yields"

        var hint: String {
            switch self {
            case .left: "A full lane is free beside the panel, so the toast keeps its bottom baseline."
            case .above: "No lane wide enough, but the panel is short, so the toast rides above it."
            case .narrowed: "The lane is under 360 points but still over 260, so the toast narrows to fit it."
            case .yields: "Nothing is left on either axis, so the panel lifts its own bottom edge instead."
            }
        }

        func size(in window: CGSize) -> CGSize {
            switch self {
            case .left: CGSize(width: 640, height: min(640, window.height - 16))
            case .above: CGSize(width: window.width - 340, height: 320)
            case .narrowed: CGSize(width: window.width - 320, height: window.height - 16)
            case .yields: CGSize(width: window.width - 200, height: window.height - 16)
            }
        }
    }

    @Environment(\.toast) private var toast
    @State private var open = false
    @State private var active = Case.left
    @State private var window = CGSize(width: 1200, height: 800)

    var body: some View {
        let size = active.size(in: window)
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                NoraUI.Text("Toast dodging", fontSize: 18, weight: .value(.bold))
                NoraUI.Text(
                    "A bottom-right panel pushes the bottom-right toasts out of its way, and they slide back when the panel closes. Every case keeps a 12-point gutter.",
                    type: .secondary
                )
            }
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                NoraUI.Button("Open panel", variant: .primary, icon: .bubbleChatAdd) { open = true }
                NoraUI.Button("Show toast", icon: .notification01) {
                    toast.success(ToastOptions(
                        title: "Run finished",
                        description: "Switch cases or resize the window to watch the toast pick a lane.",
                        duration: .seconds(60)
                    ))
                }
                ForEach(Case.allCases, id: \.self) { item in
                    NoraUI.Button(item.rawValue, variant: active == item ? .primary : .outline) { active = item }
                }
            }
            NoraUI.Text(active.hint, type: .secondary)
        }
        .background { WindowSizeReader(size: $window) }
        .background {
            FloatingPanel(
                open: open,
                onClose: { open = false },
                title: "\(active.rawValue) panel",
                width: size.width,
                height: size.height,
                minWidth: 320,
                minHeight: 260,
                maskClosable: false
            ) {
                VStack(alignment: .leading, spacing: 12) {
                    NoraUI.Text("Urgent pending", strong: true)
                    NoraUI.Text(
                        "Toasts fired while this panel is open never land inside it. The panel tells the toast host how big it is, and the host moves its bottom-right stack aside.",
                        type: .secondary
                    )
                }
                .padding(16)
            } footer: {
                NoraUI.Button("Send follow up message", block: true)
            }
        }
    }
}

/// Reports the size of its window's content, as the window resizes.
private struct WindowSizeReader: NSViewRepresentable {
    @Binding var size: CGSize

    func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.report = { size = $0 }
        return view
    }

    func updateNSView(_ view: ReaderView, context: Context) {
        view.report = { size = $0 }
    }

    final class ReaderView: NSView {
        var report: (CGSize) -> Void = { _ in }
        private var observer: NSObjectProtocol?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let observer { NotificationCenter.default.removeObserver(observer) }
            guard let window else { return }
            send(window)
            observer = NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: window, queue: .main) { [weak self] note in
                guard let window = note.object as? NSWindow else { return }
                MainActor.assumeIsolated { self?.send(window) }
            }
        }

        private func send(_ window: NSWindow) {
            guard let content = window.contentView else { return }
            let size = content.bounds.size
            DispatchQueue.main.async { [report] in report(size) }
        }
    }
}

private struct FloatingPanelNotes: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("Notes").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            note("FloatingPanel is resizable by default. The active resize handles follow the placement anchor so the panel remains attached to its window corner.")
            note("Use minWidth, maxWidth, minHeight, and maxHeight to constrain resize bounds.")
            note("Use resizable: false for fixed auxiliary panels.")
            note("A bottomRight panel moves the bottom-right toasts out of its way while it is open, and restores them on close. The verdict is left shift, then up shift, then a narrowed toast, and finally the panel lifting its own bottom edge — so a toast never renders inside the panel.")
        }
    }

    private func note(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            SwiftUI.Text("•").foregroundStyle(.textTertiary)
            SwiftUI.Text(text)
                .foregroundStyle(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.app(size: 13))
    }
}

/// FloatingPanel's parameters, as LobeHub UI's documentation lists them.
private struct FloatingPanelAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "open", description: "Whether the panel shows", type: "Bool", defaultValue: "-"),
                .init(property: "onClose", description: "Asked to close it by the close button, Escape or mask", type: "() -> Void", defaultValue: "-"),
                .init(property: "placement", description: "The window corner it is anchored to", type: "FloatingPanelPlacement", defaultValue: ".bottomRight"),
                .init(property: "offset", description: "Its distance from that corner", type: "CGSize", defaultValue: "8 × 8"),
                .init(property: "title", description: "The header's title", type: "String?", defaultValue: "-"),
                .init(property: "width", description: "Its width", type: "CGFloat?", defaultValue: "≤ 640"),
                .init(property: "height", description: "Its height", type: "CGFloat?", defaultValue: "fits content"),
                .init(property: "minWidth", description: "The narrowest a drag makes it", type: "CGFloat?", defaultValue: "320"),
                .init(property: "minHeight", description: "The shortest a drag makes it", type: "CGFloat?", defaultValue: "180"),
                .init(property: "maxWidth", description: "The widest a drag makes it", type: "CGFloat?", defaultValue: "window − 16"),
                .init(property: "maxHeight", description: "The tallest a drag makes it", type: "CGFloat?", defaultValue: "window − 16"),
                .init(property: "resizable", description: "Its free edges and corner resize it", type: "Bool", defaultValue: "true"),
                .init(property: "closable", description: "Shows the close button", type: "Bool", defaultValue: "true"),
                .init(property: "closeIcon", description: "The close button's icon", type: "Hugeicon?", defaultValue: ".cancel01"),
                .init(property: "keyboard", description: "Escape closes it", type: "Bool", defaultValue: "true"),
                .init(property: "mask", description: "Dims the window behind it", type: "Bool", defaultValue: "false"),
                .init(property: "maskClosable", description: "A click on the mask closes it", type: "Bool", defaultValue: "true"),
                .init(property: "onResize", description: "Called as a drag resizes it", type: "((FloatingPanelSize) -> Void)?", defaultValue: "-"),
                .init(property: "onResizeEnd", description: "Called when a drag ends", type: "((FloatingPanelSize) -> Void)?", defaultValue: "-"),
                .init(property: "afterClose", description: "Called once it has faded out", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "content", description: "The body, scrolling when taller", type: "() -> some View", defaultValue: "-"),
                .init(property: "actions", description: "Header views before the close button", type: "() -> some View", defaultValue: "-"),
                .init(property: "footer", description: "The footer's views, at its end", type: "() -> some View", defaultValue: "-"),
            ])
        }
    }
}
