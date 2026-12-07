import SwiftUI

/// Text drawn with a typography token and a colour token.
///
/// Every piece of text goes through this view, so no screen sets a font or a
/// text colour itself:
///
/// ```swift
/// StyleLabel(.countriesTitle, typography: .titleLarge)
/// StyleLabel(country.region, typography: .bodySmall, color: .textSecondary)
/// StyleLabel(.detailBordersHeader, typography: .overline, color: .textSecondary)
///     .textCase(.uppercase)
/// ```
///
/// The label scales with Dynamic Type and wraps onto as many lines as the text
/// needs; it never truncates. Letter case is not part of a token: apply
/// `textCase(_:)` from outside where the design calls for it.
public struct StyleLabel: View {
    private let text: Text
    private let typography: Typography
    private let color: Palette

    /// A label for text that is data — a name, a number — shown exactly as given.
    public init(_ text: String, typography: Typography, color: Palette = .textPrimary) {
        self.init(.verbatim(text), typography: typography, color: color)
    }

    /// A label for an entry of a String Catalog.
    public init(_ resource: LocalizedStringResource, typography: Typography, color: Palette = .textPrimary) {
        self.init(.localized(resource), typography: typography, color: color)
    }

    /// A label for the text another component of the package was given.
    init(_ text: StyleText, typography: Typography, color: Palette = .textPrimary) {
        self.text = text.text
        self.typography = typography
        self.color = color
    }

    public var body: some View {
        text
            .font(typography.font)
            .tracking(typography.tracking)
            .foregroundStyle(color.color)
    }
}

// MARK: - Preview

#if DEBUG
    /// Every typography token as a label, in three colour tokens.
    struct StyleLabelPreview: View {
        var body: some View {
            TokenPreviewCard {
                ForEach(Typography.allCases, id: \.self) { token in
                    StyleLabel(String(describing: token), typography: token)
                }
                StyleLabel("textSecondary", typography: .body, color: .textSecondary)
                StyleLabel("accent", typography: .body, color: .accent)
                StyleLabel("uppercase, set by the caller", typography: .overline, color: .textSecondary)
                    .textCase(.uppercase)
            }
        }
    }

    #Preview("StyleLabel") {
        TokenPreviewPage(title: "StyleLabel") { StyleLabelPreview() }
    }

    #Preview("StyleLabel — dark, largest text size") {
        TokenPreviewPage(title: "StyleLabel") { StyleLabelPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
