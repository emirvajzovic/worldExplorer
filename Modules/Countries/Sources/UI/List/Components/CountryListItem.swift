/// One line of the list: the heading of a letter, or a country under it.
///
/// The list is flat — headings and countries are rows of one sequence — so a
/// heading scrolls away with its countries, and the index at the edge can ask
/// for a heading by its letter.
enum CountryListItem: Equatable, Identifiable {
    case header(title: String)
    /// A country, and where it stands in the card of its letter: the first
    /// row has the card's top corners, the last one its bottom corners.
    case country(CountryListViewState.Row, isFirst: Bool, isLast: Bool)

    /// The letter of a heading, the code of a country.
    var id: String {
        switch self {
        case let .header(title):
            title
        case let .country(row, _, _):
            row.id
        }
    }

    static func items(of sections: [CountryListViewState.Section]) -> [CountryListItem] {
        sections.flatMap { section in
            [.header(title: section.title)] + section.rows.map { row in
                .country(
                    row,
                    isFirst: row.id == section.rows.first?.id,
                    isLast: row.id == section.rows.last?.id
                )
            }
        }
    }
}
