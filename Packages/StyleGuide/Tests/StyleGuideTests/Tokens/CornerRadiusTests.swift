import StyleGuide
import SwiftUI
import Testing

@Suite
struct CornerRadiusTests {
    static let wide = CGRect(x: 0, y: 0, width: 120, height: 44)
    static let tall = CGRect(x: 0, y: 0, width: 44, height: 120)

    @Test
    func scaleIsExact() {
        #expect(CornerRadius.allCases == [.radius4, .radius6, .radius14, .radius16, .radiusCapsule])
        #expect(CornerRadius.allCases.map(\.points) == [4, 6, 14, 16, nil])
    }

    @Test(arguments: [
        (CornerRadius.radius4, 4),
        (CornerRadius.radius6, 6),
        (CornerRadius.radius14, 14),
        (CornerRadius.radius16, 16),
    ] as [(CornerRadius, CGFloat)])
    func fixedRadiusDrawsAContinuousRoundedRectangle(token: CornerRadius, points: CGFloat) {
        let expected = RoundedRectangle(cornerRadius: points, style: .continuous).path(in: Self.wide)
        #expect(token.shape.path(in: Self.wide) == expected)
    }

    @Test(arguments: [wide, tall])
    func capsuleRoundsTheShorterSideCompletely(rect: CGRect) {
        let expected = Capsule(style: .continuous).path(in: rect)
        #expect(CornerRadius.radiusCapsule.shape.path(in: rect) == expected)
    }

    @Test(arguments: CornerRadius.allCases)
    func insetShapeFillsTheInsetRectangle(token: CornerRadius) {
        let bounds = token.shape.inset(by: 2).path(in: Self.wide).boundingRect
        let expected = Self.wide.insetBy(dx: 2, dy: 2)
        #expect(abs(bounds.minX - expected.minX) < 0.01)
        #expect(abs(bounds.minY - expected.minY) < 0.01)
        #expect(abs(bounds.width - expected.width) < 0.01)
        #expect(abs(bounds.height - expected.height) < 0.01)
    }
}
