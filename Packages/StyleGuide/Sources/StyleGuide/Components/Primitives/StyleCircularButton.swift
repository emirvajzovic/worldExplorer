import SwiftUI

/// The sizes of a `StyleCircularButton`.
public enum StyleCircularButtonSize: CaseIterable, Hashable, Sendable {
    case regular, large, xLarge

    /// The diameter of the circle, in points.
    public var diameter: CGFloat {
        switch self {
        case .regular: 44
        case .large: 56
        case .xLarge: 64
        }
    }

    /// The typography token the icon is sized and weighted by.
    public var icon: Typography {
        switch self {
        case .regular: .bodyEmphasized
        case .large: .titleSmall
        case .xLarge: .titleMedium
        }
    }
}

/// A round button that shows one icon: search, close, back, favourite.
///
/// ```swift
/// StyleCircularButton(icon: .back, accessibilityLabel: .back) { dismiss() }
/// StyleCircularButton(icon: .starFilled, accessibilityLabel: .removeFavorite, color: .favorite) {
///     viewModel.toggleFavorite()
/// }
/// ```
///
/// The circle is interactive glass (see `glass(_:in:)`): Liquid Glass from
/// iOS 26, the card colour before.
///
/// The button has no text, so the label is required: it is what VoiceOver and
/// Voice Control call the button, and what the Large Content Viewer shows.
///
/// The circle keeps its diameter at every text size. The icon follows Dynamic
/// Type up to `xxxLarge`, where it still fits the circle; above that, a long
/// press shows it enlarged in the Large Content Viewer.
public struct StyleCircularButton: View {
    private let icon: Icon
    private let label: StyleText
    private let size: StyleCircularButtonSize
    private let color: Palette
    private let action: () -> Void

    /// A button whose spoken label is data, used exactly as given.
    public init(
        icon: Icon,
        accessibilityLabel: String,
        size: StyleCircularButtonSize = .regular,
        color: Palette = .textPrimary,
        action: @escaping () -> Void
    ) {
        self.init(icon: icon, label: .verbatim(accessibilityLabel), size: size, color: color, action: action)
    }

    /// A button whose spoken label is an entry of a String Catalog.
    public init(
        icon: Icon,
        accessibilityLabel: LocalizedStringResource,
        size: StyleCircularButtonSize = .regular,
        color: Palette = .textPrimary,
        action: @escaping () -> Void
    ) {
        self.init(icon: icon, label: .localized(accessibilityLabel), size: size, color: color, action: action)
    }

    private init(
        icon: Icon,
        label: StyleText,
        size: StyleCircularButtonSize,
        color: Palette,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.label = label
        self.size = size
        self.color = color
        self.action = action
    }

    public var body: some View {
        let shape = CornerRadius.radiusCapsule.shape
        Button(action: action) {
            icon.image
                .font(size.icon.font)
                .foregroundStyle(color.color)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(width: size.diameter, height: size.diameter)
                .glass(.regular.interactive(), in: .radiusCapsule)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label.text)
        .accessibilityShowsLargeContentViewer {
            Label {
                label.text
            } icon: {
                icon.image
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
    /// The three sizes, and the icons the design uses, on the screen background.
    struct StyleCircularButtonPreview: View {
        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.spacing12) {
                ForEach(StyleCircularButtonSize.allCases, id: \.self) { size in
                    HStack(spacing: Spacing.spacing12) {
                        StyleCircularButton(icon: .search, accessibilityLabel: "Search", size: size) {}
                        TokenPreviewCaption(
                            name: String(describing: size),
                            detail: "\(Int(size.diameter)) pt · icon in \(size.icon)"
                        )
                    }
                }
                HStack(spacing: Spacing.spacing12) {
                    StyleCircularButton(icon: .close, accessibilityLabel: "Close") {}
                    StyleCircularButton(icon: .back, accessibilityLabel: "Back") {}
                    StyleCircularButton(icon: .star, accessibilityLabel: "Add to favorites", color: .favorite) {}
                    StyleCircularButton(
                        icon: .starFilled, accessibilityLabel: "Remove from favorites", color: .favorite
                    ) {}
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    #Preview("StyleCircularButton") {
        TokenPreviewPage(title: "StyleCircularButton") { StyleCircularButtonPreview() }
    }

    #Preview("StyleCircularButton — dark") {
        TokenPreviewPage(title: "StyleCircularButton") { StyleCircularButtonPreview() }
            .preferredColorScheme(.dark)
    }
#endif
