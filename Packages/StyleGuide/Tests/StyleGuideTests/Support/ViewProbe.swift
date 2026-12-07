import StyleGuide
import SwiftUI
import Testing
import UIKit

/// Measures and renders views for the component tests.
@MainActor
enum ViewProbe {
    /// The width of the phone the components are laid out for.
    static let width: CGFloat = 390

    /// A colour no token uses, drawn behind the view under test, so that a
    /// transparent area can be told from a white one.
    static let backdrop = [255, 0, 255]

    /// The size the view takes when it is offered `width`.
    static func size(_ view: some View, width: CGFloat = width, textSize: DynamicTypeSize = .large) -> CGSize {
        UIHostingController(rootView: view.dynamicTypeSize(textSize))
            .sizeThatFits(in: CGSize(width: width, height: 100_000))
    }

    /// The view drawn in the light appearance at the default text size.
    static func bitmap(of view: some View, width: CGFloat = width) throws -> Bitmap {
        let renderer = ImageRenderer(
            content: view
                .background(Color(red: 1, green: 0, blue: 1))
                .environment(\.colorScheme, .light)
                .dynamicTypeSize(.large)
        )
        renderer.proposedSize = ProposedViewSize(width: width, height: nil)
        renderer.scale = Bitmap.scale
        let image = try #require(renderer.cgImage)
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: image.width * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return Bitmap(width: image.width, height: image.height, pixels: pixels)
    }

    /// The token's colour in the light appearance, as it looks on `surface`.
    static func components(of token: Palette, over surface: [Int] = [255, 255, 255]) -> [Int] {
        var environment = EnvironmentValues()
        environment.colorScheme = .light
        let color = token.color.resolve(in: environment)
        let channels = [color.red, color.green, color.blue]
        return zip(channels, surface).map { channel, under in
            Int((Double(channel) * 255 * Double(color.opacity) + Double(under) * Double(1 - color.opacity)).rounded())
        }
    }

    /// The largest difference between two colours in any channel.
    nonisolated static func distance(_ first: [Int], _ second: [Int]) -> Int {
        zip(first, second).map { abs($0 - $1) }.max() ?? 0
    }

    static func isClose(_ first: CGFloat, _ second: CGFloat) -> Bool {
        abs(first - second) < 1
    }
}

/// The pixels of a rendered view, addressed in points from its top-left corner.
struct Bitmap {
    static let scale: CGFloat = 3

    let width: Int
    let height: Int
    let pixels: [UInt8]

    var size: CGSize { CGSize(width: CGFloat(width) / Self.scale, height: CGFloat(height) / Self.scale) }
    var midY: CGFloat { size.height / 2 }

    func color(x: CGFloat, y: CGFloat) -> [Int] {
        let column = min(max(Int(x * Self.scale), 0), width - 1)
        let row = min(max(Int(y * Self.scale), 0), height - 1)
        let offset = (row * width + column) * 4
        return [Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2])]
    }

    /// How many pixels have this colour.
    func count(of color: [Int], tolerance: Int = 3) -> Int {
        stride(from: 0, to: pixels.count, by: 4).count { offset in
            abs(Int(pixels[offset]) - color[0]) <= tolerance
                && abs(Int(pixels[offset + 1]) - color[1]) <= tolerance
                && abs(Int(pixels[offset + 2]) - color[2]) <= tolerance
        }
    }

    /// Whether any pixel has this colour.
    func contains(_ color: [Int], tolerance: Int = 3) -> Bool {
        count(of: color, tolerance: tolerance) > 0
    }

    /// How many separate strokes of `ink` the row of pixels at `y` crosses on `surface`.
    func strokes(of ink: [Int], on surface: [Int], y: CGFloat) -> Int {
        var count = 0
        var isInsideStroke = false
        for column in 0 ..< width {
            let pixel = color(x: CGFloat(column) / Self.scale, y: y)
            let isInk = ViewProbe.distance(pixel, ink) < ViewProbe.distance(pixel, surface)
            if isInk, !isInsideStroke { count += 1 }
            isInsideStroke = isInk
        }
        return count
    }

    /// Whether the pixel at this point has this colour.
    func has(_ color: [Int], x: CGFloat, y: CGFloat, tolerance: Int = 3) -> Bool {
        zip(self.color(x: x, y: y), color).allSatisfy { abs($0 - $1) <= tolerance }
    }
}
