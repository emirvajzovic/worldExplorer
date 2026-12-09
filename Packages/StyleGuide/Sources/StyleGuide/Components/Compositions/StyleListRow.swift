import SwiftUI

/// A small mark at the end of a `StyleListRow`, before its chevron: an icon
/// that says something about the row, such as a star on a favorite.
///
/// The mark has no text, so the label is required: it is what VoiceOver reads
/// for it, after the row's title and subtitle.
public struct StyleListRowAccessory {
    let icon: Icon
    let color: Palette
    let label: StyleText

    /// A mark whose spoken label is data, used exactly as given.
    public init(icon: Icon, color: Palette = .textSecondary, accessibilityLabel: String) {
        self.icon = icon
        self.color = color
        label = .verbatim(accessibilityLabel)
    }

    /// A mark whose spoken label is an entry of a String Catalog.
    public init(icon: Icon, color: Palette = .textSecondary, accessibilityLabel: LocalizedStringResource) {
        self.icon = icon
        self.color = color
        label = .localized(accessibilityLabel)
    }
}

/// A row that leads somewhere: a leading text or picture such as a flag, a
/// title, a subtitle, an optional mark and a chevron. The whole row is one
/// button.
///
/// ```swift
/// StyleListRow(leading: country.flag, title: country.name, subtitle: country.region) {
///     viewModel.open(country)
/// }
/// StyleListRow(
///     leading: "🇦🇩",
///     title: "Andorra",
///     subtitle: "Europe",
///     accessory: StyleListRowAccessory(icon: .starFilled, color: .favorite, accessibilityLabel: .rowFavorite)
/// ) { … }
/// StyleListRow(leading: { StyleFlag(size: .small) { flagImage } }, title: "Austria") { … }
/// ```
///
/// The texts are data and are shown exactly as given. What leads the row is
/// decoration — the title beside it says the same — and is hidden from
/// VoiceOver, as is the chevron. A picture that leads the row brings its own
/// size.
///
/// At the accessibility text sizes what leads the row and the mark move above
/// the title, so the title has the full width and wraps instead of being cut
/// off.
///
/// The row draws no background: put it on a card with `cardRow(_:)`.
public struct StyleListRow<Leading: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let leading: Leading?
    private let title: String
    private let subtitle: String?
    private let accessory: StyleListRowAccessory?
    private let action: () -> Void

    /// A row led by a view of the caller's, such as the picture of a flag.
    public init(
        @ViewBuilder leading: () -> Leading,
        title: String,
        subtitle: String? = nil,
        accessory: StyleListRowAccessory? = nil,
        action: @escaping () -> Void
    ) {
        self.init(leading: leading(), title: title, subtitle: subtitle, accessory: accessory, action: action)
    }

    private init(
        leading: Leading?,
        title: String,
        subtitle: String?,
        accessory: StyleListRowAccessory?,
        action: @escaping () -> Void
    ) {
        self.leading = leading
        self.title = title
        self.subtitle = subtitle
        self.accessory = accessory
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.spacing14) {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Spacing.spacing4) {
                        HStack(spacing: Spacing.spacing8) {
                            leadingText
                            accessoryMark
                        }
                        texts
                    }
                } else {
                    leadingText
                    texts
                    accessoryMark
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
    }

    @ViewBuilder
    private var leadingText: some View {
        if let leading {
            leading
                .accessibilityHidden(true)
        }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.spacing2) {
            StyleLabel(title, typography: .bodyEmphasized)
            if let subtitle {
                StyleLabel(subtitle, typography: .bodySmall, color: .textSecondary)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var accessoryMark: some View {
        if let accessory {
            accessory.icon.image
                .foregroundStyle(accessory.color.color)
                .accessibilityLabel(accessory.label.text)
        }
    }
}

public extension StyleListRow where Leading == StyleLabel {
    /// A row led by a short text, such as the emoji of a flag, or by nothing.
    init(
        leading: String? = nil,
        title: String,
        subtitle: String? = nil,
        accessory: StyleListRowAccessory? = nil,
        action: @escaping () -> Void
    ) {
        self.init(
            leading: leading.map { StyleLabel($0, typography: .titleLarge) },
            title: title,
            subtitle: subtitle,
            accessory: accessory,
            action: action
        )
    }
}

// MARK: - Preview

#if DEBUG
    /// Three rows on one card: with a mark, without one, and a title alone.
    struct StyleListRowPreview: View {
        var body: some View {
            VStack(spacing: .zero) {
                StyleListRow(
                    leading: "🇦🇩",
                    title: "Andorra",
                    subtitle: "Europe",
                    accessory: StyleListRowAccessory(icon: .starFilled, color: .favorite, accessibilityLabel: "Favorite")
                ) {}
                    .cardRow(.first)
                StyleListRow(leading: "🇨🇩", title: "Democratic Republic of the Congo", subtitle: "Africa") {}
                    .cardRow(.middle)
                StyleListRow(title: "A row with a title alone") {}
                    .cardRow(.last)
            }
        }
    }

    #Preview("StyleListRow") {
        TokenPreviewPage(title: "StyleListRow") { StyleListRowPreview() }
    }

    #Preview("StyleListRow — dark, largest text size") {
        TokenPreviewPage(title: "StyleListRow") { StyleListRowPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
