import StyleGuide
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite
struct StyleLabelTests {
    static let sample = "Federal Republic of Germany"

    // MARK: - Typography

    @Test(arguments: Typography.allCases)
    func labelIsSetInItsTypographyToken(token: Typography) {
        let reference = Text(verbatim: Self.sample).font(token.font).tracking(token.tracking)
        #expect(Self.size(StyleLabel(Self.sample, typography: token)) == Self.size(reference))
    }

    @Test
    func trackingWidensTheOverline() {
        let untracked = Text(verbatim: Self.sample).font(Typography.overline.font)
        #expect(Self.size(StyleLabel(Self.sample, typography: .overline)).width > Self.size(untracked).width)
    }

    @Test(arguments: Typography.allCases)
    func labelGrowsWithTheTextSize(token: Typography) {
        let label = StyleLabel(Self.sample, typography: token)
        #expect(Self.size(label, textSize: .accessibility5).height > Self.size(label, textSize: .large).height)
    }

    @Test
    func longTextWrapsInsteadOfBeingCutOff() {
        let oneLine = Self.size(StyleLabel("Germany", typography: .body)).height
        let narrow = Self.size(StyleLabel(Self.sample, typography: .body), width: 120)
        #expect(narrow.width <= 120)
        #expect(narrow.height >= oneLine * 2)
    }

    // MARK: - Text

    /// A `String` is data — a country name, a number — and is shown as it is,
    /// never read as Markdown or as a localisation key.
    @Test
    func stringIsShownExactlyAsGiven() {
        let text = "**Åland** _Islands_"
        let label = Self.size(StyleLabel(text, typography: .body))
        #expect(label == Self.size(Text(verbatim: text).font(Typography.body.font)))
        #expect(label.width > Self.size(Text(LocalizedStringKey(text)).font(Typography.body.font)).width)
    }

    /// A string-catalog entry is resolved by the label.
    @Test
    func localizedResourceShowsItsText() {
        let resource = LocalizedStringResource("styleLabelTests.sample", defaultValue: "Federal Republic of Germany")
        let label = StyleLabel(resource, typography: .bodySmall)
        #expect(Self.size(label) == Self.size(StyleLabel(Self.sample, typography: .bodySmall)))
    }

    // MARK: - Colour

    @Test(arguments: [Palette.textPrimary, .textSecondary, .accent, .accentOnSoft, .favorite, .warningText])
    func labelIsDrawnInItsColorToken(token: Palette) throws {
        let ink = try Self.inkColor(of: StyleLabel("████", typography: .titleLarge, color: token))
        #expect(Self.distance(ink, Self.components(of: token)) <= 3)
    }

    @Test
    func colorDefaultsToTextPrimary() throws {
        let ink = try Self.inkColor(of: StyleLabel("████", typography: .titleLarge))
        #expect(Self.distance(ink, Self.components(of: .textPrimary)) <= 3)
    }

    /// Letter case is not part of a token: the caller sets it from outside.
    @Test
    func callerCanChangeTheLetterCase() {
        let label = StyleLabel("section", typography: .overline)
        #expect(Self.size(label.textCase(.uppercase)).width > Self.size(label).width)
    }

    // MARK: - Helpers

    static func size(_ view: some View, width: CGFloat = ViewProbe.width, textSize: DynamicTypeSize = .large) -> CGSize {
        ViewProbe.size(view, width: width, textSize: textSize)
    }

    /// The colour of the text: the pixel farthest from the white the label is drawn on.
    static func inkColor(of label: some View) throws -> [Int] {
        let renderer = ImageRenderer(
            content: label.padding().background(Color.white).environment(\.colorScheme, .light)
        )
        renderer.scale = 1
        let image = try #require(renderer.cgImage)
        let (width, height) = (image.width, image.height)
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        var ink = [255, 255, 255]
        for offset in stride(from: 0, to: pixels.count, by: 4) {
            let pixel = [Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2])]
            if distance(pixel, [255, 255, 255]) > distance(ink, [255, 255, 255]) { ink = pixel }
        }
        return ink
    }

    static func components(of token: Palette) -> [Int] {
        ViewProbe.components(of: token)
    }

    static func distance(_ first: [Int], _ second: [Int]) -> Int {
        ViewProbe.distance(first, second)
    }
}
