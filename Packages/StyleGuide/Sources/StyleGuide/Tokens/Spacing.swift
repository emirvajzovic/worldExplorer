import CoreGraphics

/// The spacing scale, in points.
///
/// Every gap, padding and stack spacing in the app is one of these values.
/// Each token is named after its value, so a call site reads as the distance
/// it produces: `.padding(Spacing.spacing12)`.
public enum Spacing {
    public static let spacing2: CGFloat = 2
    public static let spacing4: CGFloat = 4
    public static let spacing6: CGFloat = 6
    public static let spacing8: CGFloat = 8
    public static let spacing12: CGFloat = 12
    public static let spacing14: CGFloat = 14
    public static let spacing16: CGFloat = 16
    public static let spacing20: CGFloat = 20
    public static let spacing24: CGFloat = 24

    /// Every token, ascending.
    public static let all: [CGFloat] = [
        spacing2, spacing4, spacing6, spacing8, spacing12, spacing14, spacing16, spacing20, spacing24,
    ]
}

// MARK: - Preview

#if DEBUG
    import SwiftUI

    /// Every spacing token, shown as the gap between two blocks.
    struct SpacingPreview: View {
        var body: some View {
            TokenPreviewCard {
                ForEach(Spacing.all, id: \.self) { value in
                    HStack(spacing: Spacing.spacing12) {
                        TokenPreviewCaption(name: "spacing\(Int(value))", detail: "\(Int(value)) pt")
                        Spacer(minLength: Spacing.spacing8)
                        HStack(spacing: value) {
                            block
                            block
                        }
                    }
                }
            }
        }

        private var block: some View {
            CornerRadius.radius4.shape
                .fill(Palette.accent.color)
                .frame(width: TokenPreviewMetrics.block, height: TokenPreviewMetrics.block)
        }
    }

    #Preview("Spacing") {
        TokenPreviewPage(title: "Spacing") { SpacingPreview() }
    }
#endif
