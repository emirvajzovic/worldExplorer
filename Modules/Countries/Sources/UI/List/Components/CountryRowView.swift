import StyleGuide
import SwiftUI

/// One country of the list: flag, name, region, a star if it is a favorite,
/// and a chevron. The whole row is one button.
///
/// At the accessibility text sizes the flag and the star move above the name,
/// so the name has the full width and wraps instead of being cut off.
struct CountryRowView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let row: CountryListViewState.Row
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.spacing14) {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Spacing.spacing4) {
                        HStack(spacing: Spacing.spacing8) {
                            flag
                            favoriteMark
                        }
                        names
                    }
                } else {
                    flag
                    names
                    favoriteMark
                }
                Icon.chevron.image
                    .foregroundStyle(Palette.chevron.color)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.spacing16)
            .padding(.vertical, Spacing.spacing14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(Self.identifier(for: row.code))
    }

    /// The flag is decoration here: the name next to it says the same.
    private var flag: some View {
        StyleLabel(row.flagEmoji, typography: .titleLarge)
            .accessibilityHidden(true)
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: Spacing.spacing2) {
            StyleLabel(row.name, typography: .bodyEmphasized)
            StyleLabel(row.region, typography: .bodySmall, color: .textSecondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var favoriteMark: some View {
        if row.isFavorite {
            Icon.starFilled.image
                .foregroundStyle(Palette.favorite.color)
                .accessibilityLabel(Text(.rowFavorite))
        }
    }

    static func identifier(for code: String) -> String {
        "country-row-\(code)"
    }
}
