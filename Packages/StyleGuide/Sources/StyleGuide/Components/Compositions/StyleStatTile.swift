import SwiftUI

/// One fact on a card of its own: an icon and a label, the value, and
/// optionally a line of detail under it.
///
/// ```swift
/// StyleStatTile(icon: .people, label: "Population", value: "83.2M", detail: "83,240,525")
/// StyleStatTile(icon: .capital, label: .detailCapital, value: "Berlin")
/// ```
///
/// The value and the detail are data and are shown exactly as given. Tiles
/// are meant to stand in a grid: a tile takes the whole width and height it
/// is offered, so the tiles of one row are as tall as the tallest of them.
/// Every text wraps, and the tile grows with it.
///
/// VoiceOver reads a tile as one element — the label, then the value, then
/// the detail. The icon is decoration.
public struct StyleStatTile: View {
    private let icon: Icon
    private let label: StyleText
    private let value: String
    private let detail: String?

    /// A tile whose label is data, shown exactly as given.
    public init(icon: Icon, label: String, value: String, detail: String? = nil) {
        self.init(icon: icon, label: .verbatim(label), value: value, detail: detail)
    }

    /// A tile whose label is an entry of a String Catalog.
    public init(icon: Icon, label: LocalizedStringResource, value: String, detail: String? = nil) {
        self.init(icon: icon, label: .localized(label), value: value, detail: detail)
    }

    private init(icon: Icon, label: StyleText, value: String, detail: String?) {
        self.icon = icon
        self.label = label
        self.value = value
        self.detail = detail
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.spacing6) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.spacing4) {
                icon.image
                    .font(Typography.caption.font)
                    .foregroundStyle(Palette.accent.color)
                    .accessibilityHidden(true)
                StyleLabel(label, typography: .caption, color: .textSecondary)
            }
            VStack(alignment: .leading, spacing: Spacing.spacing2) {
                StyleLabel(value, typography: .titleSmall)
                if let detail {
                    StyleLabel(detail, typography: .caption, color: .textSecondary)
                }
            }
        }
        .multilineTextAlignment(.leading)
        .padding(Spacing.spacing16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Palette.card.color, in: CornerRadius.radius16.shape)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preview

#if DEBUG
    /// Four tiles in a grid of two columns, one with a detail and one whose
    /// value wraps.
    struct StyleStatTilePreview: View {
        var body: some View {
            Grid(horizontalSpacing: Spacing.spacing12, verticalSpacing: Spacing.spacing12) {
                GridRow {
                    StyleStatTile(icon: .people, label: "Population", value: "83.2M", detail: "83,240,525")
                    StyleStatTile(icon: .capital, label: "Capital", value: "Berlin")
                }
                GridRow {
                    StyleStatTile(icon: .globe, label: "Region", value: "Europe")
                    StyleStatTile(icon: .pin, label: "Subregion", value: "Western Europe")
                }
            }
        }
    }

    #Preview("StyleStatTile") {
        TokenPreviewPage(title: "StyleStatTile") { StyleStatTilePreview() }
    }

    #Preview("StyleStatTile — dark, largest text size") {
        TokenPreviewPage(title: "StyleStatTile") { StyleStatTilePreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
