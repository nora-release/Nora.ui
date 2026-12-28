import Hugeicons
import SwiftUI
import ThemeKit
import UniformTypeIdentifiers

/// Takes a picture and crops it to a square, after LobeHub UI's AvatarUploader.
struct AvatarUploader: View {
    let side: CGFloat
    let shape: AvatarShape
    let texts: EmojiPickerTexts
    /// Given the crop as a PNG.
    let onCrop: (Data) -> Void

    @State private var crop: AvatarCrop?
    @State private var refused = false

    var body: some View {
        VStack(spacing: 8) {
            if crop == nil { dragger } else { editor }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
    }

    private var dragger: some View {
        UploadDragger(onFiles: take) {
            VStack(spacing: 16) {
                Icon(.imageUpload, size: 48, color: .textTertiary)
                NoraUI.Text(refused ? texts.fileTypeError : texts.draggerDesc, type: refused ? .danger : .secondary, align: .center)
                HStack(spacing: 4) {
                    ForEach(["JPG", "PNG", "GIF", "WEBP"], id: \.self) { Tag($0) }
                }
            }
            .frame(width: side, height: side)
        }
    }

    private var editor: some View {
        VStack(spacing: 8) {
            if let crop {
                AvatarCropper(crop: crop, side: side, shape: shape) { self.crop?.offset = $0 }
            }
            HStack(spacing: 8) {
                NoraUI.Button(icon: .arrowLeft01) { crop = nil }
                NoraUI.Button(texts.uploadBtn, variant: .primary, block: true) {
                    if let picture = crop?.png(side: side) { onCrop(picture) }
                }
            }
            .frame(width: side)
        }
    }

    private func take(_ files: [URL]) {
        guard let file = files.first else { return }
        Task {
            let picture = try? await ImageLoader.load(ImageSource(file)).picture(upTo: 2048)
            refused = picture == nil
            crop = picture.map { AvatarCrop(picture: $0) }
        }
    }
}

/// Which square of a picture is kept: it is as large as fits, and moves along the picture's longer way.
struct AvatarCrop {
    let picture: CGImage
    /// How far the picture is moved from the middle, in the square's own sides.
    var offset = CGSize.zero

    /// The picture's size, in the square's sides, as it covers it.
    var size: CGSize {
        let short = CGFloat(min(picture.width, picture.height))
        return CGSize(width: CGFloat(picture.width) / short, height: CGFloat(picture.height) / short)
    }

    /// `offset` with no edge of the picture inside the square.
    func clamped(_ offset: CGSize) -> CGSize {
        let room = CGSize(width: (size.width - 1) / 2, height: (size.height - 1) / 2)
        return CGSize(
            width: min(max(offset.width, -room.width), room.width),
            height: min(max(offset.height, -room.height), room.height)
        )
    }

    func png(side: CGFloat) -> Data? {
        let pixels = Int(side)
        guard let context = CGContext(
            data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.interpolationQuality = .high
        let drawn = CGSize(width: size.width * side, height: size.height * side)
        // Up is up here, and down in a view.
        context.draw(picture, in: CGRect(
            x: (side - drawn.width) / 2 + offset.width * side, y: (side - drawn.height) / 2 - offset.height * side,
            width: drawn.width, height: drawn.height
        ))
        return context.makeImage().flatMap { NSBitmapImageRep(cgImage: $0).representation(using: .png, properties: [:]) }
    }
}

/// The picture under the square, moved by dragging it.
private struct AvatarCropper: View {
    let crop: AvatarCrop
    let side: CGFloat
    let shape: AvatarShape
    let onMove: (CGSize) -> Void

    @State private var start: CGSize?

    var body: some View {
        SwiftUI.Image(decorative: crop.picture, scale: 1)
            .resizable()
            .frame(width: crop.size.width * side, height: crop.size.height * side)
            .offset(x: crop.offset.width * side, y: crop.offset.height * side)
            .frame(width: side, height: side)
            .clipped()
            .overlay {
                if shape == .circle {
                    // What the avatar leaves out.
                    Rectangle().fill(Color.inkBlack.opacity(0.5))
                        .reverseMask { Circle() }
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { drag in
                        let from = start ?? crop.offset
                        start = from
                        onMove(crop.clamped(CGSize(
                            width: from.width + drag.translation.width / side, height: from.height + drag.translation.height / side
                        )))
                    }
                    .onEnded { _ in start = nil }
            )
            .onHover { inside in
                if inside { NSCursor.openHand.push() } else { NSCursor.pop() }
            }
            .accessibilityLabel("Drag to move the picture")
    }
}

private extension View {
    func reverseMask(@ViewBuilder _ hole: () -> some View) -> some View {
        mask {
            Rectangle().overlay { hole().blendMode(.destinationOut) }.compositingGroup()
        }
    }
}
