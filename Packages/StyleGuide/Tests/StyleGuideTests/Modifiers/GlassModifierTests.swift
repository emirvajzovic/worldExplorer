import SwiftUI
import Testing
@testable import StyleGuide

/// The glass modifier draws Liquid Glass where the system has it and a flat
/// colour where it does not. The suite runs on both kinds of system; each test
/// that depends on the kind says which one it is for.
@MainActor
@Suite
struct GlassModifierTests {
    static let size = CGSize(width: 120, height: 56)
    static var center: CGPoint { CGPoint(x: size.width / 2, y: size.height / 2) }

    static func surface(_ glass: StyleGlass = .regular, in shape: CornerRadius = .radius16) -> some View {
        Color.clear
            .frame(width: size.width, height: size.height)
            .glass(glass, in: shape)
    }

    nonisolated static let kinds: [StyleGlass] = [
        .regular, .clear, .identity, .regular.interactive(), .regular.tint(.accent),
    ]

    // MARK: - Every system

    @Test
    func liquidGlassIsUsedExactlyWhereTheSystemHasIt() {
        #expect(GlassModifier.usesLiquidGlass == Platform.hasLiquidGlass)
    }

    @Test(arguments: kinds, CornerRadius.allCases)
    func glassDoesNotChangeTheSizeOfTheView(glass: StyleGlass, shape: CornerRadius) {
        #expect(ViewProbe.size(Self.surface(glass, in: shape)) == Self.size)
    }

    @Test
    func glassWrapsItsContentWithoutPaddingIt() {
        let label = StyleLabel("Search countries", typography: .body)
        #expect(ViewProbe.size(label.glass(in: .radiusCapsule)) == ViewProbe.size(label))
    }

    @Test
    func contentIsDrawnOnTheGlass() throws {
        let label = StyleLabel("████", typography: .titleLarge, color: .accent)
            .padding(Spacing.spacing16)
        let bitmap = try ViewProbe.bitmap(of: label.glass(in: .radius16))
        #expect(bitmap.contains(ViewProbe.components(of: .accent), tolerance: 12))
    }

    @Test
    func regularIsTheDefaultGlass() throws {
        let byDefault = try ViewProbe.bitmap(of: Color.clear
            .frame(width: Self.size.width, height: Self.size.height)
            .glass(in: .radius16))
        let regular = try ViewProbe.bitmap(of: Self.surface(.regular))
        #expect(byDefault.pixels == regular.pixels)
    }

    @Test
    func identityGlassDrawsNothing() throws {
        let bitmap = try ViewProbe.bitmap(of: Self.surface(.identity))
        #expect(bitmap.has(ViewProbe.backdrop, x: Self.center.x, y: Self.center.y))
    }

    // MARK: - Before iOS 26

    @Test(.enabled(if: !Platform.hasLiquidGlass), arguments: [StyleGlass.regular, .clear, .regular.interactive()])
    func withoutLiquidGlassTheSurfaceIsTheCardColor(glass: StyleGlass) throws {
        let bitmap = try ViewProbe.bitmap(of: Self.surface(glass))
        #expect(bitmap.has(ViewProbe.components(of: .card), x: Self.center.x, y: Self.center.y))
    }

    @Test(.enabled(if: !Platform.hasLiquidGlass), arguments: [Palette.accent, .accentSoft, .warningBackground])
    func withoutLiquidGlassATintedSurfaceIsItsTintColor(tint: Palette) throws {
        let bitmap = try ViewProbe.bitmap(of: Self.surface(.regular.tint(tint)))
        #expect(bitmap.has(ViewProbe.components(of: tint), x: Self.center.x, y: Self.center.y))
    }

    /// The colour fills the token's shape, not the rectangle around it.
    @Test(.enabled(if: !Platform.hasLiquidGlass))
    func withoutLiquidGlassTheSurfaceHasTheShapeOfItsToken() throws {
        let capsule = try ViewProbe.bitmap(of: Self.surface(in: .radiusCapsule))
        #expect(capsule.has(ViewProbe.backdrop, x: 1, y: 1))
        #expect(capsule.has(ViewProbe.backdrop, x: 6, y: 6))

        let rounded = try ViewProbe.bitmap(of: Self.surface(in: .radius16))
        #expect(rounded.has(ViewProbe.backdrop, x: 1, y: 1))
        #expect(rounded.has(ViewProbe.components(of: .card), x: 6, y: 6))
    }

    // MARK: - From iOS 26

    /// Glass is not a flat colour: the opaque card of earlier systems is gone.
    @Test(.enabled(if: Platform.hasLiquidGlass), arguments: CornerRadius.allCases)
    func withLiquidGlassTheSurfaceIsNotTheOpaqueCard(shape: CornerRadius) throws {
        let bitmap = try ViewProbe.bitmap(of: Self.surface(in: shape))
        #expect(!bitmap.has(ViewProbe.components(of: .card), x: Self.center.x, y: Self.center.y))
    }
}
