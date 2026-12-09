import StyleGuide
import SwiftUI
import Testing
import UIKit

@Suite
struct TypographyTests {
    /// One row of the design's typography table.
    struct Row: Sendable, CustomTestStringConvertible {
        let token: Typography
        let textStyle: Font.TextStyle
        let weight: Font.Weight
        var tracking: CGFloat = 0
        /// Point sizes at Large, xxxLarge, AX1, AX3 and AX5.
        let pointSizes: [CGFloat]

        var testDescription: String { String(describing: token) }
    }

    static let table: [Row] = [
        Row(token: .titleLarge, textStyle: .largeTitle, weight: .bold, pointSizes: [34, 40, 44, 52, 60]),
        Row(token: .titleMedium, textStyle: .title2, weight: .bold, pointSizes: [22, 28, 34, 44, 56]),
        Row(token: .titleSmall, textStyle: .title3, weight: .semibold, pointSizes: [20, 26, 31, 43, 55]),
        Row(token: .bodyEmphasized, textStyle: .headline, weight: .semibold, pointSizes: [17, 23, 28, 40, 53]),
        Row(token: .body, textStyle: .body, weight: .regular, pointSizes: [17, 23, 28, 40, 53]),
        Row(token: .bodySmall, textStyle: .subheadline, weight: .regular, pointSizes: [15, 21, 25, 36, 49]),
        Row(token: .labelEmphasized, textStyle: .subheadline, weight: .semibold, pointSizes: [15, 21, 25, 36, 49]),
        Row(token: .label, textStyle: .subheadline, weight: .medium, pointSizes: [15, 21, 25, 36, 49]),
        Row(token: .overline, textStyle: .footnote, weight: .semibold, tracking: 0.4, pointSizes: [13, 19, 23, 33, 44]),
        Row(token: .captionEmphasized, textStyle: .footnote, weight: .medium, pointSizes: [13, 19, 23, 33, 44]),
        Row(token: .caption, textStyle: .footnote, weight: .regular, pointSizes: [13, 19, 23, 33, 44]),
    ]

    static let sizeCategories: [UIContentSizeCategory] = [
        .large, .extraExtraExtraLarge, .accessibilityMedium, .accessibilityExtraLarge,
        .accessibilityExtraExtraExtraLarge,
    ]

    @Test
    func scaleIsExact() {
        #expect(Typography.allCases == Self.table.map(\.token))
    }

    @Test(arguments: table)
    func tokenUsesItsTextStyleAndWeight(row: Row) {
        #expect(row.token.textStyle == row.textStyle)
        #expect(row.token.weight == row.weight)
    }

    @Test(arguments: table)
    func onlyTheOverlineIsTracked(row: Row) {
        #expect(row.token.tracking == row.tracking)
    }

    @Test(arguments: table)
    func fontIsTheSystemFontInThatStyleAndWeight(row: Row) {
        #expect(row.token.font == Font.system(row.textStyle, weight: row.weight))
    }

    @Test(arguments: table)
    func pointSizeFollowsDynamicType(row: Row) {
        let sizes = Self.sizeCategories.map { category in
            UIFont.preferredFont(
                forTextStyle: Self.uiTextStyle(row.token.textStyle),
                compatibleWith: UITraitCollection(preferredContentSizeCategory: category)
            ).pointSize
        }
        #expect(sizes == row.pointSizes)
    }

    static func uiTextStyle(_ style: Font.TextStyle) -> UIFont.TextStyle {
        switch style {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .body: .body
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        @unknown default: .body
        }
    }
}
