import StyleGuide
import SwiftUI
import Testing

// `Tag` is also the name of a type in the Testing library, so it is spelled
// with its module here.
@MainActor
@Suite
struct TagTests {
    static let text = "Swiss German"

    @Test
    func tagIsItsTextInsideTheDesignPadding() {
        let text = ViewProbe.size(StyleLabel(Self.text, typography: .label))
        let tag = ViewProbe.size(StyleGuide.Tag(Self.text))
        #expect(ViewProbe.isClose(tag.width, text.width + 2 * Spacing.spacing12))
        #expect(ViewProbe.isClose(tag.height, text.height + 2 * Spacing.spacing6))
    }

    @Test
    func tagGrowsWithTheTextSize() {
        let tag = StyleGuide.Tag(Self.text)
        #expect(ViewProbe.size(tag, textSize: .accessibility5).height > ViewProbe.size(tag).height)
    }

    @Test
    func longTextWrapsInsteadOfBeingCutOff() {
        let oneLine = ViewProbe.size(StyleGuide.Tag(Self.text)).height
        let narrow = ViewProbe.size(StyleGuide.Tag("Standard Moroccan Tamazight"), width: 120)
        #expect(narrow.width <= 120)
        #expect(narrow.height > oneLine)
    }

    @Test
    func localizedTextShowsItsText() {
        let resource = LocalizedStringResource("tagTests.text", defaultValue: "Swiss German")
        #expect(ViewProbe.size(StyleGuide.Tag(resource)) == ViewProbe.size(StyleGuide.Tag(Self.text)))
    }

    @Test
    func tagIsAChipColoredCapsuleWithPrimaryText() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleGuide.Tag(Self.text))
        #expect(bitmap.has(ViewProbe.components(of: .chip), x: 6, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary)))
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
    }
}
