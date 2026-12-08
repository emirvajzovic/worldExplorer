import StyleGuide
import SwiftUI

/// What the list shows instead of countries: an icon, a title, a sentence,
/// optionally a line of technical detail and one thing to do about it.
struct CountriesStateView: View {
    struct Action {
        let title: String
        let handler: () -> Void

        init(title: String, handler: @escaping () -> Void) {
            self.title = title
            self.handler = handler
        }
    }

    private let icon: Icon
    private let title: String
    private let message: String
    private let detail: String?
    private let action: Action?

    init(
        icon: Icon,
        title: String,
        message: String,
        detail: String? = nil,
        action: Action? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.detail = detail
        self.action = action
    }

    var body: some View {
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
                StyleActionButton(action.title, action: action.handler)
            }
        }
        .padding(.vertical, Spacing.spacing24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
