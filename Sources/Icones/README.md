# Icones

A curated set of icons, shared by Nora on the Mac and Nora for iPhone.
Each `Icone` is SVG path data on a 24×24 viewBox from the HugeIcons collection.

- SwiftUI shape: `IconeShape(.flag).noraIconStroke()` (or `.fill(...)` for a `…Fill` icone).
- SwiftUI image: `Image(icone: .flag, size: 16)`, `Label("Flag", icone: .flag)` and
  `Button("Flag", icone: .flag) { … }`, for places that show only images, such as menus.
- AppKit: `NSImage.iconeTemplate(.flag, size: 16)`, a template image the view tints, or
  `NSImage.icone(.flag, size: 16, color: .labelColor)` in a fixed colour.
- UIKit: `UIImage.icone(.flag, size: 20)`, a template image the view tints.

Code that passes an icon around as a string names it by the SF Symbol it stands in for:
`Icone(symbolName: "checkmark")`, `Image(symbolName:)` and `Label(_:symbolName:)` look it up in
`Icone+SymbolName.swift`, the one table from such names to icones. A name missing there draws
nothing, so add a row when a new one is used.

Use an icone from here rather than an SF Symbol or another icon set, so the Mac and
the phone keep one look. When none fits, pick one from the HugeIcons collection at
<https://icones.js.org/collection/hugeicons> (Iconify prefix `hugeicons`, the free stroke-rounded
set, MIT license) and add it: a case to `Icone`, named for what it shows, and the icon's path data
to `Icone+Paths.swift`, both in alphabetical order. Copy each `<path>`'s `d` as is and write a
`<circle>`, `<ellipse>` or `<rect>` as path data, so the artwork stays the collection's own. Check
that it is not already here under another name first.

## Hugeicons

The `Hugeicons` library is the whole collection, every icon icones.js.org lists: `Hugeicon.home01`
is `hugeicons:home-01`, named in camel case (`_3dMove` when a name starts with a digit, `…Alt`
for the few that differ from another only by a hyphen). Draw one with `HugeiconView(.home01)`,
`NSImage.hugeiconTemplate(.home01)` for a menu, or `Hugeicon.home01.draw(in:color:)` in a view that
draws itself; `NoraUI`'s `Icon` draws them. `Hugeicon(symbolName: "checkmark")` is the one for
a name an `Icone` goes by. Its path data is a resource of that library alone, an icon to a line so
that each is read only when it is drawn; an app carries it only if it links it.
`make icons` writes `Hugeicon+Names.swift` and the resource from the version of
`@iconify-json/hugeicons` pinned in `scripts/package.json`; never edit them by hand.
