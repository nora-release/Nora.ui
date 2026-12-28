import AppKit
import Hugeicons
import SwiftUI
import Testing
@testable import MarkdownKit
@testable import NoraUI

/// The timeline's rows draw their own buttons rather than host `ActionIcon` and `Button`, so these
/// hold the two to one picture.
@MainActor
struct MarkdownButtonLookTests {
    private static let modes: [NSAppearance.Name] = [.aqua, .darkAqua]

    @Test(arguments: [MarkdownButtonVariant.borderless, .filled, .outlined])
    func anIconButtonLooksAsActionIconDoes(_ variant: MarkdownButtonVariant) throws {
        let same: ActionIconVariant = switch variant {
        case .filled: .filled
        case .outlined: .outlined
        default: .borderless
        }
        for active in [false, true] {
            let button = MarkdownActionButton(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
            button.image = .hugeiconTemplate(.copy01, size: 14)
            button.imagePosition = .imageOnly
            button.variant = variant
            button.isActive = active
            try expectSame(button, ActionIcon(icon: .copy01, variant: same, size: .small, active: active), "\(variant) \(active)")
        }
    }

    @Test func aTitledButtonLooksAsASmallButtonDoes() throws {
        for (variant, same) in [(MarkdownButtonVariant.borderless, ButtonVariant.ghost), (.filled, .secondary), (.outlined, .outline), (.primary, .primary)] {
            let button = MarkdownActionButton(frame: NSRect(x: 0, y: 0, width: 0, height: 24))
            button.title = "Open"
            button.variant = variant
            button.frame.size.width = button.fittingWidth
            // A hosted title comes out softer in a picture than one drawn here, so its edges differ.
            try expectSame(button, NoraUI.Button("Open", variant: same, size: .small) {}, "\(variant)", mean: 0.05, share: 0.1)
        }
    }

    @Test func aFileButtonLooksAsAnOutlinedButtonDoes() throws {
        let button = MarkdownActionButton(frame: NSRect(x: 0, y: 0, width: 0, height: 32))
        button.title = "Open"
        button.size = .middle
        button.variant = .outlined
        button.image = .hugeiconTemplate(.folder01, size: 14)
        button.imagePosition = .imageLeft
        button.frame.size.width = button.fittingWidth
        try expectSame(button, NoraUI.Button("Open", icon: .folder01) {}, "middle", mean: 0.05, share: 0.1)
    }

    @Test func aCopiedButtonLooksAsCopyButtonDoes() throws {
        let button = MarkdownActionButton(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        button.image = .hugeiconTemplate(.copy01, size: 14)
        button.imagePosition = .imageOnly
        button.showCopied()
        try expectSame(button, ActionIcon(icon: .tick02, size: .small, active: true), "copied")
    }

    @Test func aTitleGivenToAnIconButtonStaysHidden() {
        let button = MarkdownActionButton(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        button.image = .hugeiconTemplate(.copy01, size: 14)
        button.imagePosition = .imageOnly
        button.title = "Copy code"
        #expect(button.imagePosition == .imageOnly)
    }

    @Test func aTooltipShowsWhileThePointerRestsAndGoesAsItLeaves() async throws {
        let window = NSWindow(contentRect: NSRect(x: -3000, y: 200, width: 100, height: 60), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let first = NSView(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        let second = NSView(frame: NSRect(x: 40, y: 0, width: 24, height: 24))
        window.contentView?.addSubview(first)
        window.contentView?.addSubview(second)
        window.showUnseen()
        let tooltip = TooltipPopup()
        tooltip.set("Copy code", for: first)
        #expect(!tooltip.isShown)
        try await wait { tooltip.isShown }
        tooltip.set("Download code", for: second)
        // The one just left says so after the next was entered.
        tooltip.set(nil, for: first)
        #expect(tooltip.isShown)
        tooltip.set(nil, for: second)
        try await wait { !tooltip.isShown }
    }

    private func wait(_ condition: () -> Bool) async throws {
        for _ in 0 ..< 300 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition())
    }

    private func expectSame(_ button: MarkdownActionButton, _ view: some View, _ name: String, mean: Double = 0.003, share: Double = 0.005) throws {
        for mode in Self.modes {
            let native = try picture(button, size: button.frame.size, mode: mode)
            let host = NSHostingView(rootView: view.frame(width: button.frame.width, height: button.frame.height))
            let hosted = try picture(host, size: button.frame.size, mode: mode)
            let difference = self.difference(native, hosted)
            #expect(difference.mean < mean && difference.share < share, "\(name) in \(mode.rawValue): \(difference)")
        }
    }

    private func picture(_ view: NSView, size: NSSize, mode: NSAppearance.Name) throws -> NSBitmapImageRep {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: mode)
        defer { window.close() }
        view.frame = NSRect(origin: .zero, size: size)
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        bitmap.size = size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap
    }

    /// The mean difference of a channel, and the share of pixels that are plainly another colour.
    private func difference(_ a: NSBitmapImageRep, _ b: NSBitmapImageRep) -> (mean: Double, share: Double) {
        var sum = 0.0
        var different = 0
        for y in 0 ..< a.pixelsHigh {
            for x in 0 ..< a.pixelsWide {
                guard let one = a.colorAt(x: x, y: y), let other = b.colorAt(x: x, y: y) else { continue }
                let alpha = (one.alphaComponent, other.alphaComponent)
                let channels = [one.redComponent * alpha.0 - other.redComponent * alpha.1, one.greenComponent * alpha.0 - other.greenComponent * alpha.1,
                                one.blueComponent * alpha.0 - other.blueComponent * alpha.1, alpha.0 - alpha.1].map { abs($0) }
                sum += channels.reduce(0, +) / 4
                if channels.contains(where: { $0 > 0.2 }) { different += 1 }
            }
        }
        let count = Double(a.pixelsWide * a.pixelsHigh)
        return (sum / count, Double(different) / count)
    }
}
