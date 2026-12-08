import CountriesDomain
import CountriesTestSupport
import Testing
@testable import CountriesUI

struct CountryListItemTests {
    @Test func noSectionsAreNoItems() {
        #expect(CountryListItem.items(of: []).isEmpty)
    }

    @Test func aLettersHeadingComesBeforeItsCountries() {
        let items = Self.items(of: [.afghanistan, .albania, .germany])

        #expect(items.map(\.id) == ["A", "AFG", "ALB", "G", "DEU"])
    }

    @Test func theFirstAndTheLastCountryOfALetterAreMarked() {
        let items = Self.items(of: [.afghanistan, .aland, .albania])

        #expect(Self.positions(in: items) == [
            "AFG": [true, false],
            "ALA": [false, false],
            "ALB": [false, true],
        ])
    }

    @Test func aLettersOnlyCountryIsBothFirstAndLast() {
        let items = Self.items(of: [.germany])

        #expect(Self.positions(in: items) == ["DEU": [true, true]])
    }

    /// The index at the edge of the list asks for a heading by its letter.
    @Test func aHeadingIsFoundByItsLetter() {
        let items = Self.items(of: [.canada, .germany])

        #expect(items.first { $0.id == "G" } == .header(title: "G"))
    }

    // MARK: - Helpers

    /// The items of the countries as the list would show them: in the order
    /// given, under the first letter of their names.
    private static func items(of countries: [Country]) -> [CountryListItem] {
        var sections: [CountryListViewState.Section] = []
        for country in countries {
            let title = String(country.commonName.prefix(1))
            let row = CountryListViewState.Row(
                code: country.code,
                name: country.commonName,
                region: country.region,
                flagEmoji: country.flagEmoji,
                isFavorite: false
            )

            if let last = sections.last, last.title == title {
                sections[sections.count - 1] = CountryListViewState.Section(title: title, rows: last.rows + [row])
            } else {
                sections.append(CountryListViewState.Section(title: title, rows: [row]))
            }
        }
        return CountryListItem.items(of: sections)
    }

    private static func positions(in items: [CountryListItem]) -> [String: [Bool]] {
        var positions: [String: [Bool]] = [:]
        for case let .country(row, isFirst, isLast) in items {
            positions[row.code] = [isFirst, isLast]
        }
        return positions
    }
}
