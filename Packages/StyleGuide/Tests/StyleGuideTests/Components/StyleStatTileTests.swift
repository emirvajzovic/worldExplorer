import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleStatTileTests {
    static let label = "Population"
    static let value = "83.2M"
    static let detail = "83,240,525"

    /// The size of the tile when it is offered no height: its own.
    static func size(_ tile: StyleStatTile, width: CGFloat = ViewProbe.width, textSize: DynamicTypeSize = .large) -> CGSize {
        ViewProbe.size(tile.fixedSize(horizontal: false, vertical: true), width: width, textSize: textSize)
    }

    // MARK: - Layout

    @Test
    func tileFillsTheWidth() {
        #expect(Self.size(StyleStatTile(icon: .people, label: Self.label, value: Self.value)).width == ViewProbe.width)
    }

    /// So that the tiles of one row of a grid are as tall as each other: the
    /// card reaches the bottom of a frame twice the tile's own height.
    @Test
    func tileFillsTheHeightItIsOffered() throws {
        let tile = StyleStatTile(icon: .people, label: Self.label, value: Self.value)
        let offered = Self.size(tile).height * 2

        let bitmap = try ViewProbe.bitmap(of: tile.frame(height: offered))
        #expect(bitmap.has(ViewProbe.components(of: .card), x: 8, y: offered - 20))
    }

    @Test
    func aDetailMakesTheTileTaller() {
        let without = Self.size(StyleStatTile(icon: .people, label: Self.label, value: Self.value))
        let with = Self.size(StyleStatTile(icon: .people, label: Self.label, value: Self.value, detail: Self.detail))
        let detail = ViewProbe.size(StyleLabel(Self.detail, typography: .caption))
        #expect(ViewProbe.isClose(with.height, without.height + Spacing.spacing2 + detail.height))
    }

    @Test
    func longValueWrapsInsteadOfBeingCutOff() {
        let short = Self.size(StyleStatTile(icon: .capital, label: "Capital", value: "Bern"), width: 170)
        let long = Self.size(
            StyleStatTile(icon: .capital, label: "Capitals", value: "Pretoria, Bloemfontein, and Cape Town"),
            width: 170
        )
        #expect(long.width <= 170)
        #expect(long.height > short.height)
    }

    @Test
    func tileGrowsWithTheTextSize() {
        let tile = StyleStatTile(icon: .people, label: Self.label, value: Self.value, detail: Self.detail)
        #expect(Self.size(tile, textSize: .accessibility5).height > Self.size(tile).height)
    }

    @Test
    func localizedLabelDrawsTheSameTile() {
        let resource = LocalizedStringResource("styleStatTileTests.label", defaultValue: "Population")
        let localized = StyleStatTile(icon: .people, label: resource, value: Self.value)
        let verbatim = StyleStatTile(icon: .people, label: Self.label, value: Self.value)
        #expect(Self.size(localized) == Self.size(verbatim))
    }

    // MARK: - Appearance

    @Test
    func tileIsACardWithTheDesignColors() throws {
        let bitmap = try ViewProbe.bitmap(of: StyleStatTile(icon: .people, label: "████", value: "████", detail: "████"))
        let card = ViewProbe.components(of: .card)
        #expect(bitmap.has(card, x: 8, y: bitmap.midY))
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary, over: card)))
        #expect(bitmap.contains(ViewProbe.components(of: .textSecondary, over: card)))
        #expect(bitmap.contains(ViewProbe.components(of: .accent, over: card)))
    }
}
