import Observation
import SwiftUI

/// The colours picked since the app started, newest first, which every picker offers again.
@MainActor
@Observable
final class ColorPickerRecents {
    static let shared = ColorPickerRecents()
    static let limit = 9

    private(set) var colors: [String] = []

    func add(_ hex: String) {
        let hex = hex.lowercased()
        colors = Array(([hex] + colors.filter { $0 != hex }).prefix(Self.limit))
    }
}

/// What the trigger and its panel share: the colour, how it is written, and the swatches offered.
@MainActor
@Observable
final class ColorPickerModel {
    enum Tab: String, CaseIterable { case presets = "Presets", recent = "Recent" }

    /// What the panel's height depends on.
    struct Shape: Equatable {
        var alpha: Bool
        var swatches: Int
    }

    private(set) var hex: String
    private(set) var hsva: HSVA
    /// The colour it had when the panel opened, which the panel can go back to.
    private(set) var original: String
    /// Counts the openings, each of which puts the focus on the colour area.
    private(set) var openings = 0
    var format: ColorPickerFormat
    var alpha = false
    var presets: [String] = []
    var showsRecent = true
    var tab = Tab.presets

    let recents: ColorPickerRecents
    @ObservationIgnored var changed: (String) -> Void = { _ in }
    @ObservationIgnored var completed: (String) -> Void = { _ in }

    init(hex: String, format: ColorPickerFormat = .hex, recents: ColorPickerRecents = .shared) {
        self.hex = hex
        self.format = format
        self.recents = recents
        hsva = HSVA(hex: hex)
        original = hex
    }

    /// The colour given from outside. One that is the same colour, only written in capitals,
    /// leaves the hue of a grey where it is.
    func take(_ hex: String) {
        self.hex = hex
        guard !hex.isEmpty, hsva.hex(alpha: alpha) != hex.lowercased() else { return }
        hsva = HSVA(hex: hex, fallbackHue: hsva.h)
    }

    func open() {
        original = hex
        openings += 1
    }

    /// Moves to a colour, as while dragging.
    func update(_ next: HSVA) {
        hsva = next
        let hex = next.hex(alpha: alpha)
        guard hex != self.hex else { return }
        self.hex = hex
        changed(hex)
    }

    /// Settles on the colour it is at, once the drag is over.
    func commit() {
        let hex = hsva.hex(alpha: alpha)
        if showsRecent { recents.add(hex) }
        completed(hex)
    }

    func apply(_ next: HSVA) {
        update(next)
        commit()
    }

    /// Goes back to the colour the panel opened with, or to none.
    func restore() {
        guard original.isEmpty else { return apply(HSVA(hex: original, fallbackHue: hsva.h)) }
        guard !hex.isEmpty else { return }
        hex = ""
        changed("")
        completed("")
    }

    // MARK: Swatches

    var tabs: [Tab] {
        (presets.isEmpty ? [] : [.presets]) + (showsRecent && !recents.colors.isEmpty ? [.recent] : [])
    }

    var shownTab: Tab? { tabs.contains(tab) ? tab : tabs.first }

    var swatches: [String] {
        switch shownTab {
        case .presets: presets
        case .recent: recents.colors
        case nil: []
        }
    }

    var shape: Shape { Shape(alpha: alpha, swatches: swatches.count) }

    func isCurrent(_ swatch: String) -> Bool {
        let swatch = swatch.lowercased(), hex = hex.lowercased()
        return swatch == hex || swatch == hex.prefix(7)
    }
}
