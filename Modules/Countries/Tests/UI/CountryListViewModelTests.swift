import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Testing
@testable import CountriesUI

/// What the view model does when the view tells it something: what it asks
/// for, and what the list shows before and after the answer.
@MainActor
@Suite(.freshContainer)
struct CountryListViewModelTests {
    static let saved = CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: [.france])

    // MARK: - Loading

    @Test func startsInTheLoadingState() {
        TestDependencies.register()
        let sut = CountryListViewModel()

        #expect(sut.state.content == .loading)
        #expect(sut.state.banner == nil)
    }

    @Test func showsTheServersList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany, .canada]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.names == ["Canada", "Germany"])
        #expect(sut.state.banner == nil)
    }

    @Test func showsTheSavedListWhileTheServerIsAsked() async {
        let repository = StubCountryRepository(cached: Self.saved)
        let gate = Gate()
        await repository.setRefresh(.success([.germany]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        let loading = Task { await sut.load() }
        let showedTheSavedList = await eventually { sut.state.names == ["France"] }

        #expect(showedTheSavedList)
        #expect(sut.state.banner == nil)

        await gate.open()
        await loading.value

        #expect(sut.state.names == ["Germany"])
    }

    /// A list that is still valid is the answer: the server is not asked.
    @Test func aValidSavedListIsShownWithoutAskingTheServer() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.names == ["France"])
        #expect(sut.state.banner == nil)
        #expect(await repository.refreshCallCount == 0)
    }

    // MARK: - Pages

    @Test func theListGrowsAsThePagesArrive() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setRefreshPages([[.germany], [.france]])
        await repository.holdRefreshPage(at: 1, with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        let load = Task { await sut.load() }
        #expect(await eventually { sut.state.names == ["Germany"] })

        await gate.open()
        await load.value

        #expect(sut.state.names == ["France", "Germany"])
    }

    @Test func aFailureAfterTheFirstPageKeepsTheListAndSaysWhy() async {
        let repository = StubCountryRepository()
        await repository.setRefreshPages([[.germany]], thenFailing: .offline)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.names == ["Germany"])
        #expect(sut.state.banner == .offline)
    }

    // MARK: - Failure

    @Test func aFailureWithNothingSavedIsShownInsteadOfTheList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.failure(.offline))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.content == .message(.failure(.offline)))
        #expect(sut.state.banner == nil)
    }

    @Test func aFailureWithASavedListKeepsTheListAndSaysWhy() async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setRefresh(.failure(.offline))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.names == ["France"])
        #expect(sut.state.banner == .offline)
    }

    @Test func aRefreshThatSucceedsLaterRemovesTheReason() async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setRefresh(.failure(.offline), .success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()
        await sut.load()

        #expect(sut.state.banner == nil)
        #expect(sut.state.names == ["Germany"])
    }

    // MARK: - Retry

    @Test func retryShowsLoadingAndThenTheList() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setRefresh(.failure(.server), .success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        #expect(sut.state.content == .message(.failure(.server)))
        await repository.holdRefresh(with: gate)

        sut.trigger(.retry(searchText: ""))

        #expect(sut.state.content == .loading)
        await gate.open()
        #expect(await eventually { sut.state.names == ["Germany"] })
    }

    // MARK: - Appearing

    @Test func appearingLoadsTheCountriesAndTheFavorites() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany, .france]))
        TestDependencies.register(repository: repository, favorites: StubFavoritesRepository(codes: ["FRA"]))
        let sut = CountryListViewModel()

        sut.trigger(.onAppear)

        #expect(await eventually {
            sut.state.names == ["France", "Germany"] && sut.state.favoriteNames == ["France"]
        })
    }

    @Test func appearingAgainDoesNotAskTheServerAgain() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Germany"] })

        sut.trigger(.onAppear)
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await repository.refreshCallCount == 1)
    }

    @Test func everyAppearanceReadsTheFavoritesAgain() async {
        let repository = StubCountryRepository()
        let favorites = StubFavoritesRepository()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository, favorites: favorites)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Germany"] })
        #expect(sut.state.favoriteNames.isEmpty)

        await favorites.setCodes(["DEU"])
        sut.trigger(.onAppear)

        #expect(await eventually { sut.state.favoriteNames == ["Germany"] })
    }

    // MARK: - Reconnecting

    @Test func theListIsLoadedAgainWhenTheConnectionComesBack() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.failure(.offline), .success([.germany]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.content == .message(.failure(.offline)) })

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { sut.state.names == ["Germany"] })
        #expect(await repository.refreshCallCount == 2)
    }

    /// The attempt made without a connection is given up for the one made with it.
    @Test func aConnectionThatComesBackDuringALoadStartsANewOne() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        let gate = Gate()
        await repository.setRefresh(.success([.france]), .success([.germany]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { await repository.refreshCallCount == 1 })

        connectivity.send(false)
        connectivity.send(true)
        #expect(await eventually { await repository.refreshCallCount == 2 })
        await gate.open()

        #expect(await eventually { sut.state.names == ["Germany"] })
    }

    @Test func aConnectionThatWasThereFromTheStartDoesNotLoadAgain() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Germany"] })

        connectivity.send(true)
        connectivity.finish()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await repository.refreshCallCount == 1)
    }

    /// The list would take the place of what the search found.
    @Test func aConnectionThatComesBackDuringASearchDoesNotLoadTheList() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.germany]))
        await repository.setSearch(.success([.niger]), for: "nig")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Germany"] })
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        connectivity.send(false)
        connectivity.send(true)
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await repository.refreshCallCount == 1)
        #expect(sut.state.names == ["Niger"])
    }

    // MARK: - Filter and navigation

    @Test func selectingAFilterChangesTheFilter() {
        TestDependencies.register()
        let sut = CountryListViewModel()

        sut.trigger(.filterSelected(id: "favorites"))
        #expect(sut.state.selectedFilterID == "favorites")

        sut.trigger(.filterSelected(id: "all"))
        #expect(sut.state.selectedFilterID == "all")
    }

    @Test func aFilterThatDoesNotExistChangesNothing() {
        TestDependencies.register()
        let sut = CountryListViewModel()

        sut.trigger(.filterSelected(id: "nearby"))

        #expect(sut.state.selectedFilterID == "all")
    }

    @Test func selectingACountryAsksToOpenIt() {
        TestDependencies.register()
        let sut = CountryListViewModel()
        var events: [CountryListViewModelEvent] = []
        sut.onEvent = { events.append($0) }

        sut.trigger(.countrySelected(code: "DEU"))

        #expect(events == [.openCountry(code: "DEU")])
    }

    // MARK: - Search

    @Test func typingAsksTheServerAndShowsWhatItFound() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.niger]), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        sut.trigger(.searchQueryChanged("nig"))

        #expect(sut.state.content == .loading)

        await sut.searchTask?.value

        #expect(sut.state.names == ["Niger"])
        #expect(await repository.searchQueries == ["nig"])
    }

    @Test func typingWithinThePauseIsOneSearchForTheLastText() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.germany]), for: "ger")
        TestDependencies.register(
            repository: repository,
            configuration: CountriesConfiguration(isDemoMode: false, searchDebounce: .milliseconds(50))
        )
        let sut = CountryListViewModel()

        sut.trigger(.searchQueryChanged("g"))
        sut.trigger(.searchQueryChanged("ge"))
        sut.trigger(.searchQueryChanged("ger"))
        await sut.searchTask?.value

        #expect(await repository.searchQueries == ["ger"])
        #expect(sut.state.names == ["Germany"])
    }

    /// A search that is still under way when the text changes is given up:
    /// its answer arrives late and is not shown.
    @Test func aSearchThatANewerOneReplacedDoesNotAnswer() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setSearch(.success([.niger, .germany]), for: "ge")
        await repository.holdSearch("ge", with: gate)
        await repository.setSearch(.success([.germany]), for: "ger")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        sut.trigger(.searchQueryChanged("ge"))
        let replaced = sut.searchTask
        let wasAsked = await eventually { await repository.searchQueries == ["ge"] }
        #expect(wasAsked)

        sut.trigger(.searchQueryChanged("ger"))
        await sut.searchTask?.value
        await gate.open()
        await replaced?.value

        #expect(sut.state.names == ["Germany"])
    }

    /// The list's answer arrives after a search has started: it is not shown.
    @Test func aSearchGivesUpALoadOfTheListThatIsUnderWay() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setRefresh(.success([.canada]))
        await repository.holdRefresh(with: gate)
        await repository.setSearch(.success([.niger]), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { await repository.refreshCallCount == 1 })

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value
        await gate.open()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(sut.state.names == ["Niger"])
    }

    /// What the search found is not the list: the list is fetched again.
    @Test func clearingTheTextLoadsTheListAgain() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.canada]))
        await repository.setSearch(.success([.niger]), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        sut.trigger(.searchQueryChanged(""))

        #expect(sut.searchTask == nil)
        #expect(sut.state.content == .loading)
        #expect(await eventually { await repository.refreshCallCount == 2 })
        #expect(await eventually { sut.state.names == ["Canada"] })
        #expect(await repository.searchQueries == ["nig"])
    }

    @Test func blankTextIsNotSentToTheServer() async {
        let repository = StubCountryRepository()
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        sut.trigger(.searchQueryChanged("   "))

        #expect(sut.searchTask == nil)
        #expect(await repository.searchQueries.isEmpty)
    }

    @Test func aFailedSearchIsShownInsteadOfTheList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.canada]))
        await repository.setSearch(.failure(.offline), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        #expect(sut.state.content == .message(.failure(.offline)))
        #expect(sut.state.banner == nil)
    }

    @Test func retryDuringASearchRepeatsTheSearch() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.canada]))
        await repository.setSearch(.failure(.offline), .success([.niger]), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        sut.trigger(.retry(searchText: "nig"))

        #expect(sut.state.content == .loading)

        await sut.searchTask?.value

        #expect(sut.state.names == ["Niger"])
        #expect(await repository.searchQueries == ["nig", "nig"])
        #expect(await repository.refreshCallCount == 1)
    }
}
