import SwiftUI

/// Lays its views out side by side, and starts a new line when the next one
/// would not fit: the arrangement for a set of tags or chips.
///
/// ```swift
/// StyleFlowLayout {
///     ForEach(country.languages, id: \.self) { StyleTag($0) }
/// }
/// ```
///
/// The views keep their own width; one that is wider than a whole line is
/// offered the line's width, so its text wraps instead of being cut off. The
/// gap between two views and between two lines is the design's
/// `Spacing.spacing8`. Lines start at the leading edge, and the layout follows
/// the reading direction, so a right-to-left language starts them on the
/// right.
public struct StyleFlowLayout: Layout {
    /// The gap between two views of a line, and between two lines.
    public static let gap: CGFloat = Spacing.spacing8

    public init() {}

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let lines = Self.lines(of: subviews, width: proposal.width ?? .infinity)
        var width: CGFloat = .zero
        var height: CGFloat = .zero
        for (index, line) in lines.enumerated() {
            width = max(width, line.width)
            height += index == .zero ? line.height : Self.gap + line.height
        }
        return CGSize(width: width, height: height)
    }

    public func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var y = bounds.minY
        for line in Self.lines(of: subviews, width: bounds.width) {
            var x = bounds.minX
            for item in line.items {
                subviews[item.index].place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(item.size)
                )
                x += item.size.width + Self.gap
            }
            y += line.height + Self.gap
        }
    }

    // MARK: - Lines

    /// One view, and the size it takes on its line.
    private struct Item {
        let index: Int
        let size: CGSize
    }

    /// The views of one line, in order.
    private struct Line {
        var items: [Item] = []
        var width: CGFloat = .zero
        var height: CGFloat = .zero
    }

    /// The views, broken into lines no wider than `width`.
    private static func lines(of subviews: Subviews, width: CGFloat) -> [Line] {
        var lines: [Line] = []
        var line = Line()

        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
            let widthWithItem: CGFloat = line.items.isEmpty ? size.width : line.width + gap + size.width

            if !line.items.isEmpty, widthWithItem > width {
                lines.append(line)
                line = Line()
            }

            line.width = line.items.isEmpty ? size.width : line.width + gap + size.width
            line.height = max(line.height, size.height)
            line.items.append(Item(index: index, size: size))
        }
        if !line.items.isEmpty {
            lines.append(line)
        }
        return lines
    }
}

// MARK: - Preview

#if DEBUG
    /// Tags of several lengths on a card, wrapping onto new lines.
    struct StyleFlowLayoutPreview: View {
        var body: some View {
            TokenPreviewCard {
                StyleFlowLayout {
                    StyleTag("French")
                    StyleTag("Swiss German")
                    StyleTag("Italian")
                    StyleTag("Romansh")
                    StyleTag("Standard Moroccan Tamazight")
                    StyleTag("English")
                }
            }
        }
    }

    #Preview("StyleFlowLayout") {
        TokenPreviewPage(title: "StyleFlowLayout") { StyleFlowLayoutPreview() }
    }

    #Preview("StyleFlowLayout — dark, largest text size") {
        TokenPreviewPage(title: "StyleFlowLayout") { StyleFlowLayoutPreview() }
            .preferredColorScheme(.dark)
            .dynamicTypeSize(.accessibility5)
    }
#endif
