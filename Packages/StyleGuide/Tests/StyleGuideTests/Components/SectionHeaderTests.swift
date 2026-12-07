import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct SectionHeaderTests {
    static let title = "Bordering countries · 9"

    @Test
    func headerIsItsTitleInUppercaseInTheOverlineToken() {
        let reference = StyleLabel("BORDERING COUNTRIES · 9", typography: .overline)
        #expect(ViewProbe.size(SectionHeader(Self.title)) == ViewProbe.size(reference))
    }

    @Test
    func uppercaseChangesTheWidth() {
        let asWritten = StyleLabel(Self.title, typography: .overline)
        #expect(ViewProbe.size(SectionHeader(Self.title)).width > ViewProbe.size(asWritten).width)
    }

    @Test
    func headerIsDrawnInTextSecondary() throws {
        let bitmap = try ViewProbe.bitmap(of: SectionHeader("████").background(Color.white))
        #expect(bitmap.contains(ViewProbe.components(of: .textSecondary)))
        #expect(!bitmap.contains(ViewProbe.components(of: .textPrimary)))
    }

    @Test
    func headerGrowsWithTheTextSize() {
        let header = SectionHeader(Self.title)
        #expect(ViewProbe.size(header, textSize: .accessibility5).height > ViewProbe.size(header).height)
    }

    @Test
    func longTitleWrapsInsteadOfBeingCutOff() {
        let oneLine = ViewProbe.size(SectionHeader("A")).height
        let narrow = ViewProbe.size(SectionHeader("4 saved · available offline"), width: 120)
        #expect(narrow.width <= 120)
        #expect(narrow.height >= oneLine * 2)
    }

    @Test
    func localizedTitleShowsItsText() {
        let resource = LocalizedStringResource("sectionHeaderTests.title", defaultValue: "Bordering countries · 9")
        #expect(ViewProbe.size(SectionHeader(resource)) == ViewProbe.size(SectionHeader(Self.title)))
    }
}
