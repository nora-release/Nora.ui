import AppKit
import SwiftUI
import ThemeKit

/// Gives the scroll view it lies in Nora's scroll bars.
struct NoraScrollerAdopter: NSViewRepresentable {
    func makeNSView(context _: Context) -> Probe {
        Probe()
    }

    func updateNSView(_: Probe, context _: Context) {}

    final class Probe: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let scrollView = enclosingScrollView else { return }
            scrollView.adoptNoraScrollers()
            scrollView.tile()
        }

        override func hitTest(_: NSPoint) -> NSView? {
            nil
        }
    }
}
