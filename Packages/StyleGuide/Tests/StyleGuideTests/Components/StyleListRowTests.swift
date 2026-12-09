import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleListRowTests {
    static let title = "Andorra"
    static let subtitle = "Europe"
    static let flag = "🇦🇩"

    static var titleSize: CGSize {
        ViewProbe.size(StyleLabel(title, typography: .bodyEmphasized))
    }

    static var subtitleSize: CGSize {
        ViewProbe.size(StyleLabel(subtitle, typography: .bodySmall, color: .textSecondary))
    }

    static func favoriteMark() -> StyleListRowAccessory {
        StyleListRowAccessory(icon: .starFilled, color: .favorite, accessibilityLabel: "Favorite")
    }

    // MARK: - Layout

    @Test
    func rowFillsTheWidth() {
        #expect(ViewProbe.size(StyleListRow(title: "A") {}).width == ViewProbe.width)
        #expect(ViewProbe.size(StyleListRow(leading: Self.flag, title: "A", subtitle: "B") {}).width == ViewProbe.width)
    }

    @Test
    func rowWithATitleAloneIsItsTitleInsideTheDesignPadding() {
        let row = ViewProbe.size(StyleListRow(title: Self.title) {})
        #expect(ViewProbe.isClose(row.height, Self.titleSize.height + 2 * Spacing.spacing14))
    }

    @Test
    func subtitleStandsUnderTheTitle() {
        let row = ViewProbe.size(StyleListRow(title: Self.title, subtitle: Self.subtitle) {})
        let texts = Self.titleSize.height + Spacing.spacing2 + Self.subtitleSize.height
        #expect(ViewProbe.isClose(row.height, texts + 2 * Spacing.spacing14))
    }

    @Test
    func leadingTextAndMarkStandBesideTheTextsAtOrdinaryTextSizes() {
        let plain = ViewProbe.size(StyleListRow(title: Self.title, subtitle: Self.subtitle) {})
        let full = ViewProbe.size(StyleListRow(
            leading: Self.flag, title: Self.title, subtitle: Self.subtitle, accessory: Self.favoriteMark()
        ) {})
        let leading = ViewProbe.size(StyleLabel(Self.flag, typography: .titleLarge))
        #expect(ViewProbe.isClose(full.height, max(plain.height, leading.height + 2 * Spacing.spacing14)))
    }

    @Test
    func longTitleWrapsInsteadOfBeingCutOff() {
        let short = ViewProbe.size(StyleListRow(leading: Self.flag, title: Self.title, subtitle: Self.subtitle) {})
        let long = ViewProbe.size(StyleListRow(
            leading: Self.flag,
            title: "United Kingdom of Great Britain and Northern Ireland, with its overseas territories",
            subtitle: Self.subtitle
        ) {})
        #expect(long.width == ViewProbe.width)
        #expect(long.height > short.height)
    }

    @Test
    func rowGrowsWithTheTextSize() {
        let row = StyleListRow(leading: Self.flag, title: Self.title, subtitle: Self.subtitle) {}
        let largest = ViewProbe.size(row, textSize: .accessibility5)
        #expect(largest.height > ViewProbe.size(row).height)
        #expect(largest.width == ViewProbe.width)
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility5])
    func leadingTextMovesAboveTheTitleAtAccessibilityTextSizes(textSize: DynamicTypeSize) {
        let without = ViewProbe.size(StyleListRow(title: Self.title, subtitle: Self.subtitle) {}, textSize: textSize)
        let with = ViewProbe.size(
            StyleListRow(leading: Self.flag, title: Self.title, subtitle: Self.subtitle) {},
            textSize: textSize
        )
        let leading = ViewProbe.size(StyleLabel(Self.flag, typography: .titleLarge), textSize: textSize)
        #expect(ViewProbe.isClose(with.height, without.height + leading.height))
    }

    @Test
    func aViewCanLeadTheRowInsteadOfAText() {
        let plain = ViewProbe.size(StyleListRow(title: Self.title, subtitle: Self.subtitle) {})
        let led = ViewProbe.size(StyleListRow(leading: { StyleFlag(size: .small) {} }, title: Self.title, subtitle: Self.subtitle) {})
        #expect(led.width == ViewProbe.width)
        #expect(ViewProbe.isClose(led.height, max(plain.height, StyleFlagSize.small.frame.height + 2 * Spacing.spacing14)))
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility5])
    func aLeadingViewMovesAboveTheTitleAtAccessibilityTextSizes(textSize: DynamicTypeSize) {
        let without = ViewProbe.size(StyleListRow(title: Self.title, subtitle: Self.subtitle) {}, textSize: textSize)
        let with = ViewProbe.size(
            StyleListRow(leading: { StyleFlag(size: .small) {} }, title: Self.title, subtitle: Self.subtitle) {},
            textSize: textSize
        )
        #expect(ViewProbe.isClose(with.height, without.height + StyleFlagSize.small.frame.height))
    }

    @Test
    func localizedMarkLabelDrawsTheSameRow() {
        let resource = LocalizedStringResource("styleListRowTests.favorite", defaultValue: "Favorite")
        let localized = StyleListRow(
            title: Self.title,
            accessory: StyleListRowAccessory(icon: .starFilled, color: .favorite, accessibilityLabel: resource)
        ) {}
        let verbatim = StyleListRow(title: Self.title, accessory: Self.favoriteMark()) {}
        #expect(ViewProbe.size(localized) == ViewProbe.size(verbatim))
    }

    // MARK: - Appearance

    @Test
    func rowDrawsNoBackground() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleListRow(title: Self.title, subtitle: Self.subtitle) {})
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
        #expect(bitmap.has(ViewProbe.backdrop, x: 8, y: bitmap.midY))
        #expect(bitmap.has(ViewProbe.backdrop, x: bitmap.size.width - 8, y: bitmap.midY))
    }

    @Test
    func rowDrawsItsTextsAndChevronInTheirColors() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleListRow(title: "████", subtitle: "████") {})
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary, over: ViewProbe.backdrop)))
        #expect(bitmap.contains(ViewProbe.components(of: .textSecondary, over: ViewProbe.backdrop)))
        #expect(bitmap.contains(ViewProbe.components(of: .chevron, over: ViewProbe.backdrop)))
    }

    @Test
    func rowWithoutASubtitleDrawsNoSecondaryText() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleListRow(title: "████") {})
        #expect(!bitmap.contains(ViewProbe.components(of: .textSecondary, over: ViewProbe.backdrop)))
    }

    @Test
    func markIsDrawnInItsColor() throws {
        let favorite = ViewProbe.components(of: .favorite, over: ViewProbe.backdrop)
        let marked = try ViewProbe.bitmap(of: StyleListRow(title: Self.title, accessory: Self.favoriteMark()) {})
        let unmarked = try ViewProbe.bitmap(of: StyleListRow(title: Self.title) {})
        #expect(marked.contains(favorite))
        #expect(!unmarked.contains(favorite))
    }

    @Test
    func markIsSecondaryTextColorByDefault() throws {
        let mark = StyleListRowAccessory(icon: .starFilled, accessibilityLabel: "Favorite")
        let bitmap = try ViewProbe.bitmap(of: StyleListRow(title: Self.title, accessory: mark) {})
        #expect(bitmap.contains(ViewProbe.components(of: .textSecondary, over: ViewProbe.backdrop)))
    }
}
