// swift-tools-version: 6.4
import PackageDescription

// Nora's controls and everything they are drawn with: a module for each layer, so what uses a colour
// or an icon builds no more than that.
//
//   ThemeKit, Icones, Hugeicons   colours and type, and the icons
//   ContentKit, RevealKit         what a text is made of, how it streams in, a picture being drawn
//   CodeKit, MathKit              highlighted code, diffs and file type icons; TeX
//   MarkdownKit                   Markdown with its code, tables, diagrams, pages and media
//   NoraUI                        the controls
//
// The first five also build for iOS. `swift run UIExamples` opens a window that shows each control to
// try.
let package = Package(
    name: "Nora.ui",
    platforms: [.macOS(.v14), .iOS("16.4")],
    products: [
        .library(name: "ThemeKit", targets: ["ThemeKit"]),
        .library(name: "Icones", targets: ["Icones"]),
        .library(name: "Hugeicons", targets: ["Hugeicons"]),
        .library(name: "ContentKit", targets: ["ContentKit"]),
        .library(name: "RevealKit", targets: ["RevealKit"]),
        .library(name: "CodeKit", targets: ["CodeKit"]),
        .library(name: "MathKit", targets: ["MathKit"]),
        .library(name: "MarkdownKit", targets: ["MarkdownKit"]),
        .library(name: "NoraUI", targets: ["NoraUI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/fayazara/shiki-swift.git", .upToNextMinor(from: "0.1.0")),
        .package(url: "https://github.com/mgriebling/SwiftMath.git", from: "1.7.3"),
        .package(url: "https://github.com/Lakr233/MarkdownView.git", .upToNextMinor(from: "4.8.2")),
        .package(url: "https://github.com/Lakr233/Litext.git", .upToNextMinor(from: "3.6.2")),
        .package(url: "https://github.com/lukilabs/beautiful-mermaid-swift.git", .upToNextMinor(from: "1.0.4")),
        .package(url: "https://github.com/2389-research/MermaidKit.git", .upToNextMinor(from: "2.2.0")),
    ],
    targets: [
        .target(name: "ThemeKit"),
        .target(name: "Icones", exclude: ["README.md"]),
        .target(name: "Hugeicons", dependencies: ["Icones"], resources: [.copy("Resources/hugeicons.json")]),
        .target(name: "ContentKit"),
        .target(name: "RevealKit", dependencies: ["ContentKit", "ThemeKit"], resources: [.copy("Shaders")]),
        .target(
            name: "CodeKit",
            dependencies: ["ThemeKit", "Hugeicons", .product(name: "Shiki", package: "shiki-swift")],
            resources: [.copy("Resources/CodeThemes"), .copy("Resources/languages.json"), .copy("Resources/Shiki-LICENSE"),
                .copy("Resources/Catppuccin-LICENSE")]
        ),
        .target(
            name: "MathKit",
            dependencies: [.product(name: "SwiftMath", package: "SwiftMath")],
            resources: [.copy("Resources/SwiftMath-LICENSE")]
        ),
        .target(
            name: "MarkdownKit",
            dependencies: [
                "MathKit", "ContentKit", "RevealKit", "Hugeicons", "ThemeKit", "CodeKit",
                .product(name: "MarkdownView", package: "MarkdownView"),
                .product(name: "MarkdownParser", package: "MarkdownView"),
                .product(name: "Litext", package: "Litext"),
                .product(name: "LitextAnimation", package: "Litext"),
                .product(name: "BeautifulMermaid", package: "beautiful-mermaid-swift"),
                .product(name: "MermaidRender", package: "MermaidKit"),
            ],
            resources: [
                .copy("Resources/RichContent"), .copy("Resources/NativeRenderingLicenses"),
                .copy("Resources/LobeHub-UI-LICENSE"),
            ]
        ),
        .target(
            name: "NoraUI",
            dependencies: ["ThemeKit", "Hugeicons", "ContentKit", "CodeKit", "MarkdownKit", "MathKit"],
            resources: [
                .process("ProgressiveBlur/ProgressiveBlur.metal"),
                .process("EmojiPicker/Emoji.json"),
            ]
        ),
        .executableTarget(name: "UIExamples", dependencies: ["NoraUI", "ThemeKit", "Hugeicons"]),
        .testTarget(name: "ThemeKitTests", dependencies: ["ThemeKit"]),
        .testTarget(name: "IconesTests", dependencies: ["Icones", "Hugeicons"]),
        .testTarget(name: "ContentKitTests", dependencies: ["ContentKit"]),
        .testTarget(name: "CodeKitTests", dependencies: ["CodeKit", "ThemeKit"]),
        .testTarget(name: "MathKitTests", dependencies: ["MathKit"]),
        .testTarget(name: "MarkdownKitTests", dependencies: ["MarkdownKit", "ContentKit", "ThemeKit", "CodeKit"]),
        .testTarget(name: "NoraUITests", dependencies: ["NoraUI"]),
    ],
    swiftLanguageModes: [.v6]
)
