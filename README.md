# Nora.ui

The controls [Nora](https://github.com/nora-release) is built with, for SwiftUI apps on the Mac:
buttons, menus, forms, tables, pickers, dialogs and some seventy more, written natively after
[LobeHub UI](https://github.com/lobehub/lobe-ui), with the colours, icons, code highlighting and
Markdown they are drawn with.

## Install

It builds with Xcode 27 (Swift 6.4), for macOS 14 or later.

```swift
.package(url: "https://github.com/nora-release/Nora.ui.git", from: "0.1.0")
```

Take only the modules you need. Each builds on those above it:

| Module | What it holds | Runs on |
| --- | --- | --- |
| `ThemeKit` | Colours and type as named tokens, with the Vitesse, GitHub and Vercel themes, light and dark | macOS, iOS |
| `Icones`, `Hugeicons` | Icons: a small curated set, and the whole free Hugeicons collection | macOS, iOS |
| `ContentKit` | What a text is made of, and how it streams in | macOS, iOS |
| `RevealKit` | A picture being drawn: the dots it waits behind and how it comes in, in Metal | macOS, iOS |
| `CodeKit` | Highlighted code, diffs, file type icons | macOS |
| `MathKit` | TeX formulas | macOS |
| `MarkdownKit` | Markdown with its code, tables, diagrams, formulas and media | macOS |
| `NoraUI` | The controls | macOS |

## Use

```swift
import NoraUI
import SwiftUI
import ThemeKit

struct Greeting: View {
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Input(value: $name, placeholder: "Your name")
            NoraUI.Button("Say hello", variant: .primary, icon: .sparkles) { print("Hello, \(name)") }
            Markdown("Written in **Markdown**, with `code` and $x^2$.")
        }
        .padding()
        .foregroundStyle(.textPrimary)
    }
}
```

`Button`, `Text`, `Image` and a few others share their name with SwiftUI's: in a file that imports
both, write `NoraUI.Button`.

To see every control, with its options and the code for each:

```sh
make examples
```

## Develop

```sh
make build
make test
make icons   # the Hugeicons collection again, from the version in scripts/package.json
```

## License

[MIT](LICENSE). The license also names every project whose work is in here, and what of it is.
