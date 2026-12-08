import CountriesDomain
import CountriesTestSupport
import Testing
@testable import CountriesUI

struct CountryListItemTests {
    @Test func noSectionsAreNoItems() {
        #expect(CountryListItem.items(of: []).isEmpty)
    }

    @Test func aLettersHeadingComesBeforeItsCountries() {
        let items = Self.items(of: [.germany, .albania, .afghanistan])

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
        let items = Self.items(of: [.germany, .canada])

        #expect(items.first { $0.id == "G" } == .header(title: "G"))
    }

    // MARK: - Helpers

    private static func items(of countries: [Country]) -> [CountryListItem] {
        CountryListItem.items(of: CountryListViewState.sections(of: countries, favoriteCodes: []))
    }

    private static func positions(in items: [CountryListItem]) -> [String: [Bool]] {
        var positions: [String: [Bool]] = [:]
        for case let .country(row, isFirst, isLast) in items {
            positions[row.code] = [isFirst, isLast]
        }
        return positions
    }
}
