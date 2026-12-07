import SwiftUI

public extension View {
    /// Puts the view on glass: the surface of a control that floats above
    /// content, such as a round button over a picture or a search field over a
    /// list.
    ///
    /// ```swift
    /// StyleLabel(.searchPlaceholder, typography: .body, color: .textSecondary)
    ///     .padding(Spacing.spacing14)
    ///     .glass(in: .radiusCapsule)
    /// ```
    ///
    /// From iOS 26 the surface is the system's Liquid Glass of the kind given.
    /// Earlier systems do not have it; there the surface is a flat colour — the
    /// glass's tint, or the `card` colour when it has none. Either way it has
    /// the shape of the corner-radius token and the size of the view: the
    /// modifier adds no padding.
    ///
    /// - Parameters:
    ///   - glass: The kind of glass; `regular` unless said otherwise.
    ///   - shape: The corner-radius token whose shape the glass takes.
    func glass(_ glass: StyleGlass = .regular, in shape: CornerRadius) -> some View {
        modifier(GlassModifier(glass: glass, shape: shape))
    }
}

/// Liquid Glass where the system has it, a flat colour where it does not.
struct GlassModifier: ViewModifier {
    let glass: StyleGlass
    let shape: CornerRadius

    /// Whether this system draws Liquid Glass.
    static var usesLiquidGlass: Bool {
        if #available(iOS 26.0, *) { true } else { false }
    }

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(glass.systemGlass, in: shape.shape)
        } else if let standIn = glass.standIn {
            content.background(standIn.color, in: shape.shape)
        } else {
            content
        }
    }
}

// MARK: - Preview

#if DEBUG
    /// Regular glass in every shape and the other kinds of glass, over a wash of
    /// colour that shows through where the system has Liquid Glass.
    struct GlassPreview: View {
        static let kinds: [(name: String, glass: StyleGlass)] = [
            ("clear", .clear),
            ("regular, interactive", .regular.interactive()),
            ("regular, tinted accentSoft", .regular.tint(.accentSoft)),
            ("identity", .identity),
        ]

        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.spacing12) {
                ForEach(CornerRadius.allCases, id: \.self) { shape in
                    StyleLabel(String(describing: shape), typography: .bodyEmphasized)
                        .padding(.horizontal, Spacing.spacing16)
                        .padding(.vertical, Spacing.spacing14)
                        .glass(in: shape)
                }
                ForEach(GlassPreview.kinds, id: \.name) { kind in
                    StyleLabel(kind.name, typography: .bodyEmphasized)
                        .padding(.horizontal, Spacing.spacing16)
                        .padding(.vertical, Spacing.spacing14)
                        .glass(kind.glass, in: .radiusCapsule)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.spacing16)
            .background {
                LinearGradient(
                    colors: [Palette.accent, .accentSoft, .favorite, .warningBackground].map(\.color),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipShape(CornerRadius.radius16.shape)
        }
    }

    #Preview("Glass") {
        TokenPreviewPage(title: "Glass") { GlassPreview() }
    }

    #Preview("Glass — dark, largest text size") {
        TokenPreviewPage(title: "Glass") { GlassPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
