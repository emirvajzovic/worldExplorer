import StyleGuide
import SwiftUI

/// The shape of the list while its countries are on their way: a heading and
/// a card of rows, drawn as placeholders. VoiceOver reads it as one element.
struct CountryListSkeletonView: View {
    /// One placeholder row per entry; the number is the length of its name.
    private static let nameLengths = [14, 18, 12, 16, 20, 13, 15, 11, 17]
    private static let regionLength = 8
    private static let shortLength = 2

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.spacing8) {
            StyleSectionHeader(Self.placeholder(Self.shortLength))
                .padding(.leading, Spacing.spacing4)

            VStack(spacing: .zero) {
                ForEach(Self.nameLengths.indices, id: \.self) { index in
                    row(nameLength: Self.nameLengths[index])
                    if index != Self.nameLengths.indices.last {
                        Divider()
                    }
                }
            }
            .background(Palette.card.color, in: CornerRadius.radius16.shape)
        }
        .redacted(reason: .placeholder)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(.countriesLoading))
    }

    private func row(nameLength: Int) -> some View {
        HStack(spacing: Spacing.spacing14) {
            StyleLabel(Self.placeholder(Self.shortLength), typography: .titleLarge)
            VStack(alignment: .leading, spacing: Spacing.spacing2) {
                StyleLabel(Self.placeholder(nameLength), typography: .bodyEmphasized)
                StyleLabel(Self.placeholder(Self.regionLength), typography: .bodySmall, color: .textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.spacing16)
        .padding(.vertical, Spacing.spacing14)
    }

    /// Text that is never read: it only gives a placeholder its width.
    private static func placeholder(_ length: Int) -> String {
        String(repeating: "M", count: length)
    }
}
