import StyleGuide
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite
struct PaletteTests {
    @Test
    func scaleIsExact() {
        #expect(Palette.allCases == [
            .background, .card, .chip,
            .textPrimary, .textSecondary,
            .accent, .accentSoft, .accentOnSoft, .textOnAccent,
            .favorite,
            .warningBackground, .warningBorder, .warningIconFill, .warningIcon, .warningText,
            .separator, .controlBorder, .chevron,
        ])
    }

    /// The design's light values. Three system tokens are left out: the design
    /// shows an approximate swatch for them (`primary`, `separator` and
    /// `tertiaryLabel` are not exactly those hex values).
    @Test(arguments: [
        (Palette.background, "#F2F2F7"),
        (Palette.card, "#FFFFFF"),
        (Palette.chip, "#E5E5EA"),
        (Palette.textSecondary, "#5E5E63"),
        (Palette.accent, "#0A5AFF"),
        (Palette.accentSoft, "#CEECFF"),
        (Palette.accentOnSoft, "#355493"),
        (Palette.textOnAccent, "#FFFFFF"),
        (Palette.favorite, "#D97A00"),
        (Palette.warningBackground, "#FFF7E6"),
        (Palette.warningBorder, "#F3D9A8"),
        (Palette.warningIconFill, "#FCE3B6"),
        (Palette.warningIcon, "#8A4B08"),
        (Palette.warningText, "#5A4630"),
        (Palette.controlBorder, "#C7C7CC"),
    ] as [(Palette, String)])
    func tokenHasTheDesignValueInTheLightAppearance(token: Palette, hex: String) {
        let color = Self.resolve(token, .light)
        #expect(Self.hex(color) == hex)
        #expect(color.opacity == 1)
    }

    /// A system token is the system colour itself, so it follows Dark Mode
    /// and Increase Contrast without a colour set.
    @Test(arguments: Palette.allCases.filter { systemColor(for: $0) != nil }, [ColorScheme.light, .dark])
    func systemTokenIsTheSystemColor(token: Palette, scheme: ColorScheme) throws {
        let system = try #require(Self.systemColor(for: token))
        let style: UIUserInterfaceStyle = scheme == .dark ? .dark : .light
        var (red, green, blue, alpha): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        system.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
            .getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        let color = Self.resolve(token, scheme)
        #expect(abs(CGFloat(color.red) - red) < 0.002)
        #expect(abs(CGFloat(color.green) - green) < 0.002)
        #expect(abs(CGFloat(color.blue) - blue) < 0.002)
        #expect(abs(CGFloat(color.opacity) - alpha) < 0.002)
    }

    /// A chip sits on a card (a language tag) and on the screen (the box
    /// behind an emoji flag), so it must differ from both in both appearances.
    @Test(arguments: [ColorScheme.light, .dark])
    func chipStandsOutOnTheBackgroundAndOnACard(scheme: ColorScheme) {
        let chip = Self.hex(Self.resolve(.chip, scheme))
        #expect(chip != Self.hex(Self.resolve(.background, scheme)))
        #expect(chip != Self.hex(Self.resolve(.card, scheme)))
    }

    @Test
    func eightTokensAreSystemColors() {
        #expect(Palette.allCases.filter { Self.systemColor(for: $0) != nil } == [
            .background, .card, .chip, .textPrimary, .textOnAccent, .separator, .controlBorder, .chevron,
        ])
    }

    // MARK: - Helpers

    /// The system colour the design assigns to a token; `nil` for a colour set.
    nonisolated static func systemColor(for token: Palette) -> UIColor? {
        switch token {
        case .background: .systemGroupedBackground
        case .card: .secondarySystemGroupedBackground
        case .chip: .systemGray5
        case .textPrimary: .label
        case .textOnAccent: .white
        case .separator: .separator
        case .controlBorder: .systemGray3
        case .chevron: .tertiaryLabel
        default: nil
        }
    }

    static func resolve(_ token: Palette, _ scheme: ColorScheme) -> Color.Resolved {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        return token.color.resolve(in: environment)
    }

    static func hex(_ color: Color.Resolved) -> String {
        "#" + [color.red, color.green, color.blue]
            .map { String(format: "%02X", Int(($0 * 255).rounded())) }
            .joined()
    }
}
