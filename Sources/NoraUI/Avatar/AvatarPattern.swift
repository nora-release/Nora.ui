import SwiftUI
import ThemeKit

// The generated avatars are boring-avatars' (MIT, see LICENSE), which
// LobeHub UI draws: the same name makes the same picture there and here.

/// The numbers a name makes, which pick a picture's colours and where its shapes sit.
struct AvatarSeed: Equatable {
    let number: Int

    init(_ name: String) {
        var hash: Int32 = 0
        for unit in name.utf16 {
            hash = hash &* 31 &+ Int32(unit)
        }
        number = Int(hash.magnitude)
    }

    /// The name a picture is made from, with what cannot be in an SVG's ids taken out, as LobeHub
    /// UI does; nil when none is given.
    static func name(title: String?, alt: String?, avatar: String?) -> String? {
        guard let first = [title, alt, avatar].compactMap(\.self).first(where: { !$0.isEmpty }) else { return nil }
        let name = first.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacing(/[\s"'()#\\]+/, with: "_")
        return name.isEmpty ? nil : name
    }

    private static func digit(_ number: Int, _ place: Int) -> Int {
        (0 ..< place).reduce(number) { value, _ in value / 10 } % 10
    }

    /// Whether the digit at `place`, from the last, is even.
    func isEven(_ place: Int) -> Bool { Self.digit(number, place) % 2 == 0 }

    /// Up to `range`, turned negative when the digit at `place` is even.
    func unit(times: Int = 1, _ range: Int, _ place: Int? = nil) -> Double {
        let number = number * times
        let value = Double(number % range)
        guard let place, Self.digit(number, place) % 2 == 0 else { return value }
        return -value
    }
}

/// A picture a name makes, square; the avatar cuts it to its shape.
struct AvatarPatternView: View {
    let name: String
    let variant: AvatarFallbackVariant
    let colors: [Color]

    var body: some View {
        Canvas { context, size in
            let painter = AvatarPainter(seed: AvatarSeed(name), colors: colors.isEmpty ? Self.palette : colors)
            context.scaleBy(x: size.width / painter.side(variant), y: size.height / painter.side(variant))
            painter.paint(variant, in: &context)
        }
    }

    /// Charcoal, violet, cream, yellow and orange, the same in light and dark, so that a name keeps
    /// its picture.
    static let palette = (0 ..< 5).map { index in Color.themed { $0.decor.avatar[index] } }
}

/// Draws a picture on the square the pattern was made on.
private struct AvatarPainter {
    let seed: AvatarSeed
    let colors: [Color]

    func side(_ variant: AvatarFallbackVariant) -> CGFloat {
        switch variant {
        case .beam: 36
        case .ring: 90
        default: 80
        }
    }

    func paint(_ variant: AvatarFallbackVariant, in context: inout GraphicsContext) {
        switch variant {
        case .marble: marble(&context)
        case .beam: beam(&context)
        case .pixel: pixel(&context)
        case .sunset: sunset(&context)
        case .ring: ring(&context)
        case .bauhaus: bauhaus(&context)
        case .text, .initials: break
        }
    }

    private func color(_ offset: Int) -> Color { colors[(seed.number + offset) % colors.count] }

    /// The place SVG's `translate(x y) rotate(degrees middle) scale(scale)` puts a shape.
    private func moved(_ context: GraphicsContext, x: Double, y: Double, degrees: Double, scale: Double = 1, side: CGFloat) -> GraphicsContext {
        var moved = context
        moved.translateBy(x: x + side / 2, y: y + side / 2)
        moved.rotate(by: .degrees(degrees))
        moved.translateBy(x: -side / 2, y: -side / 2)
        moved.scaleBy(x: scale, y: scale)
        return moved
    }

    // MARK: Marble

    private static let marbleBack: [CGPoint] = [
        CGPoint(x: 32.414, y: 59.35), CGPoint(x: 50.376, y: 70.5), CGPoint(x: 72.5, y: 70.5), CGPoint(x: 72.5, y: -0.5),
        CGPoint(x: 33.728, y: -0.5), CGPoint(x: 26.5, y: 13.381), CGPoint(x: 45.557, y: 40.461),
    ]
    private static let marbleFront: [CGPoint] = [
        CGPoint(x: 22.216, y: 24), CGPoint(x: 0, y: 46.75), CGPoint(x: 14.108, y: 84.879), CGPoint(x: 78, y: 86),
        CGPoint(x: 74.919, y: 26.724), CGPoint(x: 52.541, y: 30.729), CGPoint(x: 65.513, y: 50.915), CGPoint(x: 42.163, y: 78.31),
    ]

    private func marble(_ context: inout GraphicsContext) {
        context.fill(Path(CGRect(x: 0, y: 0, width: 80, height: 80)), with: .color(color(0)))
        // Both are scaled by the front one's number.
        let scale = 1.2 + seed.unit(times: 3, 4) / 10
        for (times, points) in [(2, Self.marbleBack), (3, Self.marbleFront)] {
            var layer = moved(
                context, x: seed.unit(times: times, 8, 1), y: seed.unit(times: times, 8, 2),
                degrees: seed.unit(times: times, 360, 1), scale: scale, side: 80
            )
            if times == 3 { layer.blendMode = .overlay }
            layer.clip(to: Path(CGRect(x: -8, y: -8, width: 96, height: 96)))
            layer.addFilter(.blur(radius: 7))
            layer.fill(Path { $0.addLines(points); $0.closeSubpath() }, with: .color(color(times - 1)))
        }
    }

    // MARK: Beam

    private func beam(_ context: inout GraphicsContext) {
        let side: CGFloat = 36
        let square = CGRect(x: 0, y: 0, width: side, height: side)
        context.fill(Path(square), with: .color(color(13)))

        let far = { (value: Double) in value < 5 ? value + 4 : value }
        let x = far(seed.unit(10, 1)), y = far(seed.unit(10, 2))
        let head = moved(context, x: x, y: y, degrees: seed.unit(360), scale: 1 + seed.unit(3) / 10, side: side)
        let radius = seed.isEven(1) ? side / 2 : side / 6
        head.fill(Path(roundedRect: square, cornerRadius: radius, style: .circular), with: .color(color(0)))

        let ink = GraphicsContext.Shading.color(faceColor(on: color(0), in: context.environment))
        let face = moved(
            context, x: x > 6 ? x / 2 : seed.unit(8, 1), y: y > 6 ? y / 2 : seed.unit(7, 2),
            degrees: seed.unit(10, 3), side: side
        )
        let mouth = 19 + seed.unit(3)
        if seed.isEven(2) {
            let smile = Path {
                $0.move(to: CGPoint(x: 15, y: mouth))
                $0.addCurve(
                    to: CGPoint(x: 21, y: mouth), control1: CGPoint(x: 17, y: mouth + 1), control2: CGPoint(x: 19, y: mouth + 1)
                )
            }
            face.stroke(smile, with: ink, style: StrokeStyle(lineWidth: 1, lineCap: .round))
        } else {
            var lower = face
            lower.clip(to: Path(CGRect(x: 13, y: mouth, width: 10, height: 4)))
            lower.fill(Path(ellipseIn: CGRect(x: 13, y: mouth - 3.75, width: 10, height: 7.5)), with: ink)
        }
        let spread = seed.unit(5)
        for eye in [14 - spread, 20 + spread] {
            face.fill(Path(ellipseIn: CGRect(x: eye, y: 14, width: 1.5, height: 2)), with: ink)
        }
    }

    private func faceColor(on color: Color, in environment: EnvironmentValues) -> Color {
        let color = color.resolve(in: environment)
        return color.red * 0.299 + color.green * 0.587 + color.blue * 0.114 >= 128 / 255 ? .inkBlack : .inkWhite
    }

    // MARK: Pixel

    private func pixel(_ context: inout GraphicsContext) {
        // The first row, then down each column, the even ones first.
        let columns = [0, 2, 4, 6, 1, 3, 5, 7]
        let cells = columns.map { ($0, 0) } + columns.flatMap { column in (1 ..< 8).map { (column, $0) } }
        for (index, cell) in cells.enumerated() {
            let rect = CGRect(x: cell.0 * 10, y: cell.1 * 10, width: 10, height: 10)
            context.fill(Path(rect), with: .color(colors[seed.number % (index + 1) % colors.count]))
        }
    }

    // MARK: Sunset

    private func sunset(_ context: inout GraphicsContext) {
        for half in 0 ..< 2 {
            let top = CGFloat(half) * 40
            context.fill(
                Path(CGRect(x: 0, y: top, width: 80, height: 40)),
                with: .linearGradient(
                    Gradient(colors: [color(half * 2), color(half * 2 + 1)]),
                    startPoint: CGPoint(x: 40, y: top), endPoint: CGPoint(x: 40, y: top + 40)
                )
            )
        }
    }

    // MARK: Ring

    private func ring(_ context: inout GraphicsContext) {
        let middle = CGPoint(x: 45, y: 45)
        context.fill(Path(CGRect(x: 0, y: 0, width: 90, height: 45)), with: .color(color(0)))
        context.fill(Path(CGRect(x: 0, y: 45, width: 90, height: 45)), with: .color(color(1)))
        for (radius, upper, lower) in [(38.0, 1, 2), (32, 2, 3), (26, 3, 0)] {
            for (isUpper, offset) in [(true, upper), (false, lower)] {
                let half = Path {
                    $0.addArc(center: middle, radius: radius, startAngle: .zero, endAngle: .degrees(180), clockwise: isUpper)
                    $0.closeSubpath()
                }
                context.fill(half, with: .color(color(offset)))
            }
        }
        context.fill(Path(ellipseIn: CGRect(x: 22, y: 22, width: 46, height: 46)), with: .color(color(4)))
    }

    // MARK: Bauhaus

    private func bauhaus(_ context: inout GraphicsContext) {
        let place = { (times: Int) in
            let range = 40 - (times - 1 + 17)
            return (x: seed.unit(times: times, range, 1), y: seed.unit(times: times, range, 2), degrees: seed.unit(times: times, 360))
        }
        context.fill(Path(CGRect(x: 0, y: 0, width: 80, height: 80)), with: .color(color(0)))

        let bar = place(2)
        moved(context, x: bar.x, y: bar.y, degrees: bar.degrees, side: 80)
            .fill(Path(CGRect(x: 10, y: 30, width: 80, height: seed.isEven(2) ? 80 : 10)), with: .color(color(1)))

        let circle = place(3)
        context.fill(Path(ellipseIn: CGRect(x: 24 + circle.x, y: 24 + circle.y, width: 32, height: 32)), with: .color(color(2)))

        let line = place(4)
        moved(context, x: line.x, y: line.y, degrees: line.degrees, side: 80)
            .fill(Path(CGRect(x: 0, y: 39, width: 80, height: 2)), with: .color(color(3)))
    }
}
