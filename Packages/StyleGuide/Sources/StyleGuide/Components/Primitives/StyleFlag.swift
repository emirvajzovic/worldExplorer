import SwiftUI

/// The sizes of a `StyleFlag`. Every size has the proportions of most flags,
/// three by two.
public enum StyleFlagSize: CaseIterable, Hashable, Sendable {
    /// Beside a name: in a row, in a navigation bar.
    case small
    /// The top of a detail screen.
    case large

    /// The size of the frame, in points.
    public var frame: CGSize {
        switch self {
        case .small: CGSize(width: 30, height: 20)
        case .large: CGSize(width: 180, height: 120)
        }
    }

    /// The corners of the frame.
    public var corners: CornerRadius {
        switch self {
        case .small: .radius4
        case .large: .radius14
        }
    }

    /// The typography token of a flag drawn as text — an emoji — so that it
    /// fits the frame.
    public var emoji: Typography {
        switch self {
        case .small: .caption
        case .large: .titleLarge
        }
    }
}

/// The frame of a flag: a fixed size with rounded corners, the picture
/// centred in it.
///
/// ```swift
/// StyleFlag(size: .small) {
///     RemoteImage(url: url, contentMode: .fit) {
///         StyleLabel(country.flagEmoji, typography: StyleFlagSize.small.emoji)
///     }
/// }
/// ```
///
/// The frame does not grow with the text size, and what is drawn in it stops
/// growing at the default text size, so an emoji standing in for the picture
/// keeps to the frame. A flag is decoration — the country's name is always
/// beside it — so it is hidden from VoiceOver.
public struct StyleFlag<Content: View>: View {
    private let size: StyleFlagSize
    private let content: Content

    public init(size: StyleFlagSize, @ViewBuilder content: () -> Content) {
        self.size = size
        self.content = content()
    }

    public var body: some View {
        content
            .dynamicTypeSize(...DynamicTypeSize.large)
            .frame(width: size.frame.width, height: size.frame.height)
            .clipShape(size.corners.shape)
            .accessibilityHidden(true)
    }
}

// MARK: - Preview

#if DEBUG
    /// Both sizes, with an emoji standing in for the picture.
    struct StyleFlagPreview: View {
        var body: some View {
            TokenPreviewCard {
                ForEach(StyleFlagSize.allCases, id: \.self) { size in
                    HStack(spacing: Spacing.spacing12) {
                        StyleFlag(size: size) {
                            StyleLabel("🇨🇭", typography: size.emoji)
                        }
                        .background(Palette.chip.color, in: size.corners.shape)
                        TokenPreviewCaption(
                            name: String(describing: size),
                            detail: "\(Int(size.frame.width)) × \(Int(size.frame.height)) pt · emoji in \(size.emoji)"
                        )
                    }
                }
            }
        }
    }

    #Preview("StyleFlag") {
        TokenPreviewPage(title: "StyleFlag") { StyleFlagPreview() }
    }

    #Preview("StyleFlag — dark, largest text size") {
        TokenPreviewPage(title: "StyleFlag") { StyleFlagPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
