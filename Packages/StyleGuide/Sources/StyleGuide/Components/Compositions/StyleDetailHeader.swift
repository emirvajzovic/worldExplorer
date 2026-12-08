import SwiftUI

/// The sizes of a `StyleDetailHeader`.
public enum StyleDetailHeaderSize: CaseIterable, Hashable, Sendable {
    /// The top of a detail screen: the picture above a large title.
    case large
    /// The same header made small enough for a navigation bar: the picture
    /// beside the title, on one line each.
    case compact

    /// The typography token of the title.
    public var title: Typography {
        switch self {
        case .large: .titleLarge
        case .compact: .bodyEmphasized
        }
    }

    /// The typography token of the subtitle.
    public var subtitle: Typography {
        switch self {
        case .large: .bodySmall
        case .compact: .caption
        }
    }

    /// The gap between the picture and the texts.
    public var spacing: CGFloat {
        switch self {
        case .large: Spacing.spacing16
        case .compact: Spacing.spacing8
        }
    }

    /// The most lines a text takes: none for the large header, which wraps;
    /// one for the compact one, which a navigation bar has room for.
    public var lineLimit: Int? {
        switch self {
        case .large: nil
        case .compact: 1
        }
    }

    /// The largest text size the header follows. The compact header stops
    /// growing where the system's bar titles do.
    public var largestTextSize: DynamicTypeSize {
        switch self {
        case .large: .accessibility5
        case .compact: .xxxLarge
        }
    }
}

/// The top of a detail screen: a picture such as a flag, a title and an
/// optional subtitle, aligned to the leading edge.
///
/// ```swift
/// StyleDetailHeader(title: "Germany", subtitle: "Federal Republic of Germany") {
///     StyleFlag(size: .large) { flagImage }
/// }
/// StyleDetailHeader(title: "Germany", subtitle: "Federal Republic of Germany", size: .compact) {
///     StyleFlag(size: .small) { flagImage }
/// }
/// ```
///
/// The title and subtitle are data and are shown exactly as given. The large
/// header wraps every text and grows with it, and its title is announced as a
/// heading. The compact one is meant for a navigation bar once the large one
/// has scrolled away: its texts keep to one line and stop growing at
/// `xxxLarge`, as the system's bar titles do — the full title stays in the
/// content. VoiceOver reads it as one element.
///
/// The picture brings its own size, and is the caller's to describe or hide.
public struct StyleDetailHeader<Media: View>: View {
    private let title: String
    private let subtitle: String?
    private let size: StyleDetailHeaderSize
    private let media: Media

    public init(
        title: String,
        subtitle: String? = nil,
        size: StyleDetailHeaderSize = .large,
        @ViewBuilder media: () -> Media
    ) {
        self.title = title
        self.subtitle = subtitle
        self.size = size
        self.media = media()
    }

    public var body: some View {
        switch size {
        case .large:
            VStack(alignment: .leading, spacing: size.spacing) {
                media
                texts
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .compact:
            HStack(spacing: size.spacing) {
                media
                texts
            }
            .dynamicTypeSize(...size.largestTextSize)
            .accessibilityElement(children: .combine)
        }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.spacing2) {
            StyleLabel(title, typography: size.title)
                .accessibilityAddTraits(size == .large ? .isHeader : [])
            if let subtitle {
                StyleLabel(subtitle, typography: size.subtitle, color: .textSecondary)
            }
        }
        .lineLimit(size.lineLimit)
        .multilineTextAlignment(.leading)
    }
}

// MARK: - Preview

#if DEBUG
    /// Both sizes, with a long subtitle.
    struct StyleDetailHeaderPreview: View {
        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.spacing24) {
                StyleDetailHeader(title: "Germany", subtitle: "Federal Republic of Germany") {
                    StyleFlag(size: .large) { StyleLabel("🇩🇪", typography: .titleLarge) }
                }
                StyleDetailHeader(
                    title: "United Kingdom",
                    subtitle: "United Kingdom of Great Britain and Northern Ireland",
                    size: .compact
                ) {
                    StyleFlag(size: .small) { StyleLabel("🇬🇧", typography: .caption) }
                }
            }
        }
    }

    #Preview("StyleDetailHeader") {
        TokenPreviewPage(title: "StyleDetailHeader") { StyleDetailHeaderPreview() }
    }

    #Preview("StyleDetailHeader — dark, largest text size") {
        TokenPreviewPage(title: "StyleDetailHeader") { StyleDetailHeaderPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
