import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Testing
@testable import CountriesUI

/// How the view model maps what it knows into what the list shows.
@MainActor
@Suite(.freshContainer)
struct CountryListViewModelStateTests {
    // MARK: - The fixed parts

    @Test func theScreenHasItsTitleAndItsSearchPrompt() {
        TestDependencies.register()
        let state = CountryListViewModel().state

        #expect(state.screenTitle == "Countries")
        #expect(state.searchPrompt == "Search by country name")
    }

    @Test func theFiltersAreAllCountriesAndFavoritesWithAllSelected() {
        TestDependencies.register()

        #expect(CountryListViewModel().state.filters == [
            CountryListViewState.FilterOption(id: "all", title: "All countries", icon: nil, isSelected: true),
            CountryListViewState.FilterOption(id: "favorites", title: "Favorites", icon: .starFilled, isSelected: false),
        ])
    }

    @Test func aSelectedFilterIsTheOnlyOneMarked() {
        TestDependencies.register()
        let sut = CountryListViewModel()

        sut.trigger(.filterSelected(id: "favorites"))

        #expect(sut.state.filters.map(\.isSelected) == [false, true])
    }

    // MARK: - Sections

    @Test func countriesAreGroupedByFirstLetterInAlphabeticalOrder() async {
        let sut = await loaded([.germany, .canada, .albania, .afghanistan])

        #expect(sut.state.titlesAndNames == [
            "A": ["Afghanistan", "Albania"],
            "C": ["Canada"],
            "G": ["Germany"],
        ])
        #expect(sut.state.sectionTitles == ["A", "C", "G"])
    }

    /// The order of the design: Afghanistan, Åland Islands, Albania.
    @Test func anAccentedNameStandsWhereItsPlainLetterWould() async {
        let sut = await loaded([.albania, .aland, .afghanistan])

        #expect(sut.state.titlesAndNames == ["A": ["Afghanistan", "Åland Islands", "Albania"]])
    }

    @Test func caseDoesNotCountInTheOrder() async {
        let sut = await loaded([.fixture("BBB", name: "bahamas"), .fixture("AAA", name: "Belgium"), .albania])

        #expect(sut.state.titlesAndNames == ["A": ["Albania"], "B": ["bahamas", "Belgium"]])
    }

    @Test func aNameThatDoesNotStartWithALetterGoesToTheLastSection() async {
        let sut = await loaded([.fixture("XXX", name: "24 Islands"), .germany, .albania])

        #expect(sut.state.sectionTitles == ["A", "G", "#"])
    }

    @Test func aRowCarriesWhatTheListShows() async {
        let sut = await loaded([.afghanistan])

        #expect(sut.state.content == .countries([
            CountryListViewState.Section(title: "A", rows: [
                CountryListViewState.Row(code: "AFG", name: "Afghanistan", region: "Asia", flagEmoji: "🇦🇫", isFavorite: false),
            ]),
        ]))
    }

    @Test func aListWithoutCountriesSaysSoAndOffersToReload() async {
        let sut = await loaded([])

        #expect(sut.state.content == .message(.noCountries))
    }

    @Test func aFailureWithoutAListIsExplainedAndOffersToTryAgain() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.failure(.unauthorized))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.content == .message(.failure(.unauthorized)))
        #expect(sut.state.content == .message(CountryListViewState.Message(
            icon: .info,
            title: "Can’t load countries",
            text: "The server didn’t accept the API key. Check the key, then try again.",
            detail: "HTTP 401",
            actionTitle: "Try Again"
        )))
    }

    // MARK: - Favorites

    @Test func favoriteCountriesAreMarked() async {
        let sut = await loaded([.germany, .france, .canada], favoriteCodes: ["FRA"])

        #expect(sut.state.favoriteNames == ["France"])
    }

    @Test func theFavoritesFilterShowsOnlyFavorites() async {
        let sut = await loaded([.germany, .france, .canada], favoriteCodes: ["FRA", "CAN"])

        sut.trigger(.filterSelected(id: "favorites"))

        #expect(sut.state.titlesAndNames == ["C": ["Canada"], "F": ["France"]])
    }

    @Test func theFavoritesFilterWithoutFavoritesSaysSo() async {
        let sut = await loaded([.germany, .france])

        sut.trigger(.filterSelected(id: "favorites"))

        #expect(sut.state.content == .message(.noFavorites))
    }

    /// A favorite that the server no longer lists has no row to show.
    @Test func aFavoriteThatIsNotInTheListIsNotShown() async {
        let sut = await loaded([.germany], favoriteCodes: ["ZZZ"])

        sut.trigger(.filterSelected(id: "favorites"))

        #expect(sut.state.content == .message(.noFavorites))
    }

    @Test func anEmptyServerListStaysEmptyUnderTheFavoritesFilter() async {
        let sut = await loaded([])

        sut.trigger(.filterSelected(id: "favorites"))

        #expect(sut.state.content == .message(.noCountries))
    }

    // MARK: - Banner

    @Test func aListThatWasRefreshedHasNoBanner() async {
        let sut = await loaded([.germany])

        #expect(sut.state.banner == nil)
    }

    @Test func aSavedListThatCouldNotBeRefreshedOfflineSaysSo() async {
        let sut = await savedButNotRefreshed(because: .offline)

        #expect(sut.state.banner == .offline)
        #expect(sut.state.banner == CountryListViewState.Banner(
            icon: .offline,
            title: "You’re offline",
            message: "Showing saved countries. They refresh on their own when you reconnect."
        ))
    }

    @Test(arguments: [CountriesError.unauthorized, .server, CountriesError(reason: .invalidResponse, detail: "broken")])
    func aSavedListThatCouldNotBeRefreshedForAnotherReasonSaysSo(error: CountriesError) async {
        let sut = await savedButNotRefreshed(because: error)

        #expect(sut.state.banner == .refreshFailed)
        #expect(sut.state.banner == CountryListViewState.Banner(
            icon: .info,
            title: "Can’t refresh countries",
            message: "Showing saved countries."
        ))
    }

    @Test func thereIsNoBannerWithoutAList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.failure(.offline))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.banner == nil)
    }

    // MARK: - Search

    @Test(arguments: ["", "   ", "\n"])
    func blankTextIsNotASearch(query: String) async {
        let sut = await loaded([.germany])

        sut.trigger(.searchQueryChanged(query))

        #expect(sut.state.titlesAndNames == ["G": ["Germany"]])
    }

    @Test func aSearchWithoutAnAnswerIsLoading() async {
        let sut = await loaded([.germany])

        sut.trigger(.searchQueryChanged("nig"))

        #expect(sut.state.content == .loading)
    }

    @Test func whatTheServerFoundReplacesTheList() async {
        let sut = await loaded([.germany, .canada], found: [.niger], for: "nig")

        await search(sut, for: "nig")

        #expect(sut.state.titlesAndNames == ["N": ["Niger"]])
    }

    @Test func aSearchThatFoundNothingSaysSo() async {
        let sut = await loaded([.germany], found: [], for: "zzz")

        await search(sut, for: "zzz")

        #expect(sut.state.content == .noSearchResults)
    }

    @Test func theFavoritesFilterAppliesToWhatWasFound() async {
        let sut = await loaded([.germany], favoriteCodes: ["NER"], found: [.germany, .niger], for: "er")
        await search(sut, for: "er")

        sut.trigger(.filterSelected(id: "favorites"))

        #expect(sut.state.titlesAndNames == ["N": ["Niger"]])
        #expect(sut.state.favoriteNames == ["Niger"])
    }

    @Test func foundCountriesThatAreNotFavoritesAreNoMatchesUnderTheFavoritesFilter() async {
        let sut = await loaded([.germany], found: [.germany], for: "ger")
        await search(sut, for: "ger")

        sut.trigger(.filterSelected(id: "favorites"))

        #expect(sut.state.content == .noSearchResults)
    }

    @Test func aSearchCanBeShownBeforeTheListHasLoaded() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.niger]), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await search(sut, for: "nig")

        #expect(sut.state.titlesAndNames == ["N": ["Niger"]])
    }

    @Test func thereIsNoBannerDuringASearch() async {
        let sut = await savedButNotRefreshed(because: .offline)

        sut.trigger(.searchQueryChanged("ger"))

        #expect(sut.state.banner == nil)
    }

    // MARK: - Helpers

    /// A view model that has loaded the countries and the favorites, over a
    /// server that finds the given countries for the given text.
    private func loaded(
        _ countries: [Country],
        favoriteCodes: Set<String> = [],
        found: [Country] = [],
        for query: String? = nil
    ) async -> CountryListViewModel {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success(countries))
        if let query {
            await repository.setSearch(.success(found), for: query)
        }
        TestDependencies.register(repository: repository, favorites: StubFavoritesRepository(codes: favoriteCodes))

        let sut = CountryListViewModel()
        await sut.load()
        await sut.loadFavorites()
        return sut
    }

    /// A view model that shows a saved list which the network could not refresh.
    private func savedButNotRefreshed(because error: CountriesError) async -> CountryListViewModel {
        let repository = StubCountryRepository(
            cached: CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: [.germany])
        )
        await repository.setRefresh(.failure(error))
        TestDependencies.register(repository: repository)

        let sut = CountryListViewModel()
        await sut.load()
        return sut
    }

    /// Types the text and waits for the server's answer.
    private func search(_ sut: CountryListViewModel, for query: String) async {
        sut.trigger(.searchQueryChanged(query))
        await sut.searchTask?.value
    }
}
