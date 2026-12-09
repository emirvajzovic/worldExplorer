import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleBannerTests {
    struct TypeRow: Sendable {
        let type: StyleBannerType
        let background: Palette
        let border: Palette
        let title: Palette
        let message: Palette
        let badge: StyleIconBadgeType
    }

    nonisolated static let types = [
        TypeRow(
            type: .warning, background: .warningBackground, border: .warningBorder,
            title: .textPrimary, message: .warningText, badge: .warning
        ),
        TypeRow(
            type: .info, background: .card, border: .separator,
            title: .textPrimary, message: .textSecondary, badge: .accent
        ),
    ]

    static func banner(_ type: StyleBannerType, message: String = "Countries refreshed a moment ago.") -> StyleBanner {
        StyleBanner(type: type, icon: .offline, title: "You’re offline", message: message)
    }

    // MARK: - Types

    @Test
    func typesAreTheDesigns() {
        #expect(StyleBannerType.allCases == [.warning, .info])
    }

    @Test(arguments: types)
    func typeHasTheDesignColors(row: TypeRow) {
        #expect(row.type.background == row.background)
        #expect(row.type.border == row.border)
        #expect(row.type.title == row.title)
        #expect(row.type.message == row.message)
        #expect(row.type.badge == row.badge)
    }

    // MARK: - Layout

    @Test(arguments: StyleBannerType.allCases)
    func bannerFillsTheWidth(type: StyleBannerType) {
        #expect(ViewProbe.size(Self.banner(type)).width == ViewProbe.width)
    }

    /// Padding above and below a small badge is the least a banner can be.
    @Test
    func bannerIsAtLeastItsBadgeInsideTheDesignPadding() {
        let short = StyleBanner(type: .info, icon: .info, title: "A", message: "B")
        #expect(ViewProbe.size(short).height >= StyleIconBadgeSize.small.diameter + 2 * Spacing.spacing14)
    }

    @Test
    func longMessageWrapsInsteadOfBeingCutOff() {
        let short = ViewProbe.size(Self.banner(.warning, message: "Saved today."))
        let long = ViewProbe.size(Self.banner(
            .warning,
            message: "Showing countries saved today at 09:41. They refresh on their own when you reconnect."
        ))
        #expect(long.width == ViewProbe.width)
        #expect(long.height > short.height)
    }

    @Test
    func bannerGrowsWithTheTextSize() {
        let banner = Self.banner(.warning)
        let largest = ViewProbe.size(banner, textSize: .accessibility5)
        #expect(largest.height > ViewProbe.size(banner).height)
        #expect(largest.width == ViewProbe.width)
    }

    @Test
    func localizedTextShowsItsText() {
        let localized = StyleBanner(
            type: .info, icon: .info,
            title: LocalizedStringResource("styleBannerTests.title", defaultValue: "Back online"),
            message: LocalizedStringResource("styleBannerTests.message", defaultValue: "Countries refreshed.")
        )
        let verbatim = StyleBanner(
            type: .info, icon: .info, title: "Back online", message: "Countries refreshed."
        )
        #expect(ViewProbe.size(localized) == ViewProbe.size(verbatim))
    }

    // MARK: - Appearance

    @Test(arguments: types)
    func bannerIsARoundedCardInItsTypesColors(row: TypeRow) throws {
        let bitmap = try ViewProbe.bitmap(of: Self.banner(row.type))
        let background = ViewProbe.components(of: row.background)
        #expect(bitmap.has(background, x: 8, y: bitmap.midY))
        #expect(bitmap.has(ViewProbe.components(of: row.border, over: background), x: 0.5, y: bitmap.midY, tolerance: 12))
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
    }

    @Test(arguments: types)
    func bannerDrawsItsBadgeAndTextInItsTypesColors(row: TypeRow) throws {
        let bitmap = try ViewProbe.bitmap(of: Self.banner(row.type, message: "████"))
        let background = ViewProbe.components(of: row.background)
        #expect(bitmap.contains(ViewProbe.components(of: row.badge.fill)))
        #expect(bitmap.contains(ViewProbe.components(of: row.title, over: background)))
        #expect(bitmap.contains(ViewProbe.components(of: row.message, over: background)))
    }
}
