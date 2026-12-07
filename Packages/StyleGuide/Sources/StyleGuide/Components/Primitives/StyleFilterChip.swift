import SwiftUI

/// A capsule that turns one filter of a list on or off.
///
/// ```swift
/// StyleFilterChip(.filterAll, isSelected: filter == .all) { filter = .all }
/// StyleFilterChip(.filterFavorites, icon: .starFilled, isSelected: filter == .favorites) {
///     filter = .favorites
/// }
/// ```
///
/// A selected chip is filled with the accent colour; an unselected one is a
/// card with an outline. The chip tells assistive technologies that it is
/// selected, so the two states do not differ by colour alone for them.
public struct StyleFilterChip: View {
    private let title: StyleText
    private let icon: Icon?
    private let isSelected: Bool
    private let action: () -> Void

    /// A chip whose title is data, shown exactly as given.
    public init(_ title: String, icon: Icon? = nil, isSelected: Bool, action: @escaping () -> Void) {
        self.init(.verbatim(title), icon: icon, isSelected: isSelected, action: action)
    }

    /// A chip whose title is an entry of a String Catalog.
    public init(
        _ title: LocalizedStringResource,
        icon: Icon? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.init(.localized(title), icon: icon, isSelected: isSelected, action: action)
    }

    private init(_ title: StyleText, icon: Icon?, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        let shape = CornerRadius.radiusCapsule.shape
        Button(action: action) {
            HStack(spacing: Spacing.spacing6) {
                if let icon {
                    icon.image
                        .font(Typography.caption.font)
                        .foregroundStyle(content.color)
                        .accessibilityHidden(true)
                }
                StyleLabel(title, typography: .labelEmphasized, color: content)
            }
            .padding(.horizontal, Spacing.spacing16)
            .padding(.vertical, Spacing.spacing14)
            .background(fill.color, in: shape)
            .overlay {
                if !isSelected {
                    shape.strokeBorder(Palette.controlBorder.color)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var fill: Palette { isSelected ? .accent : .card }
    private var content: Palette { isSelected ? .textOnAccent : .textPrimary }
}

// MARK: - Preview

#if DEBUG
    /// Selected and unselected chips, with and without an icon.
    struct StyleFilterChipPreview: View {
        @State private var showsFavorites = false

        var body: some View {
            TokenPreviewCard {
                StyleFilterChip("All countries", isSelected: !showsFavorites) { showsFavorites = false }
                StyleFilterChip("Favorites", icon: .starFilled, isSelected: showsFavorites) {
                    showsFavorites = true
                }
                StyleFilterChip("Favorites", icon: .starFilled, isSelected: true) {}
            }
        }
    }

    #Preview("StyleFilterChip") {
        TokenPreviewPage(title: "StyleFilterChip") { StyleFilterChipPreview() }
    }

    #Preview("StyleFilterChip — largest text size") {
        TokenPreviewPage(title: "StyleFilterChip") { StyleFilterChipPreview() }
            .dynamicTypeSize(.accessibility5)
    }
#endif
