import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleDetailHeaderTests {
    struct SizeRow: Sendable {
        let size: StyleDetailHeaderSize
        let title: Typography
        let subtitle: Typography
        let spacing: CGFloat
        let lineLimit: Int?
        let largestTextSize: DynamicTypeSize
    }

    nonisolated static let sizes = [
        SizeRow(
            size: .large, title: .titleLarge, subtitle: .bodySmall, spacing: Spacing.spacing16,
            lineLimit: nil, largestTextSize: .accessibility5
        ),
        SizeRow(
            size: .compact, title: .bodyEmphasized, subtitle: .caption, spacing: Spacing.spacing8,
            lineLimit: 1, largestTextSize: .xxxLarge
        ),
    ]

    static let title = "Germany"
    static let subtitle = "Federal Republic of Germany"
    static let longSubtitle = "United Kingdom of Great Britain and Northern Ireland, with its overseas territories"

    static func header(subtitle: String? = Self.subtitle, size: StyleDetailHeaderSize = .large) -> some View {
        StyleDetailHeader(title: Self.title, subtitle: subtitle, size: size) {
            StyleFlag(size: size == .large ? .large : .small) {}
        }
    }

    // MARK: - Sizes

    @Test
    func sizesAreTheDesigns() {
        #expect(StyleDetailHeaderSize.allCases == [.large, .compact])
    }

    @Test(arguments: sizes)
    func sizeHasTheDesignTokens(row: SizeRow) {
        #expect(row.size.title == row.title)
        #expect(row.size.subtitle == row.subtitle)
        #expect(row.size.spacing == row.spacing)
        #expect(row.size.lineLimit == row.lineLimit)
        #expect(row.size.largestTextSize == row.largestTextSize)
    }

    // MARK: - Large

    @Test
    func largeHeaderFillsTheWidthWithThePictureAboveTheTexts() {
        let header = ViewProbe.size(Self.header())
        let title = ViewProbe.size(StyleLabel(Self.title, typography: .titleLarge))
        let subtitle = ViewProbe.size(StyleLabel(Self.subtitle, typography: .bodySmall))
        let texts = title.height + Spacing.spacing2 + subtitle.height
        #expect(header.width == ViewProbe.width)
        #expect(ViewProbe.isClose(header.height, StyleFlagSize.large.frame.height + Spacing.spacing16 + texts))
    }

    @Test
    func largeHeaderWithoutASubtitleIsShorter() {
        #expect(ViewProbe.size(Self.header(subtitle: nil)).height < ViewProbe.size(Self.header()).height)
    }

    @Test
    func largeHeaderWrapsALongSubtitle() {
        let short = ViewProbe.size(Self.header())
        let long = ViewProbe.size(Self.header(subtitle: Self.longSubtitle))
        #expect(long.height > short.height)
    }

    @Test
    func largeHeaderGrowsWithTheTextSize() {
        #expect(ViewProbe.size(Self.header(), textSize: .accessibility5).height > ViewProbe.size(Self.header()).height)
    }

    // MARK: - Compact

    @Test
    func compactHeaderKeepsEachTextToOneLine() {
        let short = ViewProbe.size(Self.header(size: .compact), width: 200)
        let long = ViewProbe.size(Self.header(subtitle: Self.longSubtitle, size: .compact), width: 200)
        #expect(ViewProbe.isClose(long.height, short.height))
    }

    @Test
    func compactHeaderStopsGrowingAtTheLargestBarTextSize() {
        let header = Self.header(size: .compact)
        let xxxLarge = ViewProbe.size(header, textSize: .xxxLarge)
        #expect(xxxLarge.height > ViewProbe.size(header).height)
        #expect(ViewProbe.size(header, textSize: .accessibility5) == xxxLarge)
    }
}
