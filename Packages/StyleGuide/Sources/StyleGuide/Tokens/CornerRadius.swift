import SwiftUI

/// The corner-radius scale.
///
/// Each token is named after its value. `radiusCapsule` has no fixed value:
/// it rounds the shorter side completely, whatever the size of the view.
/// Use a token through its ``shape``:
///
/// ```swift
/// content.clipShape(CornerRadius.radius14.shape)
/// label.background(Palette.accent.color, in: CornerRadius.radiusCapsule.shape)
/// ```
public enum CornerRadius: CaseIterable, Hashable, Sendable {
    case radius4
    case radius6
    case radius14
    case radius16
    case radiusCapsule

    /// The radius in points, or `nil` for ``radiusCapsule``.
    public var points: CGFloat? {
        switch self {
        case .radius4: 4
        case .radius6: 6
        case .radius14: 14
        case .radius16: 16
        case .radiusCapsule: nil
        }
    }

    /// The shape to clip, fill or outline with. Corners are continuous
    /// (the system's smooth curve), not circular arcs.
    public var shape: CornerRadiusShape {
        CornerRadiusShape(radius: self)
    }
}

/// The shape drawn by a ``CornerRadius`` token.
public struct CornerRadiusShape: InsettableShape {
    let radius: CornerRadius
    var inset: CGFloat = 0

    public func path(in rect: CGRect) -> Path {
        if let points = radius.points {
            RoundedRectangle(cornerRadius: points, style: .continuous).inset(by: inset).path(in: rect)
        } else {
            Capsule(style: .continuous).inset(by: inset).path(in: rect)
        }
    }

    public func inset(by amount: CGFloat) -> CornerRadiusShape {
        CornerRadiusShape(radius: radius, inset: inset + amount)
    }
}

// MARK: - Preview

#if DEBUG
    /// Every corner-radius token, drawn as a filled and outlined shape.
    struct CornerRadiusPreview: View {
        var body: some View {
            TokenPreviewCard {
                ForEach(CornerRadius.allCases, id: \.self) { radius in
                    HStack(spacing: Spacing.spacing12) {
                        TokenPreviewCaption(
                            name: String(describing: radius),
                            detail: radius.points.map { "\(Int($0)) pt" } ?? "half the shorter side"
                        )
                        Spacer(minLength: Spacing.spacing8)
                        radius.shape
                            .fill(Palette.accentSoft.color)
                            .overlay {
                                radius.shape.strokeBorder(Palette.accent.color, lineWidth: TokenPreviewMetrics.outline)
                            }
                            .frame(width: TokenPreviewMetrics.sample.width, height: TokenPreviewMetrics.sample.height)
                    }
                }
            }
        }
    }

    #Preview("Corner radius") {
        TokenPreviewPage(title: "Corner radius") { CornerRadiusPreview() }
    }
#endif
