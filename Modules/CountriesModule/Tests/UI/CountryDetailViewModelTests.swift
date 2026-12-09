import Combine
import CountriesDomain
import CountriesTestSupport
import DI
import DITestSupport
import Foundation
import Logger
import Testing
@testable import CountriesUI

/// What the detail view model does when the view tells it something: what it
/// asks for, and what the screen shows before and after the answer.
@MainActor
@Suite(.freshContainer)
struct CountryDetailViewModelTests {
    static let savedGermany = Country.fixture("DEU", name: "Germany", alpha2Code: "DE", flagEmoji: "🇩🇪")
    static let freshGermany = Country.fixture(
        "DEU", name: "Germany", officialName: "Federal Republic of Germany", alpha2Code: "DE", flagEmoji: "🇩🇪"
    )

    // MARK: - Loading

    @Test func startsInTheLoadingState() {
        TestDependencies.register()
        let sut = CountryDetailViewModel(code: "DEU")

        #expect(sut.state.content == .loading)
        #expect(sut.state.title == nil)
        #expect(sut.state.banner == nil)
        #expect(sut.state.favorite == nil)
        #expect(!sut.state.showsRefreshIndicator)
        #expect(sut.state.imageRetry == 0)
    }

    @Test func showsTheServersCountry() async {
        let repository = StubCountryRepository()
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        await sut.load()

        #expect(sut.state.name == "Germany")
        #expect(sut.state.officialName == "Federal Republic of Germany")
        #expect(sut.state.title == "Germany")
        #expect(sut.state.banner == nil)
        #expect(!sut.state.showsRefreshIndicator)
    }

