import SwiftUI
import UIKit

/// The colour tokens.
///
/// Ten tokens are colour sets in the package's asset catalog; the other eight
/// are system colours, which follow Dark Mode and Increase Contrast on their
/// own. Use a token through its ``color``:
///
/// ```swift
/// label.foregroundStyle(Palette.textSecondary.color)
/// row.background(Palette.card.color)
/// ```
public enum Palette: CaseIterable, Hashable, Sendable {
    // Surfaces
    /// The screen background. System grouped background.
    case background
    /// A raised surface on the background. System secondary grouped background.
    case card
    /// A small filled area on a card. System gray 6.
    case chip

    // Text
    /// Titles, names and body copy. The system's primary label colour.
    case textPrimary
    /// Supporting text.
    case textSecondary

    // Accent
    /// The brand colour: fills, selection, tinted icons.
    case accent
    /// A pale accent fill.
    case accentSoft
    /// Text and icons on ``accentSoft``.
    case accentOnSoft
    /// Text and icons on an ``accent`` fill. White.
    case textOnAccent

    /// The "on" state of a favourite marker. For icons only, never for text.
    case favorite

    // Warning
    case warningBackground
    case warningBorder
    /// The fill behind a warning icon.
    case warningIconFill
    case warningIcon
    case warningText

    // Lines and marks
    /// Dividers between rows. The system separator.
    case separator
    /// The outline of an unselected control. System gray 3.
    case controlBorder
    /// Disclosure marks. The system's tertiary label colour.
    case chevron

    public var color: Color {
        switch self {
        case .background: Color(uiColor: .systemGroupedBackground)
        case .card: Color(uiColor: .secondarySystemGroupedBackground)
        case .chip: Color(uiColor: .systemGray6)
        case .textPrimary: Color(uiColor: .label)
        case .textSecondary: Color(.textSecondary)
        case .accent: Color(.accent)
        case .accentSoft: Color(.accentSoft)
        case .accentOnSoft: Color(.accentOnSoft)
        case .textOnAccent: Color(uiColor: .white)
        case .favorite: Color(.favorite)
        case .warningBackground: Color(.warningBackground)
        case .warningBorder: Color(.warningBorder)
        case .warningIconFill: Color(.warningIconFill)
        case .warningIcon: Color(.warningIcon)
        case .warningText: Color(.warningText)
        case .separator: Color(uiColor: .separator)
        case .controlBorder: Color(uiColor: .systemGray3)
        case .chevron: Color(uiColor: .tertiaryLabel)
        }
    }
}

// MARK: - Preview

#if DEBUG
    /// Every colour token as a swatch, in the order of the scale.
    struct PalettePreview: View {
        var body: some View {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: TokenPreviewMetrics.swatchMinimumWidth), spacing: Spacing.spacing12)],
                alignment: .leading,
                spacing: Spacing.spacing12
            ) {
                ForEach(Palette.allCases, id: \.self) { token in
                    VStack(alignment: .leading, spacing: 0) {
                        Rectangle()
                            .fill(token.color)
                            .frame(height: TokenPreviewMetrics.swatchHeight)
                        Text(String(describing: token))
                            .font(Typography.captionEmphasized.font)
                            .foregroundStyle(Palette.textPrimary.color)
                            .padding(Spacing.spacing8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.card.color)
                    .clipShape(CornerRadius.radius14.shape)
                    .overlay {
                        CornerRadius.radius14.shape
                            .strokeBorder(Palette.controlBorder.color, lineWidth: TokenPreviewMetrics.outline)
                    }
                }
            }
        }
    }

    #Preview("Colours — light") {
        TokenPreviewPage(title: "Colours") { PalettePreview() }
            .preferredColorScheme(.light)
    }

    #Preview("Colours — dark") {
        TokenPreviewPage(title: "Colours") { PalettePreview() }
            .preferredColorScheme(.dark)
    }
#endif
