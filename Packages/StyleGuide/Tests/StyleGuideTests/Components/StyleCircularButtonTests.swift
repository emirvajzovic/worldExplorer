import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleCircularButtonTests {
    struct SizeRow: Sendable {
        let size: StyleCircularButtonSize
        let diameter: CGFloat
        let icon: Typography
    }

    nonisolated static let sizes = [
        SizeRow(size: .regular, diameter: 44, icon: .bodyEmphasized),
        SizeRow(size: .large, diameter: 56, icon: .titleSmall),
        SizeRow(size: .xLarge, diameter: 64, icon: .titleMedium),
    ]

    static func button(
        _ icon: Icon = .search,
        size: StyleCircularButtonSize = .regular,
        color: Palette = .textPrimary
    ) -> StyleCircularButton {
        StyleCircularButton(icon: icon, accessibilityLabel: "Search", size: size, color: color) {}
    }

    // MARK: - Sizes

    @Test
    func sizesAreTheDesigns() {
        #expect(StyleCircularButtonSize.allCases == [.regular, .large, .xLarge])
    }

    @Test(arguments: sizes)
    func sizeHasTheDesignDiameterAndIconToken(row: SizeRow) {
        #expect(row.size.diameter == row.diameter)
        #expect(row.size.icon == row.icon)
    }

    @Test(arguments: sizes, [DynamicTypeSize.large, .accessibility5])
    func buttonIsACircleOfItsDiameterAtEveryTextSize(row: SizeRow, textSize: DynamicTypeSize) {
        let size = ViewProbe.size(Self.button(size: row.size), textSize: textSize)
        #expect(size == CGSize(width: row.diameter, height: row.diameter))
    }

    @Test
    func regularIsTheDefaultSize() {
        let button = StyleCircularButton(icon: .close, accessibilityLabel: "Close") {}
        #expect(ViewProbe.size(button) == CGSize(width: 44, height: 44))
    }

    /// The smallest button is still a full hit target.
    @Test(arguments: StyleCircularButtonSize.allCases)
    func everySizeIsLargeEnoughToTap(size: StyleCircularButtonSize) {
        #expect(size.diameter >= 44)
    }

    @Test
    func localizedLabelBuildsTheSameButton() {
        let resource = LocalizedStringResource("styleCircularButtonTests.label", defaultValue: "Search")
        let button = StyleCircularButton(icon: .search, accessibilityLabel: resource) {}
        #expect(ViewProbe.size(button) == ViewProbe.size(Self.button()))
    }

    // MARK: - Appearance

    /// The button's surface is the glass modifier's: the same pixels as a bare
    /// circle of its diameter with glass on it.
    @Test(arguments: StyleCircularButtonSize.allCases)
    func buttonSurfaceIsGlassInACircle(size: StyleCircularButtonSize) throws {
        let button = try ViewProbe.bitmap(of: Self.button(size: size))
        let glass = try ViewProbe.bitmap(of: Color.clear
            .frame(width: size.diameter, height: size.diameter)
            .glass(.regular.interactive(), in: .radiusCapsule))
        #expect(button.color(x: 4, y: button.midY) == glass.color(x: 4, y: glass.midY))
        #expect(button.has(ViewProbe.backdrop, x: 1, y: 1))
        #expect(button.has(ViewProbe.backdrop, x: size.diameter - 1, y: size.diameter - 1))
    }

    @Test(.enabled(if: !Platform.hasLiquidGlass), arguments: StyleCircularButtonSize.allCases)
    func withoutLiquidGlassTheButtonIsACardColoredCircle(size: StyleCircularButtonSize) throws {
        let bitmap = try ViewProbe.bitmap(of: Self.button(size: size))
        #expect(bitmap.has(ViewProbe.components(of: .card), x: 4, y: bitmap.midY))
    }

    @Test
    func iconIsPrimaryUnlessTheCallerSaysOtherwise() throws {
        let bitmap = try ViewProbe.bitmap(of: Self.button())
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary)))
    }

    /// A filled star covers more of the circle than its outline does.
    @Test
    func buttonDrawsTheIconItIsGiven() throws {
        let ink = ViewProbe.components(of: .favorite)
        let outline = try ViewProbe.bitmap(of: Self.button(.star, size: .xLarge, color: .favorite))
        let filled = try ViewProbe.bitmap(of: Self.button(.starFilled, size: .xLarge, color: .favorite))
        #expect(outline.count(of: ink) > 0)
        #expect(filled.count(of: ink) > outline.count(of: ink))
    }

    @Test(arguments: [Palette.favorite, .accent])
    func iconIsDrawnInItsColorToken(color: Palette) throws {
        let bitmap = try ViewProbe.bitmap(of: Self.button(.starFilled, size: .xLarge, color: color))
        #expect(bitmap.contains(ViewProbe.components(of: color)))
        #expect(!bitmap.contains(ViewProbe.components(of: .textPrimary)))
    }
}
