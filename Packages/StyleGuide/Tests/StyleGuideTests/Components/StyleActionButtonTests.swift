import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleActionButtonTests {
    static let title = "Try Again"

    struct VariantRow: Sendable {
        let variant: StyleActionButtonVariant
        let label: Palette
        let background: Palette?
        let border: Palette?
    }

    nonisolated static let variants = [
        VariantRow(variant: .filled, label: .textOnAccent, background: .accent, border: nil),
        VariantRow(variant: .bordered, label: .accent, background: nil, border: .accent),
        VariantRow(variant: .plain, label: .accent, background: nil, border: nil),
    ]

    // MARK: - Variants

    @Test
    func variantsAreTheDesigns() {
        #expect(StyleActionButtonVariant.allCases == [.filled, .bordered, .plain])
    }

    @Test(arguments: variants)
    func variantHasTheDesignColors(row: VariantRow) {
        #expect(row.variant.label == row.label)
        #expect(row.variant.background == row.background)
        #expect(row.variant.border == row.border)
    }

    @Test
    func filledIsTheDefaultVariant() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleActionButton(Self.title) {})
        #expect(bitmap.has(ViewProbe.components(of: .accent), x: 8, y: bitmap.midY))
    }

    // MARK: - Layout

    @Test(arguments: StyleActionButtonVariant.allCases)
    func buttonIsItsTitleInsideTheDesignPadding(variant: StyleActionButtonVariant) {
        let title = ViewProbe.size(StyleLabel(Self.title, typography: .bodyEmphasized))
        let button = ViewProbe.size(StyleActionButton(Self.title, variant: variant) {})
        #expect(ViewProbe.isClose(button.width, title.width + 2 * Spacing.spacing24))
        #expect(ViewProbe.isClose(button.height, title.height + 2 * Spacing.spacing14))
    }

    @Test
    func fullWidthButtonFillsTheWidth() {
        let button = StyleActionButton(Self.title, fullWidth: true) {}
        #expect(ViewProbe.size(button).width == ViewProbe.width)
    }

    @Test(arguments: [DynamicTypeSize.large, .xxxLarge])
    func buttonKeepsItsOwnWidthAtOrdinaryTextSizes(textSize: DynamicTypeSize) {
        let button = StyleActionButton(Self.title) {}
        #expect(ViewProbe.size(button, textSize: textSize).width < ViewProbe.width)
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility5])
    func buttonFillsTheWidthAtAccessibilityTextSizes(textSize: DynamicTypeSize) {
        let button = StyleActionButton(Self.title) {}
        #expect(ViewProbe.size(button, textSize: textSize).width == ViewProbe.width)
    }

    @Test
    func buttonGrowsWithTheTextSize() {
        let button = StyleActionButton(Self.title) {}
        #expect(ViewProbe.size(button, textSize: .accessibility5).height > ViewProbe.size(button).height)
    }

    @Test
    func longTitleWrapsInsteadOfBeingCutOff() {
        let oneLine = ViewProbe.size(StyleActionButton(Self.title) {}).height
        let narrow = ViewProbe.size(StyleActionButton("Browse all the countries of the world") {}, width: 200)
        #expect(narrow.width <= 200)
        #expect(narrow.height > oneLine)
    }

    @Test
    func longTitleWrapsAtAccessibilityTextSizes() {
        let short = ViewProbe.size(StyleActionButton(Self.title) {}, width: 326, textSize: .accessibility3)
        let long = ViewProbe.size(StyleActionButton("Browse countries") {}, width: 326, textSize: .accessibility3)
        #expect(long.width == 326)
        #expect(long.height > short.height)
    }

    @Test
    func localizedTitleShowsItsText() {
        let resource = LocalizedStringResource("styleActionButtonTests.title", defaultValue: "Try Again")
        #expect(ViewProbe.size(StyleActionButton(resource) {}) == ViewProbe.size(StyleActionButton(Self.title) {}))
    }

    // MARK: - Appearance

    @Test
    func filledButtonIsAnAccentCapsuleWithItsTitleInTextOnAccent() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleActionButton(Self.title, variant: .filled) {})
        #expect(bitmap.has(ViewProbe.components(of: .accent), x: 8, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: .textOnAccent)))
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
    }

    @Test
    func borderedButtonIsOutlinedInAccentAndNotFilled() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleActionButton(Self.title, variant: .bordered) {})
        #expect(bitmap.has(ViewProbe.components(of: .accent), x: 0.5, y: bitmap.midY, tolerance: 12))
        #expect(bitmap.has(ViewProbe.backdrop, x: 8, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: .accent)))
    }

    @Test
    func plainButtonIsItsTitleInAccentAndNothingElse() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleActionButton(Self.title, variant: .plain) {})
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: bitmap.midY))
        #expect(bitmap.has(ViewProbe.backdrop, x: 8, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: .accent)))
    }
}
