import CountriesDomain
import CountriesTestSupport
import Foundation
import Testing
@testable import CountriesUI

struct CountryListViewStateTests {
    static let savedAt = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Content

    @Test func aNewListIsLoading() {
        #expect(CountryListViewState().content == .loading)
    }

    @Test func aFailureWithoutAListIsShownAsTheFailure() {
        let state = CountryListViewState(phase: .failed(.offline))
        #expect(state.content == .failed(.offline))
    }

    @Test func aLoadedListWithoutCountriesIsEmpty() {
        let state = CountryListViewState(phase: .loaded)
        #expect(state.content == .empty(.noCountries))
    }

    @Test func countriesAreGroupedByFirstLetterInAlphabeticalOrder() {
        let state = Self.loaded([.germany, .canada, .albania, .afghanistan])

        #expect(Self.titlesAndNames(of: state) == [
            "A": ["Afghanistan", "Albania"],
            "C": ["Canada"],
            "G": ["Germany"],
        ])
        #expect(state.content.sectionTitles == ["A", "C", "G"])
    }

    /// The order of the design: Afghanistan, Åland Islands, Albania.
    @Test func anAccentedNameStandsWhereItsPlainLetterWould() {
        let state = Self.loaded([.albania, .aland, .afghanistan])

        #expect(Self.titlesAndNames(of: state) == ["A": ["Afghanistan", "Åland Islands", "Albania"]])
    }

    @Test func caseDoesNotCountInTheOrder() {
        let state = Self.loaded([.fixture("BBB", name: "bahamas"), .fixture("AAA", name: "Belgium"), .albania])

        #expect(Self.titlesAndNames(of: state) == ["A": ["Albania"], "B": ["bahamas", "Belgium"]])
    }

    @Test func aNameThatDoesNotStartWithALetterGoesToTheLastSection() {
        let state = Self.loaded([.fixture("XXX", name: "24 Islands"), .germany, .albania])

        #expect(state.content.sectionTitles == ["A", "G", CountryListViewState.otherSectionTitle])
    }

    @Test func aRowCarriesWhatTheListShows() {
        let state = Self.loaded([.afghanistan], favoriteCodes: [])

        #expect(state.content == .countries([
            CountryListViewState.Section(title: "A", rows: [
                CountryListViewState.Row(code: "AFG", name: "Afghanistan", region: "Asia", flagEmoji: "🇦🇫", isFavorite: false),
            ]),
        ]))
    }

    // MARK: - Favorites

    @Test func favoriteCountriesAreMarked() {
        let state = Self.loaded([.germany, .france, .canada], favoriteCodes: ["FRA"])

        #expect(Self.favoriteNames(of: state) == ["France"])
    }

    @Test func theFavoritesFilterShowsOnlyFavorites() {
        var state = Self.loaded([.germany, .france, .canada], favoriteCodes: ["FRA", "CAN"])
        state.filter = .favorites

        #expect(Self.titlesAndNames(of: state) == ["C": ["Canada"], "F": ["France"]])
    }

    @Test func theFavoritesFilterWithoutFavoritesIsEmpty() {
        var state = Self.loaded([.germany, .france])
        state.filter = .favorites

        #expect(state.content == .empty(.noFavorites))
    }

    /// A favorite that the server no longer lists has no row to show.
    @Test func aFavoriteThatIsNotInTheListIsNotShown() {
        var state = Self.loaded([.germany], favoriteCodes: ["ZZZ"])
        state.filter = .favorites

        #expect(state.content == .empty(.noFavorites))
    }

    @Test func anEmptyServerListStaysEmptyUnderTheFavoritesFilter() {
        var state = CountryListViewState(phase: .loaded)
        state.filter = .favorites

        #expect(state.content == .empty(.noCountries))
    }

    // MARK: - Banner

    @Test func aListThatWasRefreshedHasNoBanner() {
        #expect(Self.loaded([.germany]).banner == nil)
    }

    @Test func aSavedListThatCouldNotBeRefreshedOfflineSaysSo() {
        var state = Self.loaded([.germany])
        state.refreshFailure = .offline

        #expect(state.banner == .offline(savedAt: Self.savedAt))
    }

    @Test(arguments: [CountriesError.unauthorized, .server, CountriesError(reason: .invalidResponse, detail: "broken")])
    func aSavedListThatCouldNotBeRefreshedForAnotherReasonSaysSo(error: CountriesError) {
        var state = Self.loaded([.germany])
        state.refreshFailure = error

        #expect(state.banner == .refreshFailed(savedAt: Self.savedAt))
    }

    @Test func thereIsNoBannerWithoutAList() {
        var state = CountryListViewState(phase: .failed(.offline))
        state.refreshFailure = .offline
        state.savedAt = Self.savedAt

        #expect(state.banner == nil)
    }

    // MARK: - Search

    @Test(arguments: ["", "   ", "\n"])
    func blankTextIsNotASearch(query: String) {
        var state = Self.loaded([.germany])
        state.query = query

        #expect(!state.isSearching)
        #expect(Self.titlesAndNames(of: state) == ["G": ["Germany"]])
    }

    @Test func aSearchWithoutAnAnswerIsLoading() {
        var state = Self.loaded([.germany])
        state.query = "nig"

        #expect(state.isSearching)
        #expect(state.content == .loading)
    }

    @Test func whatTheServerFoundReplacesTheList() {
        var state = Self.loaded([.germany, .canada])
        state.query = "nig"
        state.searchResults = [.niger]

        #expect(Self.titlesAndNames(of: state) == ["N": ["Niger"]])
    }

    @Test func aSearchThatFoundNothingSaysSoWithTheTextThatWasSearched() {
        var state = Self.loaded([.germany])
        state.query = " zzz "
        state.searchResults = []

        #expect(state.content == .empty(.noMatches(query: "zzz")))
    }

    @Test func aFailedSearchIsShownAsTheFailure() {
        var state = Self.loaded([.germany])
        state.query = "nig"
        state.searchFailure = .offline

        #expect(state.content == .failed(.offline))
    }

    @Test func theFavoritesFilterAppliesToWhatWasFound() {
        var state = Self.loaded([.germany], favoriteCodes: ["NER"])
        state.query = "er"
        state.searchResults = [.germany, .niger]
        state.filter = .favorites

        #expect(Self.titlesAndNames(of: state) == ["N": ["Niger"]])
        #expect(Self.favoriteNames(of: state) == ["Niger"])
    }

    @Test func foundCountriesThatAreNotFavoritesAreNoMatchesUnderTheFavoritesFilter() {
        var state = Self.loaded([.germany])
        state.query = "ger"
        state.searchResults = [.germany]
        state.filter = .favorites

        #expect(state.content == .empty(.noMatches(query: "ger")))
    }

    @Test func aSearchCanBeShownBeforeTheListHasLoaded() {
        var state = CountryListViewState()
        state.query = "nig"
        state.searchResults = [.niger]

        #expect(Self.titlesAndNames(of: state) == ["N": ["Niger"]])
    }

    @Test func thereIsNoBannerDuringASearch() {
        var state = Self.loaded([.germany])
        state.refreshFailure = .offline
        state.query = "ger"

        #expect(state.banner == nil)
    }

    // MARK: - Helpers

    static func loaded(_ countries: [Country], favoriteCodes: Set<String> = []) -> CountryListViewState {
        CountryListViewState(phase: .loaded, countries: countries, savedAt: savedAt, favoriteCodes: favoriteCodes)
    }

    static func sections(of state: CountryListViewState) -> [CountryListViewState.Section] {
        guard case let .countries(sections) = state.content else { return [] }
        return sections
    }

    static func titlesAndNames(of state: CountryListViewState) -> [String: [String]] {
        Dictionary(uniqueKeysWithValues: sections(of: state).map { ($0.title, $0.rows.map(\.name)) })
    }

    static func favoriteNames(of state: CountryListViewState) -> [String] {
        sections(of: state).flatMap(\.rows).filter(\.isFavorite).map(\.name)
    }
}
