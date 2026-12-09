import SwiftUI

/// How a `StyleActionButton` looks: the colours of its title, fill and outline.
public enum StyleActionButtonVariant: CaseIterable, Hashable, Sendable {
    /// The main action of a screen: an accent capsule.
    case filled
    /// A second action beside a filled one: an accent outline.
    case bordered
    /// The least prominent action: the title alone.
    case plain

    /// The colour of the title.
    public var label: Palette {
        switch self {
        case .filled: .textOnAccent
        case .bordered, .plain: .accent
        }
    }

    /// The colour the capsule is filled with, if it is filled.
    public var background: Palette? {
        switch self {
        case .filled: .accent
        case .bordered, .plain: nil
        }
    }

    /// The colour of the capsule's outline, if it has one.
    public var border: Palette? {
        switch self {
        case .bordered: .accent
        case .filled, .plain: nil
        }
    }
}

/// A capsule button with a text title, for the actions of a screen.
///
/// ```swift
/// StyleActionButton(.retry) { viewModel.retry() }
/// StyleActionButton(.reload, variant: .bordered) { viewModel.reload() }
/// StyleActionButton(.browseCountries, fullWidth: true) { coordinator.showCountries() }
/// ```
///
/// The button is as wide as its title needs unless `fullWidth` is set. At the
/// accessibility text sizes it always fills the width, so the title has the
/// room to stay on as few lines as possible; a title that still does not fit
/// wraps.
public struct StyleActionButton: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let title: StyleText
    private let variant: StyleActionButtonVariant
    private let fullWidth: Bool
    private let action: () -> Void

    /// A button whose title is data, shown exactly as given.
    public init(
        _ title: String,
        variant: StyleActionButtonVariant = .filled,
        fullWidth: Bool = false,
        action: @escaping () -> Void
    ) {
        self.init(.verbatim(title), variant: variant, fullWidth: fullWidth, action: action)
    }

    /// A button whose title is an entry of a String Catalog.
    public init(
        _ title: LocalizedStringResource,
        variant: StyleActionButtonVariant = .filled,
        fullWidth: Bool = false,
        action: @escaping () -> Void
    ) {
        self.init(.localized(title), variant: variant, fullWidth: fullWidth, action: action)
    }

    /// A button for the title another component of the package was given.
    init(_ title: StyleText, variant: StyleActionButtonVariant, fullWidth: Bool, action: @escaping () -> Void) {
        self.title = title
        self.variant = variant
        self.fullWidth = fullWidth
        self.action = action
    }

    public var body: some View {
        let shape = CornerRadius.radiusCapsule.shape
        Button(action: action) {
            StyleLabel(title, typography: .bodyEmphasized, color: variant.label)
                .multilineTextAlignment(.center)
                .frame(maxWidth: fillsTheWidth ? .infinity : nil)
                .padding(.horizontal, Spacing.spacing24)
                .padding(.vertical, Spacing.spacing14)
                .background {
                    if let background = variant.background {
                        shape.fill(background.color)
                    }
                }
                .overlay {
                    if let border = variant.border {
                        shape.strokeBorder(border.color)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
    }

    private var fillsTheWidth: Bool {
        fullWidth || dynamicTypeSize.isAccessibilitySize
    }
}

// MARK: - Preview

#if DEBUG
    /// The three variants, and a button that fills the width.
    struct StyleActionButtonPreview: View {
        var body: some View {
            TokenPreviewCard {
                StyleActionButton("Try Again") {}
                StyleActionButton("Reload", variant: .bordered) {}
                StyleActionButton("Cancel", variant: .plain) {}
                StyleActionButton("Browse countries", fullWidth: true) {}
                StyleActionButton("Disabled", fullWidth: true) {}
                    .disabled(true)
            }
        }
    }

    #Preview("StyleActionButton") {
        TokenPreviewPage(title: "StyleActionButton") { StyleActionButtonPreview() }
    }

    #Preview("StyleActionButton — largest text size") {
        TokenPreviewPage(title: "StyleActionButton") { StyleActionButtonPreview() }
            .dynamicTypeSize(.accessibility5)
    }
#endif
