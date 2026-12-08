import SwiftUI

/// The one thing to do about a state: a title and what happens on a tap.
public struct StyleStateAction {
    let title: StyleText
    let handler: () -> Void

    /// An action whose title is data, shown exactly as given.
    public init(_ title: String, handler: @escaping () -> Void) {
        self.title = .verbatim(title)
        self.handler = handler
    }

    /// An action whose title is an entry of a String Catalog.
    public init(_ title: LocalizedStringResource, handler: @escaping () -> Void) {
        self.title = .localized(title)
        self.handler = handler
    }
}

/// What a screen shows instead of its content — nothing to show, or a
/// failure: an icon badge, a title, a sentence, optionally a line of technical
/// detail and one action.
///
/// ```swift
/// StyleStateView(icon: .star, title: .emptyFavoritesTitle, message: .emptyFavoritesMessage)
/// StyleStateView(
///     icon: .offline,
///     title: .errorTitle,
///     message: .errorOfflineMessage,
///     detail: error.detail,
///     action: StyleStateAction(.actionTryAgain) { viewModel.retry() }
/// )
/// ```
///
/// The view fills the room it is given and centres itself in it. The title is
/// announced as a heading. The detail is data — a status code, the system's
/// own description of a failure — and is shown exactly as given.
public struct StyleStateView: View {
    private let icon: Icon
    private let title: StyleText
    private let message: StyleText
    private let detail: String?
    private let action: StyleStateAction?

    /// A state whose text is data, shown exactly as given.
    public init(
        icon: Icon,
        title: String,
        message: String,
        detail: String? = nil,
        action: StyleStateAction? = nil
    ) {
        self.init(icon: icon, title: .verbatim(title), message: .verbatim(message), detail: detail, action: action)
    }

    /// A state whose text is entries of a String Catalog.
    public init(
        icon: Icon,
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        detail: String? = nil,
        action: StyleStateAction? = nil
    ) {
        self.init(icon: icon, title: .localized(title), message: .localized(message), detail: detail, action: action)
    }

    private init(icon: Icon, title: StyleText, message: StyleText, detail: String?, action: StyleStateAction?) {
        self.icon = icon
        self.title = title
        self.message = message
        self.detail = detail
        self.action = action
    }

    public var body: some View {
        VStack(spacing: Spacing.spacing20) {
            StyleIconBadge(icon: icon, size: .medium)

            VStack(spacing: Spacing.spacing8) {
                StyleLabel(title, typography: .titleMedium)
                    .accessibilityAddTraits(.isHeader)
                StyleLabel(message, typography: .body, color: .textSecondary)
                if let detail {
                    StyleLabel(detail, typography: .caption, color: .textSecondary)
                }
            }
            .multilineTextAlignment(.center)

            if let action {
                StyleActionButton(action.title, variant: .filled, fullWidth: false, action: action.handler)
            }
        }
        .padding(.vertical, Spacing.spacing24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Preview

#if DEBUG
    /// A state with everything it can hold, and one with the least.
    struct StyleStateViewPreview: View {
        var body: some View {
            VStack(spacing: Spacing.spacing12) {
                StyleStateView(
                    icon: .offline,
                    title: "Something went wrong",
                    message: "You appear to be offline. Check your connection and try again.",
                    detail: "The Internet connection appears to be offline. (-1009)",
                    action: StyleStateAction("Try Again") {}
                )
                StyleStateView(
                    icon: .star,
                    title: "No favorites yet",
                    message: "Countries you mark with a star appear here."
                )
            }
            // A state fills the room it is given; on a page that scrolls it
            // takes the height its content needs.
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    #Preview("StyleStateView") {
        TokenPreviewPage(title: "StyleStateView") { StyleStateViewPreview() }
    }

    #Preview("StyleStateView — dark, largest text size") {
        TokenPreviewPage(title: "StyleStateView") { StyleStateViewPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
