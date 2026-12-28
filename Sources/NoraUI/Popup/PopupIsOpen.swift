import SwiftUI

/// Whether a menu, a popover or a select in a view is open, for what holds its trigger: actions
/// shown under the pointer stay while the pointer is in the menu opened from them.
struct PopupIsOpen: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

extension View {
    func tellsPopupIsOpen(_ isOpen: Bool) -> some View {
        transformPreference(PopupIsOpen.self) { $0 = $0 || isOpen }
    }
}
