import SwiftUI

/// The icons of the design system.
///
/// An icon token is used through its `image`, sized and weighted with a
/// typography token and coloured with a palette token:
///
/// ```swift
/// Icon.globe.image
///     .font(Typography.caption.font)
///     .foregroundStyle(Palette.textSecondary.color)
/// ```
///
/// This is the only place that knows where an icon's artwork comes from. Today
/// every icon is an SF Symbol; an icon drawn for the app is added as an image in
/// the package's asset catalog and returned from `image` in the same way, and
/// nothing that uses the token changes. Components take an `Icon`, never the
/// name of an image.
public enum Icon: CaseIterable, Hashable, Sendable {
    /// A magnifying glass.
    case search
    /// A cross: close, clear, dismiss.
    case close
    /// A chevron pointing back to where the reader came from. It mirrors in
    /// right-to-left layouts.
    case back
    /// A chevron pointing onward, for a row that leads somewhere. It mirrors in
    /// right-to-left layouts.
    case chevron
    /// The outline of a star: off.
    case star
    /// A solid star: on. It differs from `star` in shape, not only in colour.
    case starFilled
    /// A globe.
    case globe
    /// Two people.
    case people
    /// A building with columns.
    case capital
    /// A map pin.
    case pin
    /// A crossed-out wireless signal.
    case offline
    /// An "i" in a circle.
    case info

    /// The icon, ready to be given a font and a colour.
    public var image: Image {
        Image(systemName: systemName)
    }

    /// The SF Symbol that draws the icon.
    var systemName: String {
        switch self {
        case .search: "magnifyingglass"
        case .close: "xmark"
        case .back: "chevron.backward"
        case .chevron: "chevron.forward"
        case .star: "star"
        case .starFilled: "star.fill"
        case .globe: "globe"
        case .people: "person.2"
        case .capital: "building.columns"
        case .pin: "mappin"
        case .offline: "wifi.slash"
        case .info: "info.circle"
        }
    }
}

// MARK: - Preview

#if DEBUG
    /// Every icon, with its name.
    struct IconPreview: View {
        var body: some View {
            TokenPreviewCard {
                ForEach(Icon.allCases, id: \.self) { icon in
                    HStack(spacing: Spacing.spacing12) {
                        icon.image
                            .font(Typography.titleSmall.font)
                            .foregroundStyle(Palette.textPrimary.color)
                            .frame(minWidth: TokenPreviewMetrics.block)
                        TokenPreviewCaption(name: String(describing: icon), detail: icon.systemName)
                    }
                }
            }
        }
    }

    #Preview("Icons") {
        TokenPreviewPage(title: "Icons") { IconPreview() }
    }

    #Preview("Icons — dark, largest text size") {
        TokenPreviewPage(title: "Icons") { IconPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
