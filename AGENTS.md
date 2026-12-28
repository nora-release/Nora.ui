# AGENTS.md

Nora.ui is the interface library of Nora, a Mac app that follows its releases. It stands alone:
nothing here may depend on Nora, or know of its chats, tools or runtime.

- `Package.swift` lists the modules from the bottom up. A module uses only those above it in that
  list; `ThemeKit`, `Icones`, `Hugeicons`, `ContentKit` and `RevealKit` must keep building for iOS.
- Take every colour and font from `ThemeKit`: a named token such as `.textSecondary`, or
  `Color.themed { $0.… }`. Do not write a hex, an RGB value or a system colour in a view. A new token
  gets a value in every theme.
- Icons are Hugeicons (`Hugeicon`, `Icone`); file type icons are `FileTypeIcons`.
- A control follows LobeHub UI's of the same name: its props, looks, sizes and behaviour, in Swift
  and native to the Mac. Build the controls it is made of before it. Its page in `UIExamples` shows
  each option with the code for it.
- Work taken from or written after another project is named in `LICENSE`, with its copyright and
  what of it is here, in the same change.
- Text is in English, as plain string literals.
- Tests never put a window on the screen: host a view in one that is not shown.
- Run `make test` before a change lands. Release by tagging the version, as in `v0.2.0`.
