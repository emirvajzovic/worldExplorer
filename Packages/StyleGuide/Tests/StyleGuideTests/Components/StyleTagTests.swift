import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleTagTests {
    static let text = "Swiss German"

    @Test
    func tagIsItsTextInsideTheDesignPadding() {
        let text = ViewProbe.size(StyleLabel(Self.text, typography: .label))
        let tag = ViewProbe.size(StyleTag(Self.text))
        #expect(ViewProbe.isClose(tag.width, text.width + 2 * Spacing.spacing12))
        #expect(ViewProbe.isClose(tag.height, text.height + 2 * Spacing.spacing6))
    }

    @Test
    func tagGrowsWithTheTextSize() {
        let tag = StyleTag(Self.text)
        #expect(ViewProbe.size(tag, textSize: .accessibility5).height > ViewProbe.size(tag).height)
    }

    @Test
    func longTextWrapsInsteadOfBeingCutOff() {
        let oneLine = ViewProbe.size(StyleTag(Self.text)).height
        let narrow = ViewProbe.size(StyleTag("Standard Moroccan Tamazight"), width: 120)
        #expect(narrow.width <= 120)
        #expect(narrow.height > oneLine)
    }

    @Test
    func localizedTextShowsItsText() {
        let resource = LocalizedStringResource("styleTagTests.text", defaultValue: "Swiss German")
        #expect(ViewProbe.size(StyleTag(resource)) == ViewProbe.size(StyleTag(Self.text)))
    }

    @Test
    func tagIsAChipColoredCapsuleWithPrimaryText() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleTag(Self.text))
        #expect(bitmap.has(ViewProbe.components(of: .chip), x: 6, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary)))
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
    }
}
