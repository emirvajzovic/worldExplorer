#if DEBUG
    import SwiftUI

    /// The page a token preview sits on: a title above scrolling content, on
    /// the screen background. Debug builds only.
    struct TokenPreviewPage<Content: View>: View {
        let title: String
        @ViewBuilder let content: Content

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.spacing16) {
                    Text(title)
                        .font(Typography.titleMedium.font)
                        .foregroundStyle(Palette.textPrimary.color)
                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.spacing16)
            }
            .background(Palette.background.color)
        }
    }

    /// A white card that groups the samples of one preview.
    struct TokenPreviewCard<Content: View>: View {
        @ViewBuilder let content: Content

        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.spacing12) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.spacing16)
            .background(Palette.card.color, in: CornerRadius.radius16.shape)
        }
    }

    /// The name of a token over a line of detail.
    struct TokenPreviewCaption: View {
        let name: String
        let detail: String

        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.spacing2) {
                Text(name)
                    .font(Typography.bodyEmphasized.font)
                    .foregroundStyle(Palette.textPrimary.color)
                Text(detail)
                    .font(Typography.caption.font)
                    .foregroundStyle(Palette.textSecondary.color)
            }
        }
    }

    /// Sizes that only the previews need.
    enum TokenPreviewMetrics {
        static let block: CGFloat = 24
        static let sample = CGSize(width: 96, height: 48)
        static let swatchHeight: CGFloat = 56
        static let swatchMinimumWidth: CGFloat = 140
        static let outline: CGFloat = 1
    }
#endif
