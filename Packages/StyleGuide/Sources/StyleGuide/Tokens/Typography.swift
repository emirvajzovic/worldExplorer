import SwiftUI

/// The type scale.
///
/// Every token is a system text style in the system typeface, so all text
/// follows Dynamic Type up to the largest accessibility size and gets Bold
/// Text for free. Names say what kind of text a token is — a title, body
/// copy, a label, a caption — and never where in the app it appears.
///
/// A token carries the font and the letter spacing. It does not carry letter
/// case or colour: those are decided where the text is shown.
public enum Typography: CaseIterable, Hashable, Sendable {
    /// Large Title, bold — 34 pt at the default text size.
    case titleLarge
    /// Title 2, bold — 22 pt.
    case titleMedium
    /// Title 3, semibold — 20 pt.
    case titleSmall

    /// Headline, semibold — 17 pt. Body-sized text that has to stand out.
    case bodyEmphasized
    /// Body, regular — 17 pt.
    case body
    /// Subheadline, regular — 15 pt.
    case bodySmall

    /// Subheadline, semibold — 15 pt. Short text on a control or a marker.
    case labelEmphasized
    /// Subheadline, medium — 15 pt.
    case label

    /// Footnote, semibold, with 0.4 pt of letter spacing — 13 pt. A small
    /// heading above a group of content; usually shown in uppercase.
    case overline
    /// Footnote, medium — 13 pt.
    case captionEmphasized
    /// Footnote, regular — 13 pt.
    case caption

    /// The Dynamic Type text style the token scales with.
    public var textStyle: Font.TextStyle {
        switch self {
        case .titleLarge: .largeTitle
        case .titleMedium: .title2
        case .titleSmall: .title3
        case .bodyEmphasized: .headline
        case .body: .body
        case .bodySmall, .labelEmphasized, .label: .subheadline
        case .overline, .captionEmphasized, .caption: .footnote
        }
    }

    public var weight: Font.Weight {
        switch self {
        case .titleLarge, .titleMedium: .bold
        case .titleSmall, .bodyEmphasized, .labelEmphasized, .overline: .semibold
        case .label, .captionEmphasized: .medium
        case .body, .bodySmall, .caption: .regular
        }
    }

    /// Extra space between letters, in points. Zero for every token but ``overline``.
    public var tracking: CGFloat {
        self == .overline ? 0.4 : 0
    }

    public var font: Font {
        .system(textStyle, weight: weight)
    }
}

// MARK: - Preview

#if DEBUG
    /// Every typography token, set in its own font, above its text style and weight.
    struct TypographyPreview: View {
        var body: some View {
            TokenPreviewCard {
                ForEach(Typography.allCases, id: \.self) { token in
                    VStack(alignment: .leading, spacing: Spacing.spacing2) {
                        Text(String(describing: token))
                            .font(token.font)
                            .tracking(token.tracking)
                            .textCase(token == .overline ? .uppercase : nil)
                            .foregroundStyle(Palette.textPrimary.color)
                        Text(Self.detail(of: token))
                            .font(Typography.caption.font)
                            .foregroundStyle(Palette.textSecondary.color)
                    }
                }
            }
        }

        static func detail(of token: Typography) -> String {
            let weight = switch token.weight {
            case .bold: "bold"
            case .semibold: "semibold"
            case .medium: "medium"
            default: "regular"
            }
            let tracking = token.tracking == 0 ? "" : " · tracking \(token.tracking)"
            return "\(token.textStyle) · \(weight)\(tracking)"
        }
    }

    #Preview("Typography") {
        TokenPreviewPage(title: "Typography") { TypographyPreview() }
    }

    #Preview("Typography — largest text size") {
        TokenPreviewPage(title: "Typography") { TypographyPreview() }
            .dynamicTypeSize(.accessibility5)
    }
#endif
