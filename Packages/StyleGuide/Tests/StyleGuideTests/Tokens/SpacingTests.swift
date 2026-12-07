import CoreGraphics
import StyleGuide
import Testing

@Suite
struct SpacingTests {
    @Test
    func scaleIsExact() {
        #expect(Spacing.all == [2, 4, 6, 8, 12, 14, 16, 20, 24])
    }

    @Test(arguments: [
        (Spacing.spacing2, 2),
        (Spacing.spacing4, 4),
        (Spacing.spacing6, 6),
        (Spacing.spacing8, 8),
        (Spacing.spacing12, 12),
        (Spacing.spacing14, 14),
        (Spacing.spacing16, 16),
        (Spacing.spacing20, 20),
        (Spacing.spacing24, 24),
    ] as [(CGFloat, CGFloat)])
    func tokenIsNamedAfterItsValue(token: CGFloat, value: CGFloat) {
        #expect(token == value)
    }
}
