import AppKit

extension NSWindow {
    /// On the screen, as what it tests needs it to be, but clear, so whoever is at the Mac sees
    /// nothing and clicks go through it. A view that only has to be drawn needs no window shown.
    func showUnseen() {
        alphaValue = 0
        ignoresMouseEvents = true
        orderBack(nil)
    }
}
