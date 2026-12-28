import SwiftUI
import ThemeKit
import NoraUI

/// Hotkey, laid out as LobeHub UI documents it: the demo with its controls, the Mac's symbols,
/// the mouse, an inverse surface, then the parameters and how keys are written.
struct HotkeyExample: View {
    @State private var compact = false
    @State private var inverseTheme = false
    @State private var keys = "mod+k"
    @State private var variant = HotkeyVariant.filled
    @State private var isApple = true

    private static let named = ["mod", "meta", "ctrl", "alt", "enter", "shift", "tab", "backspace", "space"]
    private static let mouse = [
        KeyMapEnum.leftClick, KeyMapEnum.rightClick, KeyMapEnum.middleClick, KeyMapEnum.rightDoubleClick, KeyMapEnum.leftDoubleClick,
    ]

    var body: some View {
        ExamplePage(title: "Hotkey", summary: "Displays keyboard shortcuts or key combinations, in the Mac's symbols or in key names, with various visual options.") {
            ExampleBlock(
                title: "Default",
                code: HotkeyCode.basic(keys: keys, compact: compact, inverseTheme: inverseTheme, variant: variant)
            ) {
                ExampleControl(name: "compact", value: $compact)
                ExampleControl(name: "inverseTheme", value: $inverseTheme)
                ExampleTextControl(name: "keys", value: $keys)
                ExampleControl(name: "variant", values: HotkeyVariant.allCases, value: $variant)
            } content: {
                Hotkey(keys, variant: variant, compact: compact, inverseTheme: inverseTheme)
                    .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Mac Style", code: HotkeyCode.mac(isApple: isApple)) {
                ExampleControl(name: "isApple", value: $isApple)
            } content: {
                HStack(spacing: 2) {
                    ForEach(Self.named, id: \.self) { Hotkey($0, isApple: isApple) }
                }
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Mouse", code: HotkeyCode.mouse) {
                HStack(spacing: 2) {
                    ForEach(Self.mouse, id: \.self) { Hotkey($0) }
                }
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "InverseTheme", code: HotkeyCode.inverse) {
                Hotkey("mod+comma", inverseTheme: true)
                    .frame(maxWidth: .infinity, minHeight: 240)
                    .background(.textPrimary)
            }
            HotkeyAPIs()
        }
    }
}

private struct HotkeyAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Hotkey")
            APITable(rows: [
                .init(property: "keys", description: "Key names joined by +", type: "String", defaultValue: "-"),
                .init(property: "variant", description: "Filled, outlined, or no cap at all", type: "HotkeyVariant", defaultValue: ".filled"),
                .init(property: "compact", description: "Puts every key in one cap", type: "Bool", defaultValue: "false"),
                .init(property: "inverseTheme", description: "For a surface in the text's colour", type: "Bool", defaultValue: "false"),
                .init(property: "isApple", description: "Draws the Mac's key symbols; false names the keys as Windows does", type: "Bool", defaultValue: "true"),
            ])
            ExampleBlock(title: "Key Format", note: "keys is a string with keys separated by +. mod is Command on a Mac and Ctrl with isApple off.", code: HotkeyCode.format) {
                VStack(alignment: .leading, spacing: 8) {
                    Hotkey("shift+a")
                    Hotkey("ctrl+alt+delete")
                    Hotkey("mod+k")
                }
            }
            ExampleBlock(title: "KeyMapEnum", note: "Common keys are constants of KeyMapEnum.", code: HotkeyCode.keyMap) {
                VStack(alignment: .leading, spacing: 8) {
                    Hotkey(KeyMapEnum.leftClick)
                    Hotkey("\(KeyMapEnum.shift)+\(KeyMapEnum.alt)+r")
                }
            }
            APITable(rows: [
                .init(property: "alt", description: "Option on a Mac, Alt elsewhere", type: "String", defaultValue: "\"alt\""),
                .init(property: "ctrl", description: "Control", type: "String", defaultValue: "\"ctrl\""),
                .init(property: "commandOrControl", description: "Command on a Mac, Control elsewhere", type: "String", defaultValue: "\"commandorcontrol\""),
                .init(property: "shift", description: "Shift", type: "String", defaultValue: "\"shift\""),
                .init(property: "mod", description: "Command on a Mac, Control elsewhere", type: "String", defaultValue: "\"mod\""),
                .init(property: "meta", description: "Command on a Mac, the Windows key elsewhere", type: "String", defaultValue: "\"meta\""),
                .init(property: "enter", description: "Return", type: "String", defaultValue: "\"enter\""),
                .init(property: "space", description: "The space bar", type: "String", defaultValue: "\"space\""),
                .init(property: "leftClick", description: "The left mouse button", type: "String", defaultValue: "\"left-click\""),
                .init(property: "rightClick", description: "The right mouse button", type: "String", defaultValue: "\"right-click\""),
                .init(property: "middleClick", description: "The middle mouse button", type: "String", defaultValue: "\"middle-click\""),
                .init(property: "leftDoubleClick", description: "The left mouse button, twice", type: "String", defaultValue: "\"left-double-click\""),
                .init(property: "up, down, left, right", description: "The arrow keys", type: "String", defaultValue: "\"up\"…"),
            ])
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
