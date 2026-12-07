import Testing
import UIKit
@testable import StyleGuide

/// The colour sets in the package's asset catalog: the colours of the design
/// that the system does not supply. The design defines the light appearance.
@MainActor
@Suite
struct ColorAssetTests {
    static let light = UITraitCollection(userInterfaceStyle: .light)

    @Test(arguments: [
        ("TextSecondary", "#5E5E63"),
        ("Accent", "#0E7490"),
        ("AccentSoft", "#DCEFF3"),
        ("AccentOnSoft", "#0B4F60"),
        ("Favorite", "#D97706"),
        ("WarningBackground", "#FFF7E6"),
        ("WarningBorder", "#F3D9A8"),
        ("WarningIconFill", "#FCE3B6"),
        ("WarningIcon", "#8A4B08"),
        ("WarningText", "#5A4630"),
    ])
    func colorSetHoldsTheDesignValue(name: String, hex: String) throws {
        let color = try #require(Self.asset(name), "no colour set named \(name)")
        #expect(Self.hex(color) == hex)
    }

    /// WCAG 2.2: 4.5:1 for text, 3:1 for icons and other graphics.
    @Test(arguments: [
        Pair(foreground: "TextSecondary", background: "White", minimum: 4.5),
        Pair(foreground: "TextSecondary", background: "SystemGroupedBackground", minimum: 4.5),
        Pair(foreground: "Accent", background: "White", minimum: 4.5),
        Pair(foreground: "Accent", background: "SystemGroupedBackground", minimum: 4.5),
        Pair(foreground: "White", background: "Accent", minimum: 4.5),
        Pair(foreground: "AccentOnSoft", background: "AccentSoft", minimum: 4.5),
        Pair(foreground: "WarningText", background: "WarningBackground", minimum: 4.5),
        Pair(foreground: "WarningIcon", background: "WarningIconFill", minimum: 3),
        Pair(foreground: "Favorite", background: "White", minimum: 3),
    ])
    func colorIsReadableOnItsSurface(pair: Pair) throws {
        let foreground = try #require(Self.color(pair.foreground))
        let background = try #require(Self.color(pair.background))
        #expect(Self.contrast(foreground, background) >= pair.minimum)
    }

    struct Pair: Sendable, CustomTestStringConvertible {
        let foreground: String
        let background: String
        let minimum: CGFloat

        var testDescription: String { "\(foreground) on \(background)" }
    }

    // MARK: - Helpers

    static func asset(_ name: String) -> UIColor? {
        UIColor(named: name, in: .module, compatibleWith: nil)
    }

    static func color(_ name: String) -> UIColor? {
        switch name {
        case "White": .white
        case "SystemGroupedBackground": .systemGroupedBackground
        default: asset(name)
        }
    }

    /// Red, green and blue in 0...1, resolved for the light appearance. The
    /// explicit resolution matters: named and system colours are dynamic.
    static func rgb(_ color: UIColor) -> [CGFloat] {
        var (red, green, blue, alpha): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        color.resolvedColor(with: light).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue]
    }

    static func hex(_ color: UIColor) -> String {
        "#" + rgb(color).map { String(format: "%02X", Int(($0 * 255).rounded())) }.joined()
    }

    /// The WCAG 2.2 contrast ratio.
    static func contrast(_ first: UIColor, _ second: UIColor) -> CGFloat {
        func luminance(_ color: UIColor) -> CGFloat {
            let linear = rgb(color).map { $0 <= 0.03928 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let (lighter, darker) = (max(luminance(first), luminance(second)), min(luminance(first), luminance(second)))
        return (lighter + 0.05) / (darker + 0.05)
    }
}
