import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleFilterChipTests {
    static let title = "Favorites"

    // MARK: - Layout

    @Test(arguments: [true, false])
    func chipIsItsTitleInsideTheDesignPadding(isSelected: Bool) {
        let title = ViewProbe.size(StyleLabel(Self.title, typography: .labelEmphasized))
        let chip = ViewProbe.size(StyleFilterChip(Self.title, isSelected: isSelected) {})
        #expect(ViewProbe.isClose(chip.width, title.width + 2 * Spacing.spacing16))
        #expect(ViewProbe.isClose(chip.height, title.height + 2 * Spacing.spacing14))
    }

    /// The chip is a control: it must be at least 44 points tall to be hit.
    @Test
    func chipIsTallEnoughToTap() {
        #expect(ViewProbe.size(StyleFilterChip(Self.title, isSelected: false) {}).height >= 44)
    }

    @Test
    func iconSitsBesideTheTitle() {
        let plain = ViewProbe.size(StyleFilterChip(Self.title, isSelected: false) {})
        let withIcon = ViewProbe.size(StyleFilterChip(Self.title, icon: .starFilled, isSelected: false) {})
        #expect(withIcon.width > plain.width + Spacing.spacing6)
        #expect(ViewProbe.isClose(withIcon.height, plain.height))
    }

    @Test
    func chipGrowsWithTheTextSize() {
        let chip = StyleFilterChip(Self.title, icon: .starFilled, isSelected: true) {}
        let large = ViewProbe.size(chip)
        let largest = ViewProbe.size(chip, textSize: .accessibility5)
        #expect(largest.height > large.height)
        #expect(largest.width <= ViewProbe.width)
    }

    @Test
    func localizedTitleShowsItsText() {
        let resource = LocalizedStringResource("styleFilterChipTests.title", defaultValue: "Favorites")
        let localized = ViewProbe.size(StyleFilterChip(resource, isSelected: true) {})
        #expect(localized == ViewProbe.size(StyleFilterChip(Self.title, isSelected: true) {}))
    }

    // MARK: - Appearance

    @Test
    func selectedChipIsAnAccentCapsuleWithItsContentInTextOnAccent() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleFilterChip(Self.title, icon: .starFilled, isSelected: true) {})
        #expect(bitmap.has(ViewProbe.components(of: .accent), x: 6, y: bitmap.midY))
        #expect(bitmap.has(ViewProbe.components(of: .accent), x: 0.5, y: bitmap.midY, tolerance: 12))
        #expect(bitmap.contains(ViewProbe.components(of: .textOnAccent)))
        #expect(!bitmap.contains(ViewProbe.components(of: .textPrimary)))
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
    }

    @Test
    func unselectedChipIsACardCapsuleWithAControlBorderAndPrimaryContent() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleFilterChip(Self.title, icon: .starFilled, isSelected: false) {})
        #expect(bitmap.has(ViewProbe.components(of: .card), x: 6, y: bitmap.midY))
        #expect(bitmap.has(ViewProbe.components(of: .controlBorder), x: 0.5, y: bitmap.midY, tolerance: 12))
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary)))
        #expect(!bitmap.contains(ViewProbe.components(of: .accent)))
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
    }
}
