import AppKit
import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// A page of the examples window: the control's name, what it is for, and its blocks.
struct ExamplePage<Content: View>: View {
    let title: String
    let summary: String
    @ViewBuilder let content: Content

    var body: some View {
        // Only the blocks in sight are built: a long page's hundreds of controls take a second.
        LazyVStack(alignment: .leading, spacing: 40) {
            VStack(alignment: .leading, spacing: 6) {
                SwiftUI.Text(title).font(.app(size: 28, weight: .bold)).foregroundStyle(.textPrimary)
                SwiftUI.Text(summary).font(.app(size: 13)).foregroundStyle(.textSecondary)
            }
            content
        }
    }
}

/// One way to use a control, as LobeHub UI's documentation shows a demo: a toolbar to draw it
/// light or dark on its own, read and copy its code, or open it in a window; the demo; and the
/// controls that change it, beside it.
struct ExampleBlock<Content: View, Controls: View>: View {
    let title: String
    var note: String?
    var code: String
    let controls: Controls
    let content: Content

    @Environment(\.colorScheme) private var windowScheme
    @State private var scheme: ColorScheme?
    @State private var showsCode = false
    @State private var copied = false

    init(
        title: String,
        note: String? = nil,
        code: String,
        @ViewBuilder controls: () -> Controls,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.note = note
        self.code = code
        self.controls = controls()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                SwiftUI.Text(title).font(.app(size: 20, weight: .bold)).foregroundStyle(.textPrimary)
                if let note {
                    SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary)
                }
            }
            card
        }
    }

    private var card: some View {
        VStack(spacing: 0) {
            toolbar
            Rectangle().fill(Color.themed { $0.window.cardStroke }).frame(height: 1)
            HStack(spacing: 0) {
                content
                    .padding(40)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
                if Controls.self != EmptyView.self {
                    Rectangle().fill(Color.themed { $0.window.cardStroke }).frame(width: 1)
                    Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 8) {
                        controls
                    }
                    .padding(10)
                    .frame(width: 280, alignment: .topLeading)
                    .frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .background(Color.themed { $0.window.background })
            if showsCode {
                Rectangle().fill(Color.themed { $0.window.cardStroke }).frame(height: 1)
                ExampleCodeBlock(code: code)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.themed { $0.window.cardStroke }, lineWidth: 1)
        }
        .modifier(ExampleScheme(scheme: scheme))
    }

    private var resolvedScheme: ColorScheme {
        scheme ?? windowScheme
    }

    private var toolbar: some View {
        HStack(spacing: 2) {
            Spacer()
            ExampleToolButton(icone: resolvedScheme == .dark ? .moon : .sun03, help: "Switch light and dark") {
                scheme = resolvedScheme == .dark ? .light : .dark
            }
            divider
            ExampleToolButton(icone: .sourceCode, help: showsCode ? "Hide code" : "Show code", isOn: showsCode) {
                withAnimation(.easeOut(duration: 0.2)) { showsCode.toggle() }
            }
            ExampleToolButton(icone: copied ? .tick02 : .copy01, help: "Copy code") { copy() }
            divider
            ExampleToolButton(icone: .circleArrowUpRight, help: "Open in a window") { openWindow() }
        }
        .padding(.horizontal, 8)
        .frame(height: 36)
        .background(Color.themed { $0.window.formSection })
    }

    private var divider: some View {
        Rectangle().fill(Color.themed { $0.window.cardStroke }).frame(width: 1, height: 16).padding(.horizontal, 4)
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(code, forType: .string)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
    }

    private func openWindow() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 480),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: resolvedScheme == .dark ? .darkAqua : .aqua)
        window.contentView = NSHostingView(
            rootView: ScrollView { content.padding(40).frame(maxWidth: .infinity, alignment: .leading) }
                .background(Color.themed { $0.window.background })
        )
        window.center()
        window.makeKeyAndOrderFront(nil)
    }
}

extension ExampleBlock where Controls == EmptyView {
    init(title: String, note: String? = nil, code: String, @ViewBuilder content: () -> Content) {
        self.init(title: title, note: note, code: code, controls: { EmptyView() }, content: content)
    }
}

/// Draws a demo in the scheme its toolbar picked, or leaves it to follow the window's.
private struct ExampleScheme: ViewModifier {
    let scheme: ColorScheme?

    func body(content: Content) -> some View {
        if let scheme {
            content.environment(\.colorScheme, scheme)
        } else {
            content
        }
    }
}

/// An icon button of a demo's toolbar.
private struct ExampleToolButton: View {
    let icone: Hugeicon
    let help: String
    var isOn = false
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(icone, size: .small, color: isOn || isHovered ? .textPrimary : .textSecondary)
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }.opacity(isOn || isHovered ? 1 : 0))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .tooltip(help)
        .onHover { isHovered = $0 }
    }
}

/// A demo's code, under it.
private struct ExampleCodeBlock: View {
    let code: String

    var body: some View {
        ScrollView(.horizontal) {
            SwiftUI.Text(code)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.textPrimary)
                .textSelection(.enabled)
                .fixedSize()
                .padding(20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.themed { $0.window.formSection })
    }
}
