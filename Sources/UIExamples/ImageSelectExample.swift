import AppKit
import SwiftUI
import ThemeKit
import NoraUI

/// ImageSelect, laid out as LobeHub UI documents it: the demo, then one with icons, one of pictures
/// alone that take more than a line, and its parameters.
struct ImageSelectExample: View {
    var body: some View {
        ExamplePage(title: "ImageSelect", summary: "Choosing one from a row of pictures, for what is easier seen than read.") {
            ExampleBlock(title: "Default", code: ImageSelectCode.basic) {
                ImageSelectDemo().frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Icons",
                note: "An icon stands before the label. A picture is 144 by 86 unless you say otherwise, and may be a web address, a file or, as here, an NSImage.",
                code: ImageSelectCode.icons
            ) {
                ImageSelectAppearanceDemo().frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Pictures alone",
                note: "The label can be left out; a tooltip then says alt, what the picture shows. Pictures there is no room for go on to another line.",
                code: ImageSelectCode.photos
            ) {
                ImageSelect(options: ImageSelectPhoto.options, defaultValue: 1015, width: 120, height: 80, gap: 12)
                    .frame(maxWidth: 420)
                    .frame(maxWidth: .infinity)
            }
            ImageSelectAPIs()
        }
    }
}

private struct ImageSelectDemo: View {
    @State private var active = "a"

    var body: some View {
        ImageSelect(
            options: [
                ImageSelectItem(value: "a", label: "A", img: .address("https://picsum.photos/id/1025/172/172")),
                ImageSelectItem(value: "b", label: "B", img: .address("https://picsum.photos/id/1074/172/172")),
            ],
            value: $active,
            width: 86,
            height: 86
        )
    }
}

private struct ImageSelectAppearanceDemo: View {
    @State private var options = [
        ImageSelectItem(value: Appearance.light, label: "Light", img: ImageSelectSketch(appearance: .light).picture, icon: .sun03),
        ImageSelectItem(value: Appearance.dark, label: "Dark", img: ImageSelectSketch(appearance: .dark).picture, icon: .moon02),
        ImageSelectItem(value: Appearance.system, label: "Auto", img: ImageSelectSketch(appearance: .system).picture, icon: .computer),
    ]
    @State private var appearance = Appearance.system

    var body: some View {
        ImageSelect(options: options, value: $appearance)
    }
}

/// A small window in the theme's colours: light, dark, or half of each.
private struct ImageSelectSketch: View {
    let appearance: Appearance

    var body: some View {
        ZStack {
            window.environment(\.colorScheme, appearance == .dark ? .dark : .light)
            if appearance == .system {
                window.environment(\.colorScheme, .dark).mask(alignment: .trailing) { Rectangle().frame(width: 72) }
            }
        }
        .frame(width: 144, height: 86)
    }

    var picture: ImageSource {
        let renderer = ImageRenderer(content: self)
        renderer.scale = 2
        return .image(renderer.nsImage ?? NSImage())
    }

    private var window: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach([20, 14, 18] as [CGFloat], id: \.self) { line($0) }
            }
            .padding(10)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Color.themed { $0.content.layoutBackground })
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(Color.themed { $0.content.primary }).frame(width: 34, height: 10)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                ForEach([64, 78, 50] as [CGFloat], id: \.self) { line($0) }
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color.themed { $0.content.surface })
        }
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.themed { $0.content.strongBorder }, lineWidth: 1)
        }
    }

    private func line(_ width: CGFloat) -> some View {
        Capsule().fill(Color.themed { $0.content.controlActive }).frame(width: width, height: 5)
    }
}

private enum ImageSelectPhoto {
    static let options = [
        (1015, "Fjord"), (1016, "Red canyon"), (1018, "Green hills in fog"), (1025, "Pug wrapped in a blanket"),
        (1039, "Waterfall"), (1043, "River below cliffs"),
    ].map { id, alt in
        ImageSelectItem(value: id, img: .address("https://picsum.photos/id/\(id)/240/160"), alt: alt)
    }
}

private struct ImageSelectAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("ImageSelect")
            APITable(rows: [
                .init(property: "options", description: "The pictures", type: "[ImageSelectItem<Value>]", defaultValue: "-"),
                .init(property: "value", description: "The chosen value (controlled)", type: "Binding<Value>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial value (uncontrolled); none is chosen without it", type: "Value?", defaultValue: "-"),
                .init(property: "width", description: "Each picture's width", type: "CGFloat", defaultValue: "144"),
                .init(property: "height", description: "Each picture's height", type: "CGFloat", defaultValue: "86"),
                .init(property: "objectFit", description: "How a picture of another shape sits in it", type: ".cover | .contain", defaultValue: ".cover"),
                .init(property: "gap", description: "Between the pictures", type: "CGFloat", defaultValue: "16"),
                .init(property: "onChange", description: "Called with the new value", type: "(Value) -> Void", defaultValue: "-"),
            ])
            heading("ImageSelectItem")
            APITable(rows: [
                .init(property: "value", description: "Unique identifier for the option", type: "Value", defaultValue: "-"),
                .init(property: "label", description: "Display text for the option", type: "String?", defaultValue: "-"),
                .init(property: "img", description: "The picture: a web address, a file's path, a data URI, or an NSImage", type: "ImageSource", defaultValue: "-"),
                .init(property: "icon", description: "Optional icon to display before the label", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "alt", description: "Alternative text for the image, read out before the label; a tooltip says it when there is no label", type: "String?", defaultValue: "-"),
            ])
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
