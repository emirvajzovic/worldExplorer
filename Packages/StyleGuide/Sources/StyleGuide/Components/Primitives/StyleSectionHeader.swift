import SwiftUI

/// The title above a group of rows or tiles, set in capitals.
///
/// ```swift
/// StyleSectionHeader(.detailBorders(count: country.borders.count))   // "BORDERING COUNTRIES · 9"
/// ```
///
/// The capitals are only how the title is drawn: VoiceOver reads the title as
/// it was written, and announces it as a heading, so the rotor can jump from
/// one group to the next.
public struct StyleSectionHeader: View {
    private let title: StyleText

    /// A header whose title is data, shown as given (in capitals).
    public init(_ title: String) {
        self.title = .verbatim(title)
    }

    /// A header whose title is an entry of a String Catalog.
    public init(_ title: LocalizedStringResource) {
        self.title = .localized(title)
    }

    public var body: some View {
        StyleLabel(title, typography: .overline, color: .textSecondary)
            .textCase(.uppercase)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Preview

#if DEBUG
    /// The headers of the design.
    struct StyleSectionHeaderPreview: View {
        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.spacing16) {
                StyleSectionHeader("A")
                StyleSectionHeader("Bordering countries · 9")
                StyleSectionHeader("4 saved · available offline")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    #Preview("StyleSectionHeader") {
        TokenPreviewPage(title: "StyleSectionHeader") { StyleSectionHeaderPreview() }
    }

    #Preview("StyleSectionHeader — largest text size") {
        TokenPreviewPage(title: "StyleSectionHeader") { StyleSectionHeaderPreview() }
            .dynamicTypeSize(.accessibility5)
    }
#endif