    @Test func showsTheSavedCountryWithTheIndicatorWhileTheServerIsAsked() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.savedGermany]))
        let gate = Gate()
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        await repository.holdCountry("DEU", with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        let loading = Task { await sut.load() }
        let showedTheSavedCountry = await eventually { sut.state.officialName == "Germany" }

        #expect(showedTheSavedCountry)
        #expect(sut.state.showsRefreshIndicator)

        await gate.open()
        await loading.value

        #expect(sut.state.officialName == "Federal Republic of Germany")
        #expect(!sut.state.showsRefreshIndicator)
    }

    @Test func showsTheCountryOfAValidListWithoutAskingTheServer() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.savedGermany]), isValid: true)
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        await sut.load()

        #expect(sut.state.name == "Germany")
        #expect(sut.state.officialName == "Germany")
        #expect(sut.state.banner == nil)
        #expect(!sut.state.showsRefreshIndicator)
        #expect(await repository.requestedCodes.isEmpty)
    }

    /// The indicator is for a country on screen; the loading indicator stands
    /// in for it otherwise.
    @Test func theIndicatorIsNotShownWithTheLoadingIndicator() async {
        let repository = StubCountryRepository()
        let gate = Gate()
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        await repository.holdCountry("DEU", with: gate)
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        let loading = Task { await sut.load() }
        let asked = await eventually { await repository.requestedCodes == ["DEU"] }

        #expect(asked)
        #expect(sut.state.content == .loading)
        #expect(!sut.state.showsRefreshIndicator)

        await gate.open()
        await loading.value
    }

    // MARK: - Failure

    @Test func anOfflineServerKeepsTheSavedCountryAndSaysSo() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.savedGermany]))
        await repository.setCountry(.failure(.offline), for: "DEU")
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        await sut.load()

        #expect(sut.state.name == "Germany")
        #expect(sut.state.banner == .offline)
        #expect(!sut.state.showsRefreshIndicator)
    }

    @Test func aFailingServerKeepsTheSavedCountryAndSaysWhy() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.savedGermany]))
        await repository.setCountry(.failure(.server), for: "DEU")
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        await sut.load()

        #expect(sut.state.name == "Germany")
        #expect(sut.state.banner == .refreshFailed)
    }

    @Test func aFailureWithNothingSavedIsShownInsteadOfTheCountry() async {
        let repository = StubCountryRepository()
        await repository.setCountry(.failure(.unauthorized), for: "DEU")
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        await sut.load()

        #expect(sut.state.message == .failure(.unauthorized))
        #expect(sut.state.title == nil)
        #expect(sut.state.banner == nil)
    }

    @Test func aCountryNobodyHasIsNotFound() async {
        TestDependencies.register()
        let sut = CountryDetailViewModel(code: "XXX")

        await sut.load()

        #expect(sut.state.message?.icon == .search)
        #expect(sut.state.message?.text == "This country couldn’t be found.")
        #expect(sut.state.message?.actionTitle == "Try Again")
    }

    // MARK: - Retry

    @Test func retryShowsLoadingAndThenTheCountry() async {
        let repository = StubCountryRepository()
        await repository.setCountry(.failure(.offline), .success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")
        await sut.load()

        sut.trigger(.retry)

        #expect(sut.state.content == .loading)
        await sut.loadTask?.value
        #expect(sut.state.name == "Germany")
        #expect(await repository.requestedCodes == ["DEU", "DEU"])
    }

    // MARK: - Appearing

    @Test func appearingLoadsTheCountryAndTheFavorite() async {
        let repository = StubCountryRepository()
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository, favorites: StubFavoritesRepository(codes: ["DEU"]))
        let sut = CountryDetailViewModel(code: "DEU")

        sut.trigger(.onAppear)

        #expect(await eventually { sut.state.name == "Germany" && sut.state.isFavorite == true })
    }

    /// Coming back from a bordering country does not ask the server again.
    @Test func appearingAgainDoesNotAskTheServerAgain() async {
        let repository = StubCountryRepository()
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository)
        let sut = CountryDetailViewModel(code: "DEU")

        sut.trigger(.onAppear)
        await sut.loadTask?.value
        sut.trigger(.onAppear)
        await sut.loadTask?.value

        #expect(await repository.requestedCodes == ["DEU"])
    }

    /// The same country further up the stack may have changed the favorite.
    @Test func everyAppearanceReadsTheFavoriteAgain() async {
        let favorites = StubFavoritesRepository()
        TestDependencies.register(favorites: favorites)
        let sut = CountryDetailViewModel(code: "DEU")

        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.isFavorite == false })

        await favorites.setCodes(["DEU"])
        sut.trigger(.onAppear)

        #expect(await eventually { sut.state.isFavorite == true })
    }

    // MARK: - Reconnecting

    @Test func theCountryIsAskedForAgainWhenTheConnectionComesBack() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.savedGermany]))
        let connectivity = StubConnectivityMonitor()
        await repository.setCountry(.failure(.offline), .success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryDetailViewModel(code: "DEU")
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.banner == .offline })

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { sut.state.officialName == "Federal Republic of Germany" })
        #expect(sut.state.banner == nil)
        #expect(await repository.requestedCodes == ["DEU", "DEU"])
    }

    /// A refresh that failed for want of a connection is no longer the news
    /// once the connection is back, even before the server has answered.
    @Test func theBannerOfAnOfflineRefreshGoesAsSoonAsTheConnectionComesBack() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.savedGermany]))
        let connectivity = StubConnectivityMonitor()
        let gate = Gate()
        await repository.setCountry(.failure(.offline), .success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryDetailViewModel(code: "DEU")
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.banner == .offline })
        await repository.holdCountry("DEU", with: gate)

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { await repository.requestedCodes.count == 2 })
        #expect(sut.state.banner == nil)
        #expect(sut.state.officialName == "Germany")
        #expect(await eventually { sut.state.showsRefreshIndicator })

        await gate.open()
        await sut.loadTask?.value
        #expect(sut.state.officialName == "Federal Republic of Germany")
        #expect(!sut.state.showsRefreshIndicator)
    }

    @Test func aCountryThatCouldNotBeLoadedIsAskedForAgainWhenTheConnectionComesBack() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setCountry(.failure(.offline), .success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryDetailViewModel(code: "DEU")
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.message == .failure(.offline) })

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { sut.state.name == "Germany" })
        #expect(sut.state.banner == nil)
    }

    /// The flag's picture could not be had without a connection either. A
    /// country of the valid list is read again, and the server is not asked.
    @Test func theFlagIsAskedForAgainWhenTheConnectionComesBack() async {
        let repository = StubCountryRepository(cached: Self.saved([Self.savedGermany]), isValid: true)
        let connectivity = StubConnectivityMonitor()
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryDetailViewModel(code: "DEU")
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.name == "Germany" })

        connectivity.send(false)
        connectivity.send(true)

        #expect(await eventually { sut.state.imageRetry == 1 })
        await sut.loadTask?.value
        #expect(sut.state.name == "Germany")
        #expect(await repository.requestedCodes.isEmpty)
    }

    @Test func aConnectionThatWasThereFromTheStartDoesNotAskAgain() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryDetailViewModel(code: "DEU")
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.name == "Germany" })

        connectivity.send(true)
        connectivity.finish()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await repository.requestedCodes == ["DEU"])
        #expect(sut.state.imageRetry == 0)
    }

    /// Losing the connection asks for nothing: what failed without it is
    /// asked for when it comes back.
    @Test func losingTheConnectionAsksForNothing() async {
        let repository = StubCountryRepository()
        let connectivity = StubConnectivityMonitor()
        await repository.setCountry(.success(Self.freshGermany), for: "DEU")
        TestDependencies.register(repository: repository, connectivity: connectivity)
        let sut = CountryDetailViewModel(code: "DEU")
        sut.trigger(.onAppear)
        #expect(await eventually { sut.state.name == "Germany" })

        connectivity.send(true)
        connectivity.send(false)
        connectivity.finish()
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await repository.requestedCodes == ["DEU"])
        #expect(sut.state.imageRetry == 0)
    }

    // MARK: - Favorite

    @Test func theStarSaysWhatATapDoes() async {
        TestDependencies.register(favorites: StubFavoritesRepository(codes: ["FRA"]))
        let germany = CountryDetailViewModel(code: "DEU")
        let france = CountryDetailViewModel(code: "FRA")

        await germany.loadFavorite()
        await france.loadFavorite()

        #expect(germany.state.favorite == .init(icon: .star, accessibilityLabel: "Add to favorites"))
        #expect(france.state.favorite == .init(icon: .starFilled, accessibilityLabel: "Remove from favorites"))
    }

    @Test func tappingTheStarMarksTheCountryAtOnceAndSavesIt() async {
        let favorites = StubFavoritesRepository()
        TestDependencies.register(favorites: favorites)
        let sut = CountryDetailViewModel(code: "DEU")
        await sut.loadFavorite()

        sut.trigger(.favoriteToggled)

        #expect(sut.state.isFavorite == true)
        await sut.favoriteTask?.value
        #expect(await favorites.favoriteCodes() == ["DEU"])
    }

    @Test func tappingTheStarOfAFavoriteTakesItOut() async {
        let favorites = StubFavoritesRepository(codes: ["DEU", "FRA"])
        TestDependencies.register(favorites: favorites)
        let sut = CountryDetailViewModel(code: "DEU")
        await sut.loadFavorite()

        sut.trigger(.favoriteToggled)

        #expect(sut.state.isFavorite == false)
        await sut.favoriteTask?.value
        #expect(await favorites.favoriteCodes() == ["FRA"])
    }

    /// The changes are saved in the order they were made.
    @Test func tappingTheStarTwiceLeavesTheFavoritesAsTheyWere() async {
        let favorites = StubFavoritesRepository()
        TestDependencies.register(favorites: favorites)
        let sut = CountryDetailViewModel(code: "DEU")
        await sut.loadFavorite()

        sut.trigger(.favoriteToggled)
        sut.trigger(.favoriteToggled)

        #expect(sut.state.isFavorite == false)
        await sut.favoriteTask?.value
        #expect(await favorites.favoriteCodes().isEmpty)
    }

    @Test func theStarDoesNothingBeforeTheFavoritesAreRead() {
        TestDependencies.register()
        let sut = CountryDetailViewModel(code: "DEU")

        sut.trigger(.favoriteToggled)

        #expect(sut.state.favorite == nil)
        #expect(sut.favoriteTask == nil)
    }

    // MARK: - Navigation

    @Test func selectingABorderAsksToOpenIt() {
        TestDependencies.register()
        let sut = CountryDetailViewModel(code: "DEU")
        var events: [CountryDetailViewModelEvent] = []
        var cancellables: Set<AnyCancellable> = []
        sut.eventPublisher
            .sink { events.append($0) }
            .store(in: &cancellables)

        sut.trigger(.borderSelected(code: "FRA"))

        #expect(events == [.openCountry(code: "FRA")])
    }

    // MARK: - Logging

    /// An event is logged by its name. What it carries is left out.
    @Test func logsAnEventByItsNameWithoutWhatItCarries() {
        let log = InMemoryLogProvider()
        TestDependencies.register()
        TestDependencies.registerLogger(providers: [log])
        let sut = CountryDetailViewModel(code: "DEU")

        sut.trigger(.borderSelected(code: "FRA"))

        let entries = log.entries
        #expect(entries.count == 1)
        #expect(entries.first?.level == .debug)
        #expect(entries.first?.text.hasSuffix("Triggered borderSelected") == true)
    }

    // MARK: - Helpers

    private static func saved(_ countries: [Country]) -> CountrySnapshot {
        CountrySnapshot(fetchedAt: Date(timeIntervalSince1970: 1_700_000_000), countries: countries)
    }
}
