import StyleGuide
import SwiftUI
import Testing

@MainActor
@Suite
struct StyleFlagTests {
    struct SizeRow: Sendable {
        let size: StyleFlagSize
        let frame: CGSize
        let corners: CornerRadius
        let emoji: Typography
    }

    nonisolated static let sizes = [
        SizeRow(size: .small, frame: CGSize(width: 30, height: 20), corners: .radius4, emoji: .caption),
        SizeRow(size: .large, frame: CGSize(width: 180, height: 120), corners: .radius14, emoji: .titleLarge),
    ]

    @Test
    func sizesAreTheDesigns() {
        #expect(StyleFlagSize.allCases == [.small, .large])
    }

    @Test(arguments: sizes)
    func sizeHasTheDesignFrameCornersAndEmojiToken(row: SizeRow) {
        #expect(row.size.frame == row.frame)
        #expect(row.size.corners == row.corners)
        #expect(row.size.emoji == row.emoji)
    }

    @Test(arguments: sizes, [DynamicTypeSize.large, .accessibility5])
    func flagKeepsItsFrameAtEveryTextSize(row: SizeRow, textSize: DynamicTypeSize) {
        let flag = StyleFlag(size: row.size) { StyleLabel("🇨🇭", typography: row.size.emoji) }
        #expect(ViewProbe.size(flag, textSize: textSize) == row.frame)
    }

    @Test
    func whatIsDrawnIsClippedToTheRoundedFrame() throws {
        let flag = StyleFlag(size: .large) { Palette.accent.color }
        let bitmap = try ViewProbe.bitmap(of: flag)
        #expect(bitmap.has(ViewProbe.components(of: .accent), x: bitmap.size.width / 2, y: bitmap.midY))
        #expect(bitmap.has(ViewProbe.backdrop, x: 0.5, y: 0.5))
    }
}
