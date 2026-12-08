import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Testing
@testable import CountriesUI

@MainActor
@Suite(.freshContainer)
struct CountryListViewModelTests {
    static let saved = CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: [.france])

    // MARK: - Loading

    @Test func startsInTheLoadingState() {
        TestDependencies.register()
        #expect(CountryListViewModel().state == CountryListViewState())
    }

    @Test func showsTheServersList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany, .canada]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.phase == .loaded)
        #expect(sut.state.countries == [.germany, .canada])
        #expect(sut.state.savedAt == StubCountryRepository.refreshDate)
        #expect(sut.state.refreshFailure == nil)
    }

    @Test func showsTheSavedListWhileTheServerIsAsked() async {
        let repository = StubCountryRepository(cached: Self.saved)
        let gate = Gate()
        await repository.setRefresh(.success([.germany]))
        await repository.holdRefresh(with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        let loading = Task { await sut.load() }
        let showedTheSavedList = await eventually { sut.state.phase == .loaded }

        #expect(showedTheSavedList)
        #expect(sut.state.countries == [.france])
        #expect(sut.state.savedAt == Self.saved.fetchedAt)

        await gate.open()
        await loading.value

        #expect(sut.state.countries == [.germany])
        #expect(sut.state.savedAt == StubCountryRepository.refreshDate)
    }

    @Test func anEmptyServerListIsShownAsLoaded() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.content == .empty(.noCountries))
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
        #expect(await eventually { sut.state.phase == .loaded })
        #expect(sut.state.countries == [.germany])

        await gate.open()
        await load.value

        #expect(sut.state.countries == [.germany, .france])
    }

    @Test func aFailureAfterTheFirstPageKeepsTheListAndSaysWhy() async {
        let repository = StubCountryRepository()
        await repository.setRefreshPages([[.germany]], thenFailing: .offline)
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.phase == .loaded)
        #expect(sut.state.countries == [.germany])
        #expect(sut.state.banner == .offline(savedAt: StubCountryRepository.refreshDate))
    }

    // MARK: - Failure

    @Test func aFailureWithNothingSavedIsShownInsteadOfTheList() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.failure(.offline))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.phase == .failed(.offline))
        #expect(sut.state.banner == nil)
    }

    @Test func aFailureWithASavedListKeepsTheListAndSaysWhy() async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setRefresh(.failure(.offline))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()

        #expect(sut.state.phase == .loaded)
        #expect(sut.state.countries == [.france])
        #expect(sut.state.refreshFailure == .offline)
        #expect(sut.state.banner == .offline(savedAt: Self.saved.fetchedAt))
    }

    @Test func aRefreshThatSucceedsLaterRemovesTheReason() async {
        let repository = StubCountryRepository(cached: Self.saved)
        await repository.setRefresh(.failure(.offline), .success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        await sut.load()
        await sut.load()

        #expect(sut.state.refreshFailure == nil)
        #expect(sut.state.banner == nil)
        #expect(sut.state.countries == [.germany])
    }

    // MARK: - Retry

    @Test func retryShowsLoadingAndThenTheList() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setRefresh(.failure(.server), .success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        await sut.load()
        #expect(sut.state.phase == .failed(.server))
        await repository.holdRefresh(with: gate)

        sut.trigger(.retry)

        #expect(sut.state.phase == .loading)
        await gate.open()
        #expect(await eventually { sut.state.phase == .loaded })
        #expect(sut.state.countries == [.germany])
    }

    // MARK: - Appearing

    @Test func appearingLoadsTheCountriesAndTheFavorites() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany, .france]))
        TestDependencies.register(repository: repository, favorites: StubFavoritesRepository(codes: ["FRA"]))
        let sut = CountryListViewModel()

        sut.trigger(.onAppear)

        #expect(await eventually { sut.state.phase == .loaded && sut.state.favoriteCodes == ["FRA"] })
        #expect(sut.state.countries == [.germany, .france])
    }

    @Test func appearingAgainDoesNotAskTheServerAgain() async {
        let repository = StubCountryRepository()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.phase == .loaded })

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
        #expect(await eventually { sut.state.phase == .loaded })
        #expect(sut.state.favoriteCodes.isEmpty)

        await favorites.setCodes(["DEU"])
        sut.trigger(.onAppear)

        #expect(await eventually { sut.state.favoriteCodes == ["DEU"] })
    }

    // MARK: - Reconnecting

    @Test func theListIsLoadedAgainWhenTheConnectionComesBack() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.failure(.offline), .success([.germany]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.phase == .failed(.offline) })

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { sut.state.phase == .loaded })
        #expect(sut.state.countries == [.germany])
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

        #expect(await eventually { sut.state.phase == .loaded })
        #expect(sut.state.countries == [.germany])
    }

    @Test func aConnectionThatWasThereFromTheStartDoesNotLoadAgain() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setRefresh(.success([.germany]))
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryListViewModel()
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.phase == .loaded })

        connectivity.send(true)
        connectivity.finish()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await repository.refreshCallCount == 1)
    }

    // MARK: - Filter and navigation

    @Test func selectingAFilterChangesTheFilter() {
        TestDependencies.register()
        let sut = CountryListViewModel()

        sut.trigger(.filterSelected(.favorites))
        #expect(sut.state.filter == .favorites)

        sut.trigger(.filterSelected(.all))
        #expect(sut.state.filter == .all)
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

        #expect(sut.state.query == "nig")
        #expect(sut.state.content == .loading)

        await sut.searchTask?.value

        #expect(sut.state.searchResults == [.niger])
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
        #expect(sut.state.searchResults == [.germany])
    }

    /// The answer to an earlier text arrives after the text has changed: it is not shown.
    @Test func anAnswerForAnEarlierTextIsDiscarded() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.niger, .germany]), for: "ge")
        await repository.setSearch(.success([.germany]), for: "ger")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()

        sut.trigger(.searchQueryChanged("ger"))
        await sut.searchTask?.value
        await sut.performSearch("ge")

        #expect(sut.state.searchResults == [.germany])
    }

    /// A search that is still under way when the text changes is given up.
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

        #expect(sut.state.searchResults == [.germany])
    }

    @Test func clearingTheTextShowsTheListAgain() async {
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
        #expect(sut.state.searchResults == nil)
        #expect(sut.state.content.sectionTitles == ["C"])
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

    /// The search field reports its text again when nothing was typed.
    @Test func theSameTextAgainIsNotSearchedAgain() async {
        let repository = StubCountryRepository()
        await repository.setSearch(.success([.niger]), for: "nig")
        TestDependencies.register(repository: repository)
        let sut = CountryListViewModel()
        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        sut.trigger(.searchQueryChanged("nig"))
        await sut.searchTask?.value

        #expect(sut.state.searchResults == [.niger])
        #expect(await repository.searchQueries == ["nig"])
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

        #expect(sut.state.searchFailure == .offline)
        #expect(sut.state.content == .failed(.offline))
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

        sut.trigger(.retry)

        #expect(sut.state.content == .loading)

        await sut.searchTask?.value

        #expect(sut.state.searchFailure == nil)
        #expect(sut.state.searchResults == [.niger])
        #expect(await repository.searchQueries == ["nig", "nig"])
        #expect(await repository.refreshCallCount == 1)
    }
}
