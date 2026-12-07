import SwiftUI

/// The appearance of a `StyleBanner`: the colours of its card, its text and its
/// badge.
public enum StyleBannerType: CaseIterable, Hashable, Sendable {
    /// Something is wrong but the app still works, such as showing saved data
    /// while offline.
    case warning
    /// Something the reader may want to know, such as a refresh that finished.
    case info

    /// The colour of the card.
    public var background: Palette {
        switch self {
        case .warning: .warningBackground
        case .info: .card
        }
    }

    /// The colour of the card's outline.
    public var border: Palette {
        switch self {
        case .warning: .warningBorder
        case .info: .separator
        }
    }

    /// The colour of the title.
    public var title: Palette {
        switch self {
        case .warning, .info: .textPrimary
        }
    }

    /// The colour of the message.
    public var message: Palette {
        switch self {
        case .warning: .warningText
        case .info: .textSecondary
        }
    }

    /// The appearance of the badge that holds the icon.
    public var badge: StyleIconBadgeType {
        switch self {
        case .warning: .warning
        case .info: .accent
        }
    }
}

/// A card that tells the reader about the state of what they are looking at:
/// an icon badge, a title and a message.
///
/// ```swift
/// StyleBanner(type: .warning, icon: .offline, title: .offlineTitle, message: .offlineMessage(savedAt))
/// StyleBanner(type: .info, icon: .info, title: .backOnlineTitle, message: .backOnlineMessage)
/// ```
///
/// The type sets the colours; it does not choose the icon, so a warning can be
/// about anything. The two types also differ by their icon and their words,
/// never by colour alone. The banner fills the width it is given and is read by
/// VoiceOver as one element: the title, then the message.
public struct StyleBanner: View {
    private let type: StyleBannerType
    private let icon: Icon
    private let title: StyleText
    private let message: StyleText

    /// A banner whose text is data, shown exactly as given.
    public init(type: StyleBannerType, icon: Icon, title: String, message: String) {
        self.init(type: type, icon: icon, title: .verbatim(title), message: .verbatim(message))
    }

    /// A banner whose text is entries of a String Catalog.
    public init(
        type: StyleBannerType,
        icon: Icon,
        title: LocalizedStringResource,
        message: LocalizedStringResource
    ) {
        self.init(type: type, icon: icon, title: .localized(title), message: .localized(message))
    }

    private init(type: StyleBannerType, icon: Icon, title: StyleText, message: StyleText) {
        self.type = type
        self.icon = icon
        self.title = title
        self.message = message
    }

    public var body: some View {
        let shape = CornerRadius.radius16.shape
        HStack(alignment: .top, spacing: Spacing.spacing12) {
            StyleIconBadge(icon: icon, size: .small, type: type.badge)
            VStack(alignment: .leading, spacing: Spacing.spacing2) {
                StyleLabel(title, typography: .bodyEmphasized, color: type.title)
                StyleLabel(message, typography: .bodySmall, color: type.message)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.spacing16)
        .padding(.vertical, Spacing.spacing14)
        .background(type.background.color, in: shape)
        .overlay { shape.strokeBorder(type.border.color) }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preview

#if DEBUG
    /// Both types, with the text of the design.
    struct StyleBannerPreview: View {
        var body: some View {
            VStack(spacing: Spacing.spacing12) {
                StyleBanner(
                    type: .warning,
                    icon: .offline,
                    title: "You’re offline",
                    message: "Showing countries saved today at 09:41. They refresh on their own when you reconnect."
                )
                StyleBanner(
                    type: .info,
                    icon: .info,
                    title: "Back online",
                    message: "Countries refreshed in the background a moment ago."
                )
            }
        }
    }

    #Preview("StyleBanner") {
        TokenPreviewPage(title: "StyleBanner") { StyleBannerPreview() }
    }

    #Preview("StyleBanner — dark, largest text size") {
        TokenPreviewPage(title: "StyleBanner") { StyleBannerPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
