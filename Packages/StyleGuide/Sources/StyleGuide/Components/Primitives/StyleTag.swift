import SwiftUI

/// A short piece of text on a chip-coloured capsule: one value of a set, such
/// as one of a country's languages. It is not a control.
///
/// ```swift
/// ForEach(country.languages, id: \.self) { StyleTag($0) }
/// ```
///
/// A tag sits on a card. It is as wide as its text; arranging several tags in
/// rows that wrap is the work of the view that holds them.
public struct StyleTag: View {
    private let text: StyleText

    /// A tag whose text is data, shown exactly as given.
    public init(_ text: String) {
        self.text = .verbatim(text)
    }

    /// A tag whose text is an entry of a String Catalog.
    public init(_ text: LocalizedStringResource) {
        self.text = .localized(text)
    }

    public var body: some View {
        StyleLabel(text, typography: .label)
            .padding(.horizontal, Spacing.spacing12)
            .padding(.vertical, Spacing.spacing6)
            .background(Palette.chip.color, in: CornerRadius.radiusCapsule.shape)
    }
}

// MARK: - Preview

#if DEBUG
    /// A few tags on a card.
    struct StyleTagPreview: View {
        var body: some View {
            TokenPreviewCard {
                StyleTag("French")
                StyleTag("Swiss German")
                StyleTag("Italian")
                StyleTag("Romansh")
            }
        }
    }

    #Preview("StyleTag") {
        TokenPreviewPage(title: "StyleTag") { StyleTagPreview() }
    }

    #Preview("StyleTag — dark, largest text size") {
        TokenPreviewPage(title: "StyleTag") { StyleTagPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
