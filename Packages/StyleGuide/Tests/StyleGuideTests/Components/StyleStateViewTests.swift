import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleStateViewTests {
    static let title = "No favorites yet"
    static let message = "Countries you mark with a star appear here."
    static let detail = "The Internet connection appears to be offline. (-1009)"
    static let actionTitle = "Try Again"

    static func state(
        message: String = message,
        detail: String? = nil,
        action: StyleStateAction? = nil
    ) -> StyleStateView {
        StyleStateView(icon: .star, title: title, message: message, detail: detail, action: action)
    }

    /// The height the state's content needs. A state fills the room it is
    /// given, so its own height is the height it is offered.
    static func size(_ view: StyleStateView, textSize: DynamicTypeSize = .large) -> CGSize {
        ViewProbe.size(view.fixedSize(horizontal: false, vertical: true), textSize: textSize)
    }

    static func height(_ label: StyleLabel) -> CGFloat {
        ViewProbe.size(label).height
    }

    // MARK: - Layout

    @Test
    func stateFillsTheRoomItIsGiven() {
        let size = ViewProbe.size(Self.state().frame(height: 600))
        #expect(size.width == ViewProbe.width)
        #expect(size.height == 600)
    }

    @Test
    func stateIsItsBadgeAndTextsInsideTheDesignSpacing() {
        let texts = Self.height(StyleLabel(Self.title, typography: .titleMedium))
            + Spacing.spacing8
            + Self.height(StyleLabel(Self.message, typography: .body, color: .textSecondary))
        let content = StyleIconBadgeSize.medium.diameter + Spacing.spacing20 + texts
        #expect(ViewProbe.isClose(Self.size(Self.state()).height, content + 2 * Spacing.spacing24))
    }

    @Test
    func detailStandsUnderTheMessage() {
        let line = Self.height(StyleLabel(Self.detail, typography: .caption, color: .textSecondary))
        let with = Self.size(Self.state(detail: Self.detail)).height
        #expect(ViewProbe.isClose(with, Self.size(Self.state()).height + Spacing.spacing8 + line))
    }

    @Test
    func actionStandsUnderTheTexts() {
        let button = ViewProbe.size(StyleActionButton(Self.actionTitle, variant: .filled, fullWidth: false) {})
        let with = Self.size(Self.state(action: StyleStateAction(Self.actionTitle) {})).height
        #expect(ViewProbe.isClose(with, Self.size(Self.state()).height + Spacing.spacing20 + button.height))
    }

    @Test
    func longMessageWrapsInsteadOfBeingCutOff() {
        let long = Self.size(Self.state(
            message: "You appear to be offline. Check your connection and try again, or come back to it later on."
        ))
        #expect(long.width == ViewProbe.width)
        #expect(long.height > Self.size(Self.state()).height)
    }

    @Test
    func stateGrowsWithTheTextSize() {
        let state = Self.state(detail: Self.detail, action: StyleStateAction(Self.actionTitle) {})
        let largest = Self.size(state, textSize: .accessibility5)
        #expect(largest.height > Self.size(state).height)
        #expect(largest.width == ViewProbe.width)
    }

    @Test
    func localizedTextShowsItsText() {
        let localized = StyleStateView(
            icon: .star,
            title: LocalizedStringResource("styleStateViewTests.title", defaultValue: "No favorites yet"),
            message: LocalizedStringResource(
                "styleStateViewTests.message", defaultValue: "Countries you mark with a star appear here."
            ),
            action: StyleStateAction(
                LocalizedStringResource("styleStateViewTests.action", defaultValue: "Try Again")
            ) {}
        )
        let verbatim = Self.state(action: StyleStateAction(Self.actionTitle) {})
        #expect(Self.size(localized) == Self.size(verbatim))
    }

    // MARK: - Appearance

    @Test
    func stateDrawsNoBackground() throws {
        let bitmap = try ViewProbe.bitmap(of: Self.state())
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
        #expect(bitmap.has(ViewProbe.backdrop, x: 8, y: bitmap.midY))
    }

    @Test
    func stateDrawsItsBadgeAndTextsInTheirColors() throws {
        let bitmap = try ViewProbe.bitmap(
            of: StyleStateView(icon: .star, title: "████", message: "████", detail: "████")
        )
        #expect(bitmap.contains(ViewProbe.components(of: StyleIconBadgeType.accent.fill, over: ViewProbe.backdrop)))
        #expect(bitmap.contains(ViewProbe.components(of: .textPrimary, over: ViewProbe.backdrop)))
        #expect(bitmap.contains(ViewProbe.components(of: .textSecondary, over: ViewProbe.backdrop)))
    }

    @Test
    func badgeIsCentredAtTheTop() throws {
        let bitmap = try ViewProbe.bitmap(of: Self.state())
        let fill = ViewProbe.components(of: StyleIconBadgeType.accent.fill, over: ViewProbe.backdrop)
        let radius = StyleIconBadgeSize.medium.diameter / 2
        let y = Spacing.spacing24 + radius
        #expect(bitmap.has(fill, x: bitmap.size.width / 2 - radius + 4, y: y))
        #expect(bitmap.has(fill, x: bitmap.size.width / 2 + radius - 4, y: y))
        #expect(bitmap.has(ViewProbe.backdrop, x: bitmap.size.width / 2 - radius - 4, y: y))
    }

    @Test
    func actionIsAFilledButtonOfItsOwnWidth() throws {
        let button = ViewProbe.size(StyleActionButton(Self.actionTitle, variant: .filled, fullWidth: false) {})
        let bitmap = try ViewProbe.bitmap(of: Self.state(action: StyleStateAction(Self.actionTitle) {}))
        let y = bitmap.size.height - Spacing.spacing24 - button.height / 2
        let accent = ViewProbe.components(of: .accent)
        #expect(bitmap.has(accent, x: bitmap.size.width / 2 - button.width / 2 + 8, y: y))
        #expect(bitmap.has(accent, x: bitmap.size.width / 2 + button.width / 2 - 8, y: y))
        #expect(bitmap.has(ViewProbe.backdrop, x: 8, y: y))
    }
}
