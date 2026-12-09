import Combine
import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Logger
import Testing
@testable import CountriesUI

/// What the view model does when the view tells it something: what it asks
/// for, and what the list shows before and after the answer.
@MainActor
@Suite(.freshContainer)
struct CountryListViewModelTests {
    static let saved = CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: [.france])
    static let nigeria = Country.fixture("NGA", name: "Nigeria", region: "Africa")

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

    @Test func aFailureAfterTheFirstPageThatIsNotAboutTheConnectionSaysThatCountriesAreMissing() async {
        let repository = StubCountryRepository()
        await repository.setRefreshPages([[.germany]], thenFailing: .server)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.names == ["Germany"])
        #expect(sut.state.banner == .incompleteList)
    }

    @Test func aLaterLoadThatReachesTheLastPageRemovesTheBanner() async {
        let repository = StubCountryRepository()
        await repository.setRefreshPages([[.germany]], thenFailing: .server)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        #expect(sut.state.banner == .incompleteList)

        await repository.setRefresh(.success([.germany, .france]))
        await sut.load()

        #expect(sut.state.names == ["France", "Germany"])
        #expect(sut.state.banner == nil)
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

        sut.trigger(.retry)

        #expect(sut.state.content == .loading)
        await gate.open()
        #expect(await eventually { sut.state.names == ["Germany"] })
    }

    /// Reload stands under an empty list, and an empty list can still be
    /// valid: the server is asked all the same.
    @Test func reloadAsksTheServerEvenWhenTheEmptyListIsValid() async {
        let empty = CountrySnapshot(fetchedAt: Self.saved.fetchedAt, countries: [])
        let repository = StubCountryRepository(cached: empty, isValid: true)
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        #expect(sut.state.content == .message(.noCountries))
        #expect(await repository.refreshCallCount == 0)

        sut.trigger(.retry)

        #expect(await eventually { sut.state.names == ["Germany"] })
        #expect(await repository.refreshCallCount == 1)
    }

    // MARK: - Refresh

    /// Pulling the list down asks the server even when the list is still valid.
    @Test func refreshAsksTheServerEvenWhenTheListIsValid() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        #expect(await repository.refreshCallCount == 0)

        sut.trigger(.refresh)

        #expect(await eventually { sut.state.names == ["Germany"] })
        #expect(await repository.refreshCallCount == 1)
    }

    @Test func refreshKeepsTheListOnScreenUntilTheServerAnswers() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        let gate = Gate()
        await repository.setRefresh(.success([.germany]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()

        sut.trigger(.refresh)
        #expect(await eventually { await repository.refreshCallCount == 1 })

        #expect(sut.state.names == ["France"])

        await gate.open()
        #expect(await eventually { sut.state.names == ["Germany"] })
    }

    @Test func aRefreshThatFailsKeepsTheListAndSaysWhy() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        await repository.setRefresh(.failure(.offline))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        #expect(sut.state.banner == nil)

        sut.trigger(.refresh)

        #expect(await eventually { sut.state.banner == .offline })
        #expect(sut.state.names == ["France"])
    }

    /// A search is a filter on the list: it is the list that is refreshed,
    /// and the server is not asked for the text again.
    @Test func refreshDuringASearchRefreshesTheList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.canada, .niger]), .success([.niger, Self.nigeria]))
        await repository.setSearch(.success([.niger]), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value
        #expect(sut.state.names == ["Niger"])

        sut.trigger(.refresh)

        #expect(await eventually { sut.state.names == ["Niger", "Nigeria"] })
        #expect(await repository.searchQueries == ["nig"])
        #expect(await repository.refreshCallCount == 2)
    }

    /// A search the server could not be asked for is asked again with the list.
    @Test func refreshAsksAgainForASearchThatFailed() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.canada, .germany]))
        await repository.setSearch(.failure(.server), .success([.germany]), for: "deutsch")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        sut.trigger(.searchQueryChanged("deutsch"))
        await sut.searchTask?.value
        #expect(sut.state.content == .message(.noSearchResults))
        #expect(sut.state.banner == .refreshFailed)

        sut.trigger(.refresh)

        #expect(await eventually { sut.state.names == ["Germany"] })
        #expect(sut.state.banner == nil)
        #expect(await repository.searchQueries == ["deutsch", "deutsch"])
    }

    // MARK: - Refresh spinner

    @Test func aLoadThatWasNotPulledForIsNotARefresh() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        #expect(!sut.state.isRefreshing)

        await sut.load()

        #expect(!sut.state.isRefreshing)
    }

    /// The list keeps its spinner for as long as the server takes.
    @Test func theListIsRefreshingUntilTheServerAnswers() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        let gate = Gate()
        await repository.setRefresh(.success([.germany]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()

        sut.trigger(.refresh)

        #expect(sut.state.isRefreshing)
        #expect(await eventually { await repository.refreshCallCount == 1 })
        #expect(sut.state.isRefreshing)

        await gate.open()
        #expect(await eventually { !sut.state.isRefreshing })
        #expect(sut.state.names == ["Germany"])
    }

    @Test func aRefreshThatFailsIsOverToo() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        await repository.setRefresh(.failure(.server))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()

        sut.trigger(.refresh)

        #expect(sut.state.isRefreshing)
        #expect(await eventually { !sut.state.isRefreshing })
        #expect(sut.state.banner == .refreshFailed)
    }

    @Test func aRefreshDuringASearchIsOverWhenTheListAnswers() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        let gate = Gate()
        await repository.setRefresh(.success([.france, .germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        sut.trigger(.searchQueryChanged("an"))
        await sut.searchTask?.value
        await repository.holdRefresh(with: gate)

        sut.trigger(.refresh)

        #expect(sut.state.isRefreshing)
        #expect(await eventually { await repository.refreshCallCount == 1 })
        #expect(sut.state.isRefreshing)

        await gate.open()
        #expect(await eventually { !sut.state.isRefreshing })
        #expect(sut.state.names == ["France", "Germany"])
    }

    /// A search is a filter on the list: a refresh of the list goes on under it.
    @Test func aSearchLeavesARefreshUnderWay() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        let gate = Gate()
        await repository.setRefresh(.success([.france, .germany]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        sut.trigger(.refresh)
        #expect(await eventually { await repository.refreshCallCount == 1 })

        sut.trigger(.searchQueryChanged("an"))
        await sut.searchTask?.value

        #expect(sut.state.isRefreshing)
        #expect(sut.state.names == ["France"])

        await gate.open()
        #expect(await eventually { !sut.state.isRefreshing })
        #expect(sut.state.names == ["France", "Germany"])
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

    /// Pull to refresh always asks the server. The load that a returning
    /// connection starts in its place asks too, although the list is valid.
    @Test func aConnectionThatComesBackDuringARefreshStillAsksTheServer() async {
        let repository = StubCountryRepository(cached: Self.saved, isValid: true)
        let connectivity = StubConnectivityMonitor()
        let gate = Gate()
        await repository.setRefresh(.success([.germany]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["France"] })
        connectivity.send(false)
        #expect(await eventually { sut.state.banner == .offline })
        sut.trigger(.refresh)
        #expect(await eventually { await repository.refreshCallCount == 1 })

        connectivity.send(true)

        #expect(await eventually { await repository.refreshCallCount == 2 })
        await gate.open()
        #expect(await eventually { sut.state.names == ["Germany"] && !sut.state.isRefreshing })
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

    /// A search is a filter on the list: the list is loaded again all the same.
    @Test func aConnectionThatComesBackDuringASearchLoadsTheListToo() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.germany, .niger]), .success([.germany, .niger, Self.nigeria]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Germany", "Niger"] })
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { sut.state.names == ["Niger", "Nigeria"] })
        #expect(await repository.refreshCallCount == 2)
        #expect(await repository.searchQueries == ["nig"])
    }

    /// A search the server could not be asked for is asked again with the list.
    @Test func aSearchThatFailedIsAskedAgainWhenTheConnectionComesBack() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.canada, .germany]))
        await repository.setSearch(.failure(.offline), .success([.germany]), for: "deutsch")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Canada", "Germany"] })
        connectivity.send(false)
        #expect(await eventually { sut.state.banner == .offline })
        sut.trigger(.searchQueryChanged("deutsch"))
        await sut.searchTask?.value
        #expect(sut.state.content == .message(.noSearchResults))

        connectivity.send(true)

        #expect(await eventually { sut.state.names == ["Germany"] })
        #expect(sut.state.banner == nil)
        #expect(await repository.searchQueries == ["deutsch", "deutsch"])
    }

    // MARK: - Offline banner

    @Test func losingTheConnectionShowsTheBannerOverTheList() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Germany"] })

        connectivity.send(true)
        connectivity.send(false)

        #expect(await eventually { sut.state.banner == .offline })
        #expect(sut.state.names == ["Germany"])
    }

    @Test func theBannerIsShownWithAFailureToo() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.failure(.offline))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)

        connectivity.send(false)

        #expect(await eventually { sut.state.banner == .offline })
        #expect(await eventually { sut.state.content == .message(.failure(.offline)) })
    }

    /// Offline comes first, also over a list that countries are missing from.
    @Test func theBannerSaysOfflineOverAListThatIsNotComplete() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefreshPages([[.germany]], thenFailing: .server)
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.banner == .incompleteList })

        connectivity.send(false)

        #expect(await eventually { sut.state.banner == .offline })
        #expect(sut.state.names == ["Germany"])
    }

    @Test func theBannerStaysDuringASearch() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.canada, .niger]))
        await repository.setSearch(.failure(.offline), for: "nig")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.names == ["Canada", "Niger"] })
        connectivity.send(false)
        #expect(await eventually { sut.state.banner == .offline })

        sut.trigger(.searchQueryChanged("nig"))

        #expect(sut.state.names == ["Niger"])
        #expect(sut.state.banner == .offline)

        await sut.searchTask?.value

        #expect(sut.state.names == ["Niger"])
        #expect(sut.state.banner == .offline)
    }

    @Test func theBannerGoesWhenTheConnectionComesBack() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        connectivity.send(false)
        #expect(await eventually { sut.state.banner == .offline })

        connectivity.send(true)

        #expect(await eventually { sut.state.banner == nil })
        #expect(await eventually { await repository.refreshCallCount == 2 })
    }

    /// A refresh that failed for want of a connection is no longer the news
    /// once the connection is back, even before the server has answered.
    @Test func theBannerOfAnOfflineRefreshGoesAsSoonAsTheConnectionComesBack() async {
        let repository = StubCountryRepository(cached: Self.saved)
        let connectivity = StubConnectivityMonitor()
        let gate = Gate()
        await repository.setRefresh(.failure(.offline), .success([.germany]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.banner == .offline })
        await repository.holdRefresh(with: gate)

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { await repository.refreshCallCount == 2 })
        #expect(sut.state.banner == nil)
        #expect(sut.state.names == ["France"])

        await gate.open()
        #expect(await eventually { sut.state.names == ["Germany"] })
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
        var cancellables: Set<AnyCancellable> = []
        sut.eventPublisher
            .sink { events.append($0) }
            .store(in: &cancellables)

        sut.trigger(.countrySelected(code: "DEU"))

        #expect(events == [.openCountry(code: "DEU")])
    }

    // MARK: - Logging

    /// An event is logged by its name. What it carries is left out, so that
    /// what a person typed is never written to the log.
    @Test func logsAnEventByItsNameWithoutWhatItCarries() {
        let log = InMemoryLogProvider()
        TestDependencies.register()
        TestDependencies.registerLogger(providers: [log])
        let sut = CountryListViewModel()

        sut.trigger(.filterSelected(id: "favorites"))

        let entries = log.entries
        #expect(entries.count == 1)
        #expect(entries.first?.level == .debug)
        #expect(entries.first?.text.hasSuffix("Triggered filterSelected") == true)
    }

    // MARK: - Search

    /// The list is filtered by the text before the server has answered.
    @Test func typingFiltersTheListAtOnce() async {
        let sut = await loaded([.canada, .germany, .niger])

        sut.trigger(.searchQueryChanged("ger"))

        #expect(sut.state.names == ["Germany", "Niger"])
    }

    @Test func typingAsksTheServerForTheText() async {
        let repository = StubCountryRepository()
        let sut = await loaded([.canada, .niger], repository: repository)

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        #expect(await repository.searchQueries == ["nig"])
        #expect(sut.searchTask == nil)
        #expect(sut.state.names == ["Niger"])
    }

    /// The server also knows names that the list does not hold.
    @Test func whatTheServerFoundIsShownWithWhatTheListMatched() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.germany]), for: "nig")
        let sut = await loaded([.canada, .germany, .niger], repository: repository)

        sut.trigger(.searchQueryChanged("nig"))
        #expect(sut.state.names == ["Niger"])

        await sut.searchTask?.value
        #expect(sut.state.names == ["Germany", "Niger"])
    }

    /// The list on hand may be missing countries. One the server found is
    /// shown although the list does not hold it, in its place by name.
    @Test func aCountryTheServerFoundIsShownEvenWhenTheListDoesNotHoldIt() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.germany, .niger]), for: "ger")
        let sut = await loaded([.canada, .niger], repository: repository)

        sut.trigger(.searchQueryChanged("ger"))
        #expect(sut.state.names == ["Niger"])

        await sut.searchTask?.value
        #expect(sut.state.names == ["Germany", "Niger"])
    }

    @Test func aCountryOnlyTheServerHoldsTakesThePlaceOfTheLoadingIndicator() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.germany]), for: "ger")
        let sut = await loaded([.canada], repository: repository)

        sut.trigger(.searchQueryChanged("ger"))
        #expect(sut.state.content == .loading)

        await sut.searchTask?.value
        #expect(sut.state.names == ["Germany"])
    }

    /// The pages of the server's answer may repeat a country: it is one row.
    @Test func aCountryTheServerFoundTwiceIsShownOnce() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.germany, .germany]), for: "ger")
        let sut = await loaded([.canada], repository: repository)

        sut.trigger(.searchQueryChanged("ger"))
        await sut.searchTask?.value

        #expect(sut.state.names == ["Germany"])
    }

    @Test func theFavoritesFilterAppliesToWhatOnlyTheServerHolds() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.canada]))
        await repository.setSearch(.success([.germany, .niger]), for: "ger")
        TestDependencies.register(repository: repository, favorites: StubFavoritesRepository(codes: ["DEU"]))
        let sut = CountryListViewModel()
        await sut.load()
        await sut.loadFavorites()
        sut.trigger(.filterSelected(id: "favorites"))

        sut.trigger(.searchQueryChanged("ger"))
        await sut.searchTask?.value

        #expect(sut.state.names == ["Germany"])
        #expect(sut.state.favoriteNames == ["Germany"])
    }

    @Test func clearingTheTextTakesAwayWhatOnlyTheServerHeld() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.germany]), for: "ger")
        let sut = await loaded([.canada, .niger], repository: repository)
        sut.trigger(.searchQueryChanged("ger"))
        await sut.searchTask?.value
        #expect(sut.state.names == ["Germany", "Niger"])

        sut.trigger(.searchQueryChanged(""))

        #expect(sut.state.names == ["Canada", "Niger"])
    }

    /// No name in the list has the text in it: the server may still find one.
    @Test func aTextTheListDoesNotMatchIsLoadingUntilTheServerAnswers() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.germany]), for: "deutsch")
        let sut = await loaded([.canada, .germany], repository: repository)

        sut.trigger(.searchQueryChanged("deutsch"))
        #expect(sut.state.content == .loading)

        await sut.searchTask?.value
        #expect(sut.state.names == ["Germany"])
    }

    @Test func typingWithinThePauseIsOneSearchForTheLastText() async {
        let repository = StubCountryRepository()
        let sut = await loaded(
            [.canada, .germany],
            repository: repository,
            configuration: CountriesConfiguration(isDemoMode: false, searchDebounce: .milliseconds(50))
        )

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
        await repository.setSearch(.success([.canada]), for: "ge")
        await repository.holdSearch("ge", with: gate)
        let sut = await loaded([.canada, .germany, .niger], repository: repository)

        sut.trigger(.searchQueryChanged("ge"))
        let replaced = sut.searchTask
        let wasAsked = await eventually { await repository.searchQueries == ["ge"] }
        #expect(wasAsked)

        sut.trigger(.searchQueryChanged("ger"))
        await sut.searchTask?.value
        await gate.open()
        await replaced?.value

        #expect(sut.state.names == ["Germany", "Niger"])
        #expect(!sut.state.showsSearchIndicator)
    }

    /// What the server found belonged to the text that was searched for.
    @Test func aNewTextForgetsWhatTheServerFoundForTheEarlierOne() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.canada]), for: "nig")
        let sut = await loaded([.canada, .germany, .niger], repository: repository)
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value
        #expect(sut.state.names == ["Canada", "Niger"])

        sut.trigger(.searchQueryChanged("nige"))

        #expect(sut.state.names == ["Niger"])
    }

    /// A search is a filter on the list: a load of the list goes on under it.
    @Test func aSearchLeavesALoadOfTheListUnderWay() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setRefresh(.success([.canada, .niger]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { await repository.refreshCallCount == 1 })

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value
        #expect(sut.state.content == .loading)

        await gate.open()

        #expect(await eventually { sut.state.names == ["Niger"] })
        #expect(await repository.refreshCallCount == 1)
    }

    /// The list never left: it is shown again without being asked for.
    @Test func clearingTheTextShowsTheWholeListAgain() async {
        let repository = StubCountryRepository()
        let sut = await loaded([.canada, .niger], repository: repository)
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value
        #expect(sut.state.names == ["Niger"])

        sut.trigger(.searchQueryChanged(""))

        #expect(sut.searchTask == nil)
        #expect(sut.state.names == ["Canada", "Niger"])
        #expect(await repository.refreshCallCount == 1)
        #expect(await repository.searchQueries == ["nig"])
    }

    /// The answer of a search that the cleared text gave up is not shown.
    @Test func clearingTheTextGivesUpTheSearchThatIsUnderWay() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setSearch(.success([.canada]), for: "nig")
        await repository.holdSearch("nig", with: gate)
        let sut = await loaded([.canada, .niger], repository: repository)
        sut.trigger(.searchQueryChanged("nig"))
        let givenUp = sut.searchTask
        #expect(await eventually { await repository.searchQueries == ["nig"] })

        sut.trigger(.searchQueryChanged(""))
        await gate.open()
        await givenUp?.value

        #expect(sut.state.names == ["Canada", "Niger"])
    }

    /// White space around the text is not part of it.
    @Test func theSameTextWithSpacesAroundItIsNotSearchedAgain() async {
        let repository = StubCountryRepository()
        let sut = await loaded([.canada, .niger], repository: repository)
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        sut.trigger(.searchQueryChanged(" nig "))
        await sut.searchTask?.value

        #expect(sut.state.names == ["Niger"])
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

    // MARK: - A search that fails

    @Test func aFailedSearchKeepsWhatTheListMatchedAndSaysWhy() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.failure(.server), for: "nig")
        let sut = await loaded([.canada, .niger], repository: repository)

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        #expect(sut.state.names == ["Niger"])
        #expect(sut.state.banner == .refreshFailed)
    }

    @Test func offlineASearchShowsWhatTheListMatchedAndSaysSo() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.failure(.offline), for: "nig")
        let sut = await loaded([.canada, .niger], repository: repository)

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        #expect(sut.state.names == ["Niger"])
        #expect(sut.state.banner == .offline)
    }

    @Test func aFailedSearchWithoutAMatchInTheListFindsNothingAndSaysWhy() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.failure(.server), for: "nig")
        let sut = await loaded([.canada], repository: repository)

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        #expect(sut.state.content == .message(.noSearchResults))
        #expect(sut.state.banner == .refreshFailed)
    }

    /// The failure belonged to the text that was searched for.
    @Test func aNewTextForgetsTheFailureOfTheEarlierOne() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.failure(.server), for: "nig")
        let sut = await loaded([.canada, .niger], repository: repository)
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value
        #expect(sut.state.banner == .refreshFailed)

        sut.trigger(.searchQueryChanged("nige"))

        #expect(sut.state.banner == nil)
        await sut.searchTask?.value
        #expect(sut.state.banner == nil)
    }

    /// Try Again is about the list: it is loaded, and the text filters it.
    @Test func retryDuringASearchLoadsTheList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.failure(.server), .success([.canada, .niger]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value
        #expect(sut.state.content == .message(.failure(.server)))

        sut.trigger(.retry)

        #expect(sut.state.content == .loading)
        #expect(await eventually { sut.state.names == ["Niger"] })
        #expect(await repository.searchQueries == ["nig"])
    }

    // MARK: - Search indicator

    @Test func theIndicatorIsShownUntilTheServerAnswers() async {
        let sut = await loaded([.canada, .niger])
        #expect(!sut.state.showsSearchIndicator)

        sut.trigger(.searchQueryChanged("nig"))
        #expect(sut.state.showsSearchIndicator)

        await sut.searchTask?.value
        #expect(!sut.state.showsSearchIndicator)
    }

    @Test func theIndicatorGoesWhenTheSearchFails() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.failure(.server), for: "nig")
        let sut = await loaded([.canada, .niger], repository: repository)

        sut.trigger(.searchQueryChanged("nig"))
        #expect(sut.state.showsSearchIndicator)

        await sut.searchTask?.value
        #expect(!sut.state.showsSearchIndicator)
    }

    @Test func theIndicatorGoesWhenTheTextIsCleared() async {
        let sut = await loaded([.canada, .niger])
        sut.trigger(.searchQueryChanged("nig"))
        #expect(sut.state.showsSearchIndicator)

        sut.trigger(.searchQueryChanged(""))

        #expect(!sut.state.showsSearchIndicator)
    }

    /// The loading indicator stands where the countries would: one is enough.
    @Test func theIndicatorIsNotShownWithTheLoadingIndicator() async {
        let sut = await loaded([.canada])

        sut.trigger(.searchQueryChanged("nig"))

        #expect(sut.state.content == .loading)
        #expect(!sut.state.showsSearchIndicator)
    }

    // MARK: - Helpers

    /// A view model that has loaded the list from the repository.
    private func loaded(
        _ countries: [Country],
        repository: StubCountryRepository = StubCountryRepository(),
        configuration: CountriesConfiguration = .testing
    ) async -> CountryListViewModel {
        await repository.setRefresh(.success(countries))
        TestDependencies.register(repository: repository, configuration: configuration)

        let sut = CountryListViewModel()
        await sut.load()
        return sut
    }
}
