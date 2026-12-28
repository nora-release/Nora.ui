import AppKit
import SwiftUI

/// Laid behind the rows of a column, keeps one of them at the top of the scroll view, and tells
/// which is there as it scrolls.
///
/// While a card grows into place SwiftUI moves what is scrolled in it back a little with each frame,
/// so the row is held where it belongs until the card is up.
struct DateColumnScroller: NSViewRepresentable {
    let row: Int?
    let rows: Int
    let scrolled: (Int) -> Void

    func makeNSView(context _: Context) -> Probe {
        Probe()
    }

    func updateNSView(_ probe: Probe, context _: Context) {
        probe.scrolled = scrolled
        probe.rows = rows
        probe.go(to: row)
    }

    final class Probe: NSView {
        var scrolled: (Int) -> Void = { _ in }
        var rows = 1
        private var row: Int?
        private var observer: NSObjectProtocol?
        private var isHeld = false
        /// Whether the card is up with the row in its place; nothing before is someone's scrolling.
        private var isReady = false

        func go(to row: Int?) {
            guard row != self.row else { return }
            self.row = row
            if isReady { glide() } else { place() }
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let observer { NotificationCenter.default.removeObserver(observer) }
            observer = nil
            guard window != nil, let clip = enclosingScrollView?.contentView else { return }
            clip.postsBoundsChangedNotifications = true
            observer = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: clip, queue: nil
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.moved() }
            }
            place()
        }

        override func setFrameSize(_ size: NSSize) {
            let old = frame.height
            super.setFrameSize(size)
            if size.height != old { place() }
        }

        override func hitTest(_: NSPoint) -> NSView? {
            nil
        }

        private var height: CGFloat { frame.height / CGFloat(max(rows, 1)) }

        private var isOff: Bool {
            guard let row, let clip = enclosingScrollView?.contentView else { return false }
            return abs(clip.bounds.minY - CGFloat(row) * height) > 0.01
        }

        /// Puts the row at the top at once, when the layout that calls for it is over.
        private func place() {
            DispatchQueue.main.async { [weak self] in
                guard let self, window != nil else { return }
                isHeld = true
                align()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                    self?.isHeld = false
                    self?.isReady = true
                }
            }
        }

        private func align() {
            guard isOff, let row, let scroll = enclosingScrollView else { return }
            scroll.contentView.scroll(to: NSPoint(x: 0, y: CGFloat(row) * height))
            scroll.reflectScrolledClipView(scroll.contentView)
        }

        /// Scrolls to the row, once the update that asks for it is over.
        private func glide() {
            DispatchQueue.main.async { [weak self] in
                guard let self, let row, let scroll = enclosingScrollView else { return }
                isHeld = false
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.2
                    context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    scroll.contentView.animator().setBoundsOrigin(NSPoint(x: 0, y: CGFloat(row) * height))
                }
            }
        }

        private func moved() {
            if isHeld { return align() }
            guard isReady, height > 0, let clip = enclosingScrollView?.contentView else { return }
            scrolled(Int((clip.bounds.minY / height).rounded()))
        }
    }
}
