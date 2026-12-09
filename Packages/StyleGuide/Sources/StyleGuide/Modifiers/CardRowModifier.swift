import SwiftUI

/// Where a row stands in the card it shares with other rows. The card's
/// corners belong to its first and its last row.
public enum StyleCardRowPosition: CaseIterable, Hashable, Sendable {
    /// The card's one row: all four corners.
    case only
    /// The top corners.
    case first
    /// No corners.
    case middle
    /// The bottom corners.
    case last

    /// The position of the row at `index` among `count` rows.
    public init(index: Int, count: Int) {
        let isFirst = index == 0
        let isLast = index == count - 1

        switch (isFirst, isLast) {
        case (true, true): self = .only
        case (true, false): self = .first
        case (false, true): self = .last
        case (false, false): self = .middle
        }
    }

    public var isFirst: Bool {
        self == .first || self == .only
    }

    public var isLast: Bool {
        self == .last || self == .only
    }
}

public extension View {
    /// Draws the view as one row of a card: the card colour behind it, the
    /// card's corners where the position has them, and a separator under every
    /// row but the last.
    ///
    /// Rows that follow one another without a gap read as one card, while each
    /// stays a row of its own — in a `List`, for instance:
    ///
    /// ```swift
    /// StyleListRow(title: country.name) { … }
    ///     .cardRow(StyleCardRowPosition(index: index, count: countries.count))
    /// ```
    func cardRow(_ position: StyleCardRowPosition) -> some View {
        overlay(alignment: .bottom) {
            if !position.isLast {
                Divider()
            }
        }
        .background(Palette.card.color, in: position.shape)
    }

    /// Makes a row of a `List` draw itself: no separator, and the screen's
    /// background behind it.
    func plainListRow() -> some View {
        listRowSeparator(.hidden)
            .listRowBackground(Palette.background.color)
    }
}

private extension StyleCardRowPosition {
    /// The row's share of the card's outline, in the radius of a card.
    var shape: UnevenRoundedRectangle {
        let radius = CornerRadius.radius16.points ?? .zero
        let top = isFirst ? radius : .zero
        let bottom = isLast ? radius : .zero

        return UnevenRoundedRectangle(
            topLeadingRadius: top,
            bottomLeadingRadius: bottom,
            bottomTrailingRadius: bottom,
            topTrailingRadius: top,
            style: .continuous
        )
    }
}
