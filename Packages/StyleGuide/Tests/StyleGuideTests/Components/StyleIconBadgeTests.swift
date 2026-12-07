import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleIconBadgeTests {
    struct TypeRow: Sendable {
        let type: StyleIconBadgeType
        let fill: Palette
        let icon: Palette
        let text: Palette
    }

    struct SizeRow: Sendable {
        let size: StyleIconBadgeSize
        let diameter: CGFloat
        let content: Typography
    }

    nonisolated static let types = [
        TypeRow(type: .accent, fill: .accentSoft, icon: .accent, text: .accentOnSoft),
        TypeRow(type: .warning, fill: .warningIconFill, icon: .warningIcon, text: .warningIcon),
    ]

    nonisolated static let sizes = [
        SizeRow(size: .small, diameter: 44, content: .labelEmphasized),
        SizeRow(size: .medium, diameter: 76, content: .titleMedium),
        SizeRow(size: .large, diameter: 96, content: .titleLarge),
    ]

    // MARK: - Types and sizes

    @Test
    func typesAndSizesAreTheDesigns() {
        #expect(StyleIconBadgeType.allCases == [.accent, .warning])
        #expect(StyleIconBadgeSize.allCases == [.small, .medium, .large])
    }

    @Test(arguments: types)
    func typeHasTheDesignColors(row: TypeRow) {
        #expect(row.type.fill == row.fill)
        #expect(row.type.icon == row.icon)
        #expect(row.type.text == row.text)
    }

    @Test(arguments: sizes)
    func sizeHasTheDesignDiameterAndContentToken(row: SizeRow) {
        #expect(row.size.diameter == row.diameter)
        #expect(row.size.content == row.content)
    }

    // MARK: - Layout

    @Test(arguments: sizes, [DynamicTypeSize.large, .accessibility5])
    func badgeIsACircleOfItsDiameterAtEveryTextSize(row: SizeRow, textSize: DynamicTypeSize) {
        let expected = CGSize(width: row.diameter, height: row.diameter)
        #expect(ViewProbe.size(StyleIconBadge(icon: .globe, size: row.size), textSize: textSize) == expected)
        #expect(ViewProbe.size(StyleIconBadge(text: "Fr.", size: row.size), textSize: textSize) == expected)
    }

    @Test
    func smallAccentIsTheDefault() throws {
        let badge = StyleIconBadge(icon: .globe)
        #expect(ViewProbe.size(badge) == CGSize(width: 44, height: 44))
        let bitmap = try ViewProbe.bitmap(of: badge)
        #expect(bitmap.has(ViewProbe.components(of: .accentSoft), x: 4, y: bitmap.midY))
    }

    /// Text too wide for the circle is scaled down, not cut off: all four
    /// letters — eight upright strokes, counted above the crossbars — are drawn.
    @Test
    func longTextIsScaledDownInsteadOfBeingCutOff() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleIconBadge(text: "HHHH", size: .small))
        let fill = ViewProbe.components(of: .accentSoft)
        let strokes = bitmap.strokes(of: ViewProbe.components(of: .accentOnSoft), on: fill, y: bitmap.midY - 2)
        #expect(strokes == 8)
        #expect(bitmap.has(fill, x: 2, y: bitmap.midY))
        #expect(bitmap.has(fill, x: 42, y: bitmap.midY))
    }

    // MARK: - Appearance

    @Test(arguments: types)
    func iconBadgeIsACircleInItsTypesColors(row: TypeRow) throws {
        let bitmap = try ViewProbe.bitmap(of: StyleIconBadge(icon: .starFilled, size: .large, type: row.type))
        let fill = ViewProbe.components(of: row.fill)
        #expect(bitmap.has(fill, x: 4, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: row.icon, over: fill)))
        #expect(bitmap.has(ViewProbe.backdrop, x: 2, y: 2))
        #expect(bitmap.has(ViewProbe.backdrop, x: 94, y: 94))
    }

    @Test
    func badgeDrawsTheIconItIsGiven() throws {
        let ink = ViewProbe.components(of: .accent, over: ViewProbe.components(of: .accentSoft))
        let outline = try ViewProbe.bitmap(of: StyleIconBadge(icon: .star, size: .large))
        let filled = try ViewProbe.bitmap(of: StyleIconBadge(icon: .starFilled, size: .large))
        #expect(outline.count(of: ink) > 0)
        #expect(filled.count(of: ink) > outline.count(of: ink))
    }

    @Test(arguments: types)
    func textBadgeDrawsItsTextInItsTypesTextColor(row: TypeRow) throws {
        let bitmap = try ViewProbe.bitmap(of: StyleIconBadge(text: "█", size: .large, type: row.type))
        #expect(bitmap.has(ViewProbe.components(of: row.fill), x: 4, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: row.text)))
    }

    @Test
    func accentTextIsNotDrawnInTheIconColor() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleIconBadge(text: "█", size: .large, type: .accent))
        #expect(!bitmap.contains(ViewProbe.components(of: .accent)))
    }
}
