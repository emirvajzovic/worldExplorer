import SwiftUI

/// The appearance of an `StyleIconBadge`: the colours of its circle and of what is
/// drawn on it.
public enum StyleIconBadgeType: CaseIterable, Hashable, Sendable {
    /// The usual badge, in the soft accent colour.
    case accent
    /// A badge that marks a problem, such as being offline.
    case warning

    /// The colour of the circle.
    public var fill: Palette {
        switch self {
        case .accent: .accentSoft
        case .warning: .warningIconFill
        }
    }

    /// The colour of an icon on the circle.
    public var icon: Palette {
        switch self {
        case .accent: .accent
        case .warning: .warningIcon
        }
    }

    /// The colour of text on the circle. On the soft accent the
    /// palette sets text in a darker colour than icons, for contrast.
    public var text: Palette {
        switch self {
        case .accent: .accentOnSoft
        case .warning: .warningIcon
        }
    }
}

/// The sizes of an `StyleIconBadge`.
public enum StyleIconBadgeSize: CaseIterable, Hashable, Sendable {
    case small, medium, large

    /// The diameter of the circle, in points.
    public var diameter: CGFloat {
        switch self {
        case .small: 44
        case .medium: 76
        case .large: 96
        }
    }

    /// The typography token the icon or the text is sized and weighted by.
    public var content: Typography {
        switch self {
        case .small: .labelEmphasized
        case .medium: .titleMedium
        case .large: .titleLarge
        }
    }
}

/// A tinted circle with an icon or a short piece of text, such as a currency
/// symbol, on it. It is not a control.
///
/// ```swift
/// StyleIconBadge(icon: .offline, size: .medium, type: .warning)
/// StyleIconBadge(text: currency.symbol)              // "€", "Fr."
/// ```
///
/// An icon badge is decoration unless it is given an accessibility label; give
/// it one only when the icon says something the text beside it does not. A
/// text badge is read as its text unless a label replaces it.
///
/// The circle keeps its diameter at every text size. Its content follows
/// Dynamic Type up to `xxxLarge`, where it still fits the circle, and text too
/// long for the circle is scaled down instead of being cut off.
public struct StyleIconBadge: View {
    private enum Content {
        case icon(Icon)
        case text(String)
    }

    private let content: Content
    private let size: StyleIconBadgeSize
    private let type: StyleIconBadgeType
    private let label: LocalizedStringResource?

    /// A badge that shows an icon.
    public init(
        icon: Icon,
        size: StyleIconBadgeSize = .small,
        type: StyleIconBadgeType = .accent,
        accessibilityLabel: LocalizedStringResource? = nil
    ) {
        content = .icon(icon)
        self.size = size
        self.type = type
        label = accessibilityLabel
    }

    /// A badge that shows a short piece of text, such as a currency symbol,
    /// exactly as given.
    public init(
        text: String,
        size: StyleIconBadgeSize = .small,
        type: StyleIconBadgeType = .accent,
        accessibilityLabel: LocalizedStringResource? = nil
    ) {
        content = .text(text)
        self.size = size
        self.type = type
        label = accessibilityLabel
    }

    public var body: some View {
        Group {
            switch content {
            case let .icon(icon):
                icon.image
                    .font(size.content.font)
                    .foregroundStyle(type.icon.color)
            case let .text(text):
                StyleLabel(text, typography: size.content, color: type.text)
                    .lineLimit(1)
                    .minimumScaleFactor(Self.smallestTextScale)
                    .padding(.horizontal, Spacing.spacing4)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(width: size.diameter, height: size.diameter)
        .background(type.fill.color, in: CornerRadius.radiusCapsule.shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenText)
        .accessibilityAddTraits(isImage ? .isImage : [])
        .accessibilityHidden(isDecoration)
    }

    /// How far the text may shrink to fit the circle.
    private static let smallestTextScale: CGFloat = 0.5

    private var spokenText: Text {
        if let label { return Text(label) }
        if case let .text(text) = content { return Text(verbatim: text) }
        return Text(verbatim: "")
    }

    private var isImage: Bool {
        if case .icon = content { true } else { false }
    }

    private var isDecoration: Bool {
        isImage && label == nil
    }
}

// MARK: - Preview

#if DEBUG
    /// Every size in both types, and text badges.
    struct StyleIconBadgePreview: View {
        var body: some View {
            TokenPreviewCard {
                ForEach(StyleIconBadgeSize.allCases, id: \.self) { size in
                    HStack(spacing: Spacing.spacing12) {
                        StyleIconBadge(icon: .globe, size: size)
                        StyleIconBadge(icon: .offline, size: size, type: .warning)
                    }
                    TokenPreviewCaption(
                        name: String(describing: size),
                        detail: "\(Int(size.diameter)) pt · content in \(size.content)"
                    )
                }
                HStack(spacing: Spacing.spacing12) {
                    StyleIconBadge(text: "€")
                    StyleIconBadge(text: "Fr.")
                    StyleIconBadge(text: "Bs.S.")
                    StyleIconBadge(text: "!", type: .warning)
                }
            }
        }
    }

    #Preview("StyleIconBadge") {
        TokenPreviewPage(title: "StyleIconBadge") { StyleIconBadgePreview() }
    }

    #Preview("StyleIconBadge — dark, largest text size") {
        TokenPreviewPage(title: "StyleIconBadge") { StyleIconBadgePreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
