import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleFlowLayoutTests {
    static let tag = "Swiss German"

    static var tagSize: CGSize {
        ViewProbe.size(StyleTag(tag))
    }

    @Test
    func theGapIsTheDesigns() {
        #expect(StyleFlowLayout.gap == Spacing.spacing8)
    }

    @Test
    func viewsThatFitStandOnOneLine() {
        let size = ViewProbe.size(StyleFlowLayout {
            StyleTag(Self.tag)
            StyleTag(Self.tag)
        })
        #expect(ViewProbe.isClose(size.width, 2 * Self.tagSize.width + StyleFlowLayout.gap))
        #expect(ViewProbe.isClose(size.height, Self.tagSize.height))
    }

    @Test
    func aViewThatDoesNotFitStartsANewLine() {
        // Two tags fit the width, the third does not.
        let width = 2 * Self.tagSize.width + StyleFlowLayout.gap + 1
        let size = ViewProbe.size(StyleFlowLayout {
            StyleTag(Self.tag)
            StyleTag(Self.tag)
            StyleTag(Self.tag)
        }, width: width)
        #expect(ViewProbe.isClose(size.height, 2 * Self.tagSize.height + StyleFlowLayout.gap))
        #expect(size.width <= width)
    }

    @Test
    func aViewWiderThanALineWrapsItsText() {
        let narrow: CGFloat = 120
        let size = ViewProbe.size(StyleFlowLayout {
            StyleTag("Standard Moroccan Tamazight")
        }, width: narrow)
        #expect(size.width <= narrow)
        #expect(size.height > Self.tagSize.height)
    }

    @Test
    func nothingToLayOutTakesNoRoom() {
        #expect(ViewProbe.size(StyleFlowLayout {}) == .zero)
    }

    @Test
    func layoutGrowsWithTheTextSize() {
        let layout = StyleFlowLayout {
            StyleTag(Self.tag)
            StyleTag("French")
        }
        #expect(ViewProbe.size(layout, textSize: .accessibility5).height > ViewProbe.size(layout).height)
    }
}
