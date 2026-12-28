import AppKit
import SwiftUI
import ThemeKit
import NoraUI

/// Image, laid out as LobeHub UI documents it: the playground, a gallery, the fallback, actions, a
/// larger picture for the viewer, zooming deep, the zoom it opens at and a control of your own in
/// the toolbar, then how the viewer is used and the parameters.
struct ImageExample: View {
    @State private var alt = "Image"
    @State private var preview = true
    @State private var variant = ImageVariant.filled

    private static let frame = "https://picsum.photos/id/1015/480/480"
    private static let photos: [(alt: String, id: Int)] = [
        ("Canyon river", 1016), ("Foggy mountains", 1018), ("Waterfall", 1039), ("Coastline", 1043),
    ]

    private static func photo(_ id: Int, _ width: Int, _ height: Int) -> ImageSource {
        .address("https://picsum.photos/id/\(id)/\(width)/\(height)")
    }

    var body: some View {
        ExamplePage(
            title: "Image",
            summary: "A picture with a viewer to zoom and move around in, actions over it, and three looks."
        ) {
            ExampleBlock(title: "Default", code: ImageCode.basic(preview: preview, variant: variant)) {
                ExampleTextControl(name: "alt", value: $alt)
                ExampleControl(name: "preview", value: $preview)
                ExampleControl(name: "variant", values: ImageVariant.allCases, value: $variant)
            } content: {
                NoraUI.Image(.address(Self.frame), alt: alt, variant: variant, preview: preview ? .on() : .off)
                    .frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Gallery",
                note: "Images inside an ImagePreviewGroup open together, with arrows, a counter and the ← and → keys.",
                code: ImageCode.gallery
            ) {
                ImagePreviewGroup {
                    HStack(spacing: 8) {
                        ForEach(Self.photos, id: \.id) { photo in
                            NoraUI.Image(Self.photo(photo.id, 1200, 800), alt: photo.alt, width: 120, height: 80)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Fallback", code: ImageCode.fallback) {
                NoraUI.Image("https://error", width: 256, height: 256).frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Loading", code: ImageCode.loading) {
                NoraUI.Image(nil, width: 320, height: 200, isLoading: true).frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Custom Actions", code: ImageCode.actions) {
                NoraUI.Image(.address(Self.frame)) {
                    ActionIcon(icon: .delete02, title: "Delete", variant: .filled, danger: true, glass: true)
                }
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Dual Source Preview",
                note: "The thumbnail stays light: the viewer opens with it at once, and options.src takes its place once it has loaded.",
                code: ImageCode.dualSource
            ) {
                NoraUI.Image(
                    Self.photo(1015, 480, 320), alt: "Mountain lake", width: 320,
                    preview: .on(ImagePreviewOptions(src: Self.photo(1015, 1920, 1280)))
                )
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Deep Zoom", note: "maxScale lets a large picture be zoomed further, here to 16 times the fitted size.",
                code: ImageCode.deepZoom
            ) {
                NoraUI.Image(
                    "https://upload.wikimedia.org/wikipedia/commons/0/0d/Great_Wave_off_Kanagawa2.jpg",
                    alt: "The Great Wave off Kanagawa", width: 320, preview: .on(ImagePreviewOptions(maxScale: 16))
                )
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Default Zoom",
                note: "auto opens a picture at 100% when that shows more than fitting it does and is at most autoZoomThreshold times as large, so a screenshot can be read; else it is fitted.",
                code: ImageCode.defaultZoom
            ) {
                HStack(alignment: .top, spacing: 16) {
                    sample("1600 × 1067, auto", Self.photo(1067, 1600, 1067), .auto)
                    sample("1600 × 1067, fit", Self.photo(1067, 1600, 1067), .fit)
                    sample("4000 × 2667, actual", Self.photo(1024, 4000, 2667), .actual)
                }
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Toolbar Addon", code: ImageCode.toolbarAddon) {
                NoraUI.Image(
                    Self.photo(1025, 1200, 800), alt: "Pug wrapped in a blanket", width: 320,
                    preview: .on(ImagePreviewOptions(toolbarAddon: AnyView(
                        ActionIcon(icon: .linkSquare02, title: "Open original") {
                            URL(string: "https://picsum.photos/id/1025/1200/800").map { _ = NSWorkspace.shared.open($0) }
                        }
                    )))
                )
                .frame(maxWidth: .infinity)
            }
            ImageAPIs()
        }
    }

    private func sample(_ caption: String, _ source: ImageSource, _ zoom: ImageDefaultZoom) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            NoraUI.Image(source, alt: caption, width: 160, height: 107, preview: .on(ImagePreviewOptions(defaultZoom: zoom)))
            NoraUI.Text(caption, type: .secondary, fontSize: 12)
        }
    }
}

private struct ImageAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("In the viewer", size: 18)
            note("Scroll up, pinch or double-click to zoom in where the pointer is, and drag to move around. + and - zoom too, and 0 goes back to how it opened.")
            note("A click beside the picture closes it, as do a click on a picture left as it opened, and scrolling down while it is fitted. Escape first puts a zoomed or turned picture back, then closes.")
            note("The controls go once the pointer has been still for two seconds. Going to another picture turns it back and opens it at its own zoom.")
            heading("APIs", size: 18)
            heading("Image")
            APITable(rows: [
                .init(property: "src", description: "A web address, a file's path, a data URI, an NSImage, or an ImageProvider that gets its bytes", type: "ImageSource?", defaultValue: "-"),
                .init(property: "alt", description: "What it shows, for those who cannot see it", type: "String", defaultValue: "\"\""),
                .init(property: "width, height, size", description: "Its size; with one of them the other follows the picture, and size is both", type: "CGFloat?", defaultValue: "the picture's"),
                .init(property: "minWidth, minHeight, maxWidth, maxHeight", description: "Its limits; it is never wider than the room there is", type: "CGFloat?", defaultValue: "-"),
                .init(property: "objectFit", description: "How it sits in a box of another shape", type: ".cover | .contain", defaultValue: ".cover"),
                .init(property: "variant", description: "What is behind and around it", type: ".borderless | .filled | .outlined", defaultValue: ".filled"),
                .init(property: "isLoading", description: "A placeholder in its place", type: "Bool", defaultValue: "false"),
                .init(property: "preview", description: "Whether a click opens it in the viewer, and how it shows there; else its group's", type: "ImagePreviewSetting?", defaultValue: "true"),
                .init(property: "actions", description: "Controls over its top right corner, under the pointer", type: "some View", defaultValue: "-"),
                .init(property: "alwaysShowActions", description: "Keeps actions in sight", type: "Bool", defaultValue: "false"),
                .init(property: "onClick", description: "Called as it is clicked", type: "() -> Void", defaultValue: "-"),
                .init(property: "onError", description: "Called when it does not load", type: "(Error) -> Void", defaultValue: "-"),
            ])
            heading("ImagePreviewGroup")
            APITable(rows: [
                .init(property: "enable", description: "False leaves each image to itself", type: "Bool", defaultValue: "true"),
                .init(property: "preview", description: "How the images show in the viewer; an image's own setting wins, its options laid over these", type: "ImagePreviewSetting?", defaultValue: "-"),
            ])
            heading("ImagePreviewOptions")
            APITable(rows: [
                .init(property: "src", description: "A larger picture, which takes the thumbnail's place once it has loaded", type: "ImageSource?", defaultValue: "-"),
                .init(property: "defaultZoom", description: "The scale it opens at", type: ".auto | .actual | .fit", defaultValue: ".auto"),
                .init(property: "autoZoomThreshold", description: "How many times the fitted size it may be and still open at 100% under auto", type: "CGFloat", defaultValue: "2"),
                .init(property: "maxScale", description: "The most it can be zoomed, against the fitted size", type: "CGFloat", defaultValue: "8"),
                .init(property: "fetchImage", description: "Gets its bytes for copying and downloading", type: "(ImageSource) async throws -> Data", defaultValue: "-"),
                .init(property: "onDownload", description: "Takes the place of saving it to a file", type: "(ImageSource) async throws -> Void", defaultValue: "-"),
                .init(property: "onOpenChange", description: "Told as the viewer opens and closes", type: "(Bool) -> Void", defaultValue: "-"),
                .init(property: "toolbarAddon", description: "Controls of your own at the end of the toolbar", type: "AnyView?", defaultValue: "-"),
            ])
            heading("ImagePreview")
            note("Opens the viewer for a picture that Image does not draw, such as one in an AppKit view: keep an ImagePreview, and call open with the items, the one to begin with, and the views they grow from.")
        }
    }

    private func heading(_ text: String, size: CGFloat = 15) -> some View {
        SwiftUI.Text(text).font(.app(size: size, weight: size > 15 ? .bold : .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
