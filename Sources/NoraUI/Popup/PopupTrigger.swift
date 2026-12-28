import AppKit
import SwiftUI
import ThemeKit

/// What a control that opens a card on a click does besides how it looks: it takes the focus,
/// opens on the keys given, wears a ring once the keys are used, and fades while it is off.
struct PopupTrigger<S: InsettableShape>: ViewModifier {
    let shape: S
    let isOn: Bool
    let focused: FocusState<Bool>.Binding
    let keys: Set<KeyEquivalent>
    let anchor: (NSView) -> Void
    let show: () -> Void
    let toggle: () -> Void

    @State private var usedKeys = false

    func body(content: Content) -> some View {
        content
            .overlay {
                shape.inset(by: -2).strokeBorder(Color.themed { $0.content.primary }.opacity(0.4), lineWidth: 2)
                    .opacity(focused.wrappedValue && usedKeys ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .opacity(isOn ? 1 : 0.5)
            .background(SelectAnchor(resolve: anchor))
            .contentShape(shape)
            .simultaneousGesture(TapGesture().onEnded { if isOn { toggle() } })
            .onHover { inside in
                if inside { (isOn ? NSCursor.pointingHand : NSCursor.operationNotAllowed).push() } else { NSCursor.pop() }
            }
            .focusable(isOn)
            .focused(focused)
            .focusEffectDisabled()
            .onChange(of: focused.wrappedValue) { _, now in usedKeys = now && NSApp.currentEvent?.type == .keyDown }
            .onKeyPress(keys: keys) { _ in
                usedKeys = true
                show()
                return .handled
            }
    }
}
