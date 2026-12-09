import Cache
import CountriesDomain
import CountriesTestSupport
import Database
import DI
import DITestSupport
import Foundation
import Networking
import Testing
@testable import CountriesData

@Suite(.freshContainer)
struct StandardCountryRepositoryTests {
    @Test func thereIsNoListAtFirst() async {
        let sut = makeSUT(ScriptedNetworkProvider())
        #expect(await sut.cachedSnapshot() == nil)
    }

    @Test func refreshGivesTheNetworksCountriesWithTheTimeOfTheFetch() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany, .france])))
        let before = Date()

        let snapshots = try await refresh(sut)

        #expect(snapshots.count == 1)
        #expect(snapshots.last?.countries == [.germany, .france])
        #expect(try #require(snapshots.last).fetchedAt >= before)
        #expect(try #require(snapshots.last).fetchedAt <= Date())
    }

    // MARK: - The cache

    @Test func aCompleteRefreshIsAValidList() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany])))

        let last = try #require(try await refresh(sut).last)

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: true))
    }

    @Test func aCompleteRefreshPutsTheNetworksListInTheCache() async throws {
        let cache = StandardCache()
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany])), cache: cache)

        let last = try #require(try await refresh(sut).last)

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: last, source: .network))
    }

    /// When the cache gives the list up, the database's is what there is: to show, not to rely on.
    @Test func theListIsNoLongerValidOnceTheCacheExpiresIt() async throws {
        let cache = StandardCache(policy: TTLPolicy(ttl: 0.05))
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany])), cache: cache)
        let last = try #require(try await refresh(sut).last)

        try await Task.sleep(for: .milliseconds(150))

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    // MARK: - The database

    /// A second repository over the same database, with an empty cache, sees
    /// what the first one saved: the list survives a relaunch, and is not valid.
    @Test func theSavedListSurvivesANewRepository() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([.germany, .afghanistan, .france])), database: database)
        let last = try #require(try await refresh(first).last)

        let second = makeSUT(ScriptedNetworkProvider(), database: database)

        #expect(await second.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    @Test func theSavedListIsNotPutInTheCacheByReadingIt() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([.germany])), database: database)
        _ = try await refresh(first)
        let cache = StandardCache()
        let second = makeSUT(ScriptedNetworkProvider(), database: database, cache: cache)

        _ = await second.cachedSnapshot()

        #expect(await cache.isEmpty())
    }

    @Test func everyFieldOfACountryIsSaved() async throws {
        let country = Country(
            code: "CHE",
            alpha2Code: "CH",
            commonName: "Switzerland",
            officialName: "Swiss Confederation",
            flagEmoji: "🇨🇭",
            region: "Europe",
            subregion: "Western Europe",
            population: 8_654_622,
            capitals: ["Bern"],
            currencies: [Currency(code: "CHF", name: "Swiss franc", symbol: "Fr.")],
            languages: ["French", "German", "Italian", "Romansh"],
            borderCodes: ["AUT", "FRA", "ITA", "LIE", "DEU"]
        )
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([country])), database: database)
        _ = try await refresh(first)

        let second = makeSUT(ScriptedNetworkProvider(), database: database)

        #expect(await second.cachedSnapshot()?.snapshot.countries == [country])
    }

    @Test func anEmptyListIsStillASavedList() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([])), database: database)
        let last = try #require(try await refresh(first).last)

        let second = makeSUT(ScriptedNetworkProvider(), database: database)

        #expect(last.countries.isEmpty)
        #expect(await second.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    /// A later refresh changes a country, adds one and takes one away: the
    /// database then holds that list, in its order and with its time.
    @Test func aLaterRefreshReplacesWhatTheDatabaseHolds() async throws {
        let renamed = Country.fixture("DEU", name: "Deutschland")
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let network = ScriptedNetworkProvider(
            .page([.canada, .france, .germany]),
            .page([.canada], more: true),
            .page([renamed, .niger])
        )
        let first = makeSUT(network, database: database)
        let earlier = try #require(try await refresh(first).last)
        let last = try #require(try await refresh(first).last)

        let second = makeSUT(ScriptedNetworkProvider(), database: database)

        #expect(last.countries == [.canada, renamed, .niger])
        #expect(last.fetchedAt > earlier.fetchedAt)
        #expect(await second.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    // MARK: - Offline

    @Test func anOfflineRefreshPutsTheSavedListInTheCache() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([.germany])), database: database)
        let saved = try #require(try await refresh(first).last)
        let cache = StandardCache()
        let sut = makeSUT(ScriptedNetworkProvider(.offline), database: database, cache: cache)

        #expect(await refreshFailure(of: sut)?.reason == .offline)

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: saved, source: .database))
    }

    /// The database's list is shown while offline, and the network is asked again at the next chance.
    @Test func theSavedListInTheCacheIsNotValid() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([.germany])), database: database)
        let saved = try #require(try await refresh(first).last)
        let sut = makeSUT(ScriptedNetworkProvider(.offline), database: database)

        #expect(await refreshFailure(of: sut)?.reason == .offline)

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: false))
    }

    /// A valid list stays until a complete one replaces it.
    @Test func anOfflineRefreshKeepsTheValidList() async throws {
        let cache = StandardCache(policy: TTLPolicy(ttl: 600))
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany]), .offline), cache: cache)
        let saved = try #require(try await refresh(sut).last)

        #expect(await refreshFailure(of: sut)?.reason == .offline)

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: saved, source: .network))
        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: true))
    }

    @Test func anOfflineRefreshAfterTheValidListExpiredPutsTheSavedListInTheCache() async throws {
        let cache = StandardCache(policy: TTLPolicy(ttl: 0.05))
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany]), .offline), cache: cache)
        let saved = try #require(try await refresh(sut).last)
        try await Task.sleep(for: .milliseconds(150))

        #expect(await refreshFailure(of: sut)?.reason == .offline)

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: saved, source: .database))
    }

    @Test func anOfflineRefreshWithNothingSavedLeavesTheCacheEmpty() async {
        let cache = StandardCache()
        let sut = makeSUT(ScriptedNetworkProvider(.offline), cache: cache)

        #expect(await refreshFailure(of: sut)?.reason == .offline)

        #expect(await cache.isEmpty())
        #expect(await sut.cachedSnapshot() == nil)
    }

    @Test func aRefreshThatFailsForAnotherReasonKeepsTheValidList() async throws {
        let cache = StandardCache(policy: TTLPolicy(ttl: 600))
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany]), .status(503)), cache: cache)
        let saved = try #require(try await refresh(sut).last)

        #expect(await refreshFailure(of: sut) == CountriesError(reason: .server, detail: "HTTP 503"))

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: saved, source: .network))
    }

    /// Only being offline puts the database's list in the cache.
    @Test func aRefreshThatFailsForAnotherReasonPutsNothingInTheCache() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([.germany])), database: database)
        let saved = try #require(try await refresh(first).last)
        let cache = StandardCache()
        let sut = makeSUT(ScriptedNetworkProvider(.status(503)), database: database, cache: cache)

        #expect(await refreshFailure(of: sut) == CountriesError(reason: .server, detail: "HTTP 503"))

        #expect(await cache.isEmpty())
        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: false))
    }

    // MARK: - Failures

    @Test func aRejectedKeyIsMapped() async {
        let sut = makeSUT(ScriptedNetworkProvider(.status(401)))

        #expect(await refreshFailure(of: sut) == CountriesError(reason: .unauthorized, detail: "HTTP 401"))
    }

    @Test func aBodyThatIsNotAPageIsAnInvalidResponse() async {
        let sut = makeSUT(ScriptedNetworkProvider(.json(#"{"success":false,"data":null}"#)))

        #expect(await refreshFailure(of: sut)?.reason == .invalidResponse)
    }

    @Test func aCancelledRequestStaysACancellation() async {
        let sut = makeSUT(ScriptedNetworkProvider(.failure(URLError(.cancelled))))

        await #expect(throws: CancellationError.self) { try await refresh(sut) }
    }

    // MARK: - Pages

    @Test func refreshAsksForThePagesOneAfterAnother() async throws {
        let network = ScriptedNetworkProvider(
            .page([.afghanistan], more: true),
            .page([.albania], more: true),
            .page([.canada])
        )
        let sut = makeSUT(network)

        let snapshots = try await refresh(sut)

        // Each page starts after the records that arrived before it.
        #expect(await network.requests == [
            .fetchCountries(offset: 0),
            .fetchCountries(offset: 1),
            .fetchCountries(offset: 2),
        ])
        #expect(snapshots.map(\.countries) == [
            [.afghanistan],
            [.afghanistan, .albania],
            [.afghanistan, .albania, .canada],
        ])
    }

    /// A record that cannot be used is one the server sent all the same.
    @Test func aRecordThatCannotBeUsedCountsTowardsWhereTheNextPageStarts() async throws {
        let network = ScriptedNetworkProvider(
            .json(#"{"data":{"objects":[{"names":{"common":"No code"}},{"names":{"common":"Canada"},"codes":{"alpha_3":"CAN"}}],"meta":{"more":true}}}"#),
            .page([.germany])
        )
        let sut = makeSUT(network)

        let snapshots = try await refresh(sut)

        #expect(await network.requests == [.fetchCountries(offset: 0), .fetchCountries(offset: 2)])
        #expect(snapshots.last?.countries.map(\.code) == ["CAN", "DEU"])
    }

    @Test func refreshStopsAtAnEmptyPageEvenIfTheServerSaysMore() async throws {
        let network = ScriptedNetworkProvider(
            .page([.canada], more: true),
            .page([], more: true),
            .page([.afghanistan])
        )
        let sut = makeSUT(network)

        let snapshots = try await refresh(sut)

        #expect(snapshots.last?.countries == [.canada])
        #expect(await network.requests.count == 2)
        #expect(await sut.cachedSnapshot()?.isValid == true)
    }

    /// A page is saved when it arrives; the list is valid only with the last one.
    @Test func everyPageIsSavedWhenItArrives() async throws {
        let gate = Gate()
        let network = ScriptedNetworkProvider(.page([.afghanistan], more: true), .page([.canada]))
        await network.holdRequest(at: 1, with: gate)
        let sut = makeSUT(network)

        let refreshing = Task { try await refresh(sut) }
        #expect(await eventually { await sut.cachedSnapshot()?.snapshot.countries == [.afghanistan] })
        #expect(await sut.cachedSnapshot()?.isValid == false)

        await gate.open()
        _ = try await refreshing.value

        #expect(await sut.cachedSnapshot()?.snapshot.countries == [.afghanistan, .canada])
        #expect(await sut.cachedSnapshot()?.isValid == true)
    }

    @Test func aPageIsMergedIntoTheSavedList() async throws {
        let renamed = Country.fixture("DEU", name: "Deutschland")
        let network = ScriptedNetworkProvider(
            .page([.germany, .france]),
            .page([renamed], more: true),
            .page([.france])
        )
        let sut = makeSUT(network)
        let saved = try #require(try await refresh(sut).last)

        let snapshots = try await refresh(sut)

        // The first page replaces Germany; France, not yet fetched again, stays.
        // Most of the list is still from the earlier fetch, and says so.
        #expect(snapshots.first == CountrySnapshot(fetchedAt: saved.fetchedAt, countries: [renamed, .france]))
        let last = try #require(snapshots.last)
        #expect(last.countries == [renamed, .france])
        #expect(last.fetchedAt > saved.fetchedAt)
    }

    /// The valid list stays in the cache until the refresh's last page replaces it.
    @Test func aValidListStaysWhileARefreshRuns() async throws {
        let renamed = Country.fixture("DEU", name: "Deutschland")
        let network = ScriptedNetworkProvider(
            .page([.germany, .france]),
            .page([renamed], more: true),
            .page([.france])
        )
        let gate = Gate()
        await network.holdRequest(at: 2, with: gate)
        let sut = makeSUT(network)
        let saved = try #require(try await refresh(sut).last)

        let refreshing = Task { try await refresh(sut) }
        #expect(await eventually { await network.requests.count == 3 })

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: true))

        await gate.open()
        let last = try #require(try await refreshing.value.last)

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: true))
    }

    @Test func aCountryTheServerNoLongerHasLeavesWithTheLastPage() async throws {
        let network = ScriptedNetworkProvider(
            .page([.canada, .france, .germany]),
            .page([.canada], more: true),
            .page([.germany])
        )
        let sut = makeSUT(network)
        _ = try await refresh(sut)

        let snapshots = try await refresh(sut)

        #expect(snapshots.map(\.countries) == [[.canada, .france, .germany], [.canada, .germany]])
        #expect(await sut.cachedSnapshot()?.snapshot.countries == [.canada, .germany])
    }

    @Test func aFailureOnALaterPageKeepsThePagesBeforeItAndTheSavedCountries() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let network = ScriptedNetworkProvider(
            .page([.france, .germany]),
            .page([.canada], more: true),
            .offline
        )
        let sut = makeSUT(network, database: database)
        _ = try await refresh(sut)

        #expect(await refreshFailure(of: sut)?.reason == .offline)

        let relaunched = makeSUT(ScriptedNetworkProvider(), database: database)
        #expect(await relaunched.cachedSnapshot()?.snapshot.countries == [.france, .germany, .canada])
        #expect(await relaunched.cachedSnapshot()?.isValid == false)
    }

    @Test func aRefreshThatIsGivenUpSavesNoMorePages() async throws {
        let gate = Gate()
        let network = ScriptedNetworkProvider(.page([.afghanistan], more: true), .page([.canada]))
        await network.holdRequest(at: 1, with: gate)
        let sut = makeSUT(network)

        let refreshing = Task { try await refresh(sut) }
        #expect(await eventually { await network.requests.count == 2 })
        refreshing.cancel()
        await gate.open()
        _ = try? await refreshing.value

        #expect(await sut.cachedSnapshot()?.snapshot.countries == [.afghanistan])
        #expect(await sut.cachedSnapshot()?.isValid == false)
    }

    @Test func aRefreshThatIsGivenUpKeepsTheValidList() async throws {
        let gate = Gate()
        let network = ScriptedNetworkProvider(.page([.germany]), .page([.afghanistan], more: true), .page([.canada]))
        await network.holdRequest(at: 2, with: gate)
        let sut = makeSUT(network)
        let saved = try #require(try await refresh(sut).last)

        let refreshing = Task { try await refresh(sut) }
        #expect(await eventually { await network.requests.count == 3 })
        refreshing.cancel()
        await gate.open()
        _ = try? await refreshing.value

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: true))
    }

    // MARK: - A server that repeats itself

    /// Asking on would never end, and ending there would pass a part of the
    /// list off as the whole.
    @Test func aPageThatBringsNothingNewWhileTheServerSaysMoreFailsTheRefresh() async throws {
        let network = ScriptedNetworkProvider(
            .page([.afghanistan], more: true),
            .page([.afghanistan], more: true),
            .page([.canada])
        )
        let sut = makeSUT(network)

        #expect(await refreshFailure(of: sut)?.reason == .invalidResponse)

        #expect(await network.requests.count == 2)
        #expect(await sut.cachedSnapshot()?.snapshot.countries == [.afghanistan])
        #expect(await sut.cachedSnapshot()?.isValid == false)
    }

    @Test func aPageOfRecordsThatCannotBeUsedWhileTheServerSaysMoreFailsTheRefresh() async throws {
        let network = ScriptedNetworkProvider(
            .page([.afghanistan], more: true),
            .json(#"{"data":{"objects":[{"names":{"common":"No code"}}],"meta":{"more":true}}}"#),
            .page([.canada])
        )
        let sut = makeSUT(network)

        #expect(await refreshFailure(of: sut)?.reason == .invalidResponse)
        #expect(await network.requests.count == 2)
    }

    @Test func aPageOfRecordsThatCannotBeReadWhileTheServerSaysMoreFailsTheRefresh() async throws {
        let network = ScriptedNetworkProvider(
            .page([.afghanistan], more: true),
            .json(Self.unreadablePage),
            .page([.canada])
        )
        let sut = makeSUT(network)

        #expect(await refreshFailure(of: sut)?.reason == .invalidResponse)
        #expect(await network.requests.count == 2)
    }

    /// A server that changes the shape of its records must not empty the list.
    @Test func aFirstPageOfRecordsThatCannotBeReadKeepsTheSavedCountriesAndTheValidList() async throws {
        let network = ScriptedNetworkProvider(
            .page([.canada, .france, .germany]),
            .json(Self.unreadablePage)
        )
        let sut = makeSUT(network)
        let saved = try #require(try await refresh(sut).last)

        #expect(await refreshFailure(of: sut)?.reason == .invalidResponse)

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: true))
    }

    @Test func aRepeatedPageKeepsTheSavedCountriesAndTheValidList() async throws {
        let network = ScriptedNetworkProvider(
            .page([.canada, .france, .germany]),
            .page([.canada], more: true),
            .page([.canada], more: true)
        )
        let sut = makeSUT(network)
        let saved = try #require(try await refresh(sut).last)

        #expect(await refreshFailure(of: sut)?.reason == .invalidResponse)

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: true))
    }

    /// Without more to come there is nothing to ask on for: the list ends.
    @Test func aLastPageThatBringsNothingNewEndsTheRefresh() async throws {
        let network = ScriptedNetworkProvider(.page([.afghanistan], more: true), .page([.afghanistan]))
        let sut = makeSUT(network)

        let snapshots = try await refresh(sut)

        #expect(snapshots.last?.countries == [.afghanistan])
        #expect(await sut.cachedSnapshot()?.isValid == true)
    }

    // MARK: - A list that is not complete

    @Test func theListIsCompleteOnlyWithTheLastPage() async throws {
        let network = ScriptedNetworkProvider(
            .page([.afghanistan], more: true),
            .page([.albania], more: true),
            .page([.canada])
        )
        let sut = makeSUT(network)

        let snapshots = try await refresh(sut)

        #expect(snapshots.map(\.isComplete) == [false, false, true])
    }

    /// Its pages are merged into a list that already holds every country.
    @Test func aCompleteListStaysCompleteWhileItIsRefreshed() async throws {
        let network = ScriptedNetworkProvider(
            .page([.afghanistan, .canada]),
            .page([.afghanistan], more: true),
            .page([.canada])
        )
        let sut = makeSUT(network)
        _ = try await refresh(sut)

        let snapshots = try await refresh(sut)

        #expect(snapshots.map(\.isComplete) == [true, true])
    }

    @Test func aFirstRefreshThatStopsPartwayIsSavedAsNotComplete() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let sut = makeSUT(ScriptedNetworkProvider(.page([.afghanistan], more: true), .status(503)), database: database)

        #expect(await refreshFailure(of: sut)?.reason == .server)

        let relaunched = makeSUT(ScriptedNetworkProvider(), database: database)
        #expect(await relaunched.cachedSnapshot()?.snapshot.countries == [.afghanistan])
        #expect(await relaunched.cachedSnapshot()?.snapshot.isComplete == false)
    }

    @Test func aListThatIsNotCompleteBecomesCompleteWithTheLastPageOfALaterRefresh() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let network = ScriptedNetworkProvider(
            .page([.afghanistan], more: true),
            .status(503),
            .page([.afghanistan], more: true),
            .page([.canada])
        )
        let sut = makeSUT(network, database: database)
        #expect(await refreshFailure(of: sut)?.reason == .server)

        let snapshots = try await refresh(sut)

        #expect(snapshots.map(\.isComplete) == [false, true])
        let relaunched = makeSUT(ScriptedNetworkProvider(), database: database)
        #expect(await relaunched.cachedSnapshot()?.snapshot.isComplete == true)
    }

    /// The list a device holds while offline says whether countries are missing from it.
    @Test func aListThatIsNotCompleteStaysSoWhenACountryIsPutIntoIt() async throws {
        let cache = StandardCache()
        let network = ScriptedNetworkProvider(.page([.germany], more: true), .offline, .page([Self.renamedGermany]))
        let sut = makeSUT(network, cache: cache)
        #expect(await refreshFailure(of: sut)?.reason == .offline)

        _ = try await sut.fetchCountry(code: "DEU")

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached?.snapshot.countries == [Self.renamedGermany])
        #expect(cached?.snapshot.isComplete == false)
    }

    // MARK: - Search

    @Test func aSearchAsksTheNetworkForTheText() async throws {
        let network = ScriptedNetworkProvider(.page([.niger]))
        let sut = makeSUT(network)

        #expect(try await sut.searchCountries(named: "nig") == [.niger])
        #expect(await network.requests == [.searchCountries(query: "nig", offset: 0)])
    }

    @Test func aSearchFollowsThePagesWhileTheServerHasMore() async throws {
        let network = ScriptedNetworkProvider(.page([.afghanistan], more: true), .page([.canada]))
        let sut = makeSUT(network)

        #expect(try await sut.searchCountries(named: "a") == [.afghanistan, .canada])
        #expect(await network.requests == [
            .searchCountries(query: "a", offset: 0),
            .searchCountries(query: "a", offset: 1),
        ])
    }

    @Test func aSearchFailsWhenAPageBringsNothingNewWhileTheServerSaysMore() async {
        let network = ScriptedNetworkProvider(
            .page([.afghanistan], more: true),
            .page([.afghanistan], more: true),
            .page([.canada])
        )
        let sut = makeSUT(network)

        do {
            _ = try await sut.searchCountries(named: "a")
            Issue.record("Expected the search to fail")
        } catch {
            #expect((error as? CountriesError)?.reason == .invalidResponse)
        }
        #expect(await network.requests.count == 2)
    }

    @Test func aSearchStopsAtAnEmptyPageEvenIfTheServerSaysMore() async throws {
        let network = ScriptedNetworkProvider(
            .page([.canada], more: true),
            .page([], more: true),
            .page([.afghanistan])
        )
        let sut = makeSUT(network)

        #expect(try await sut.searchCountries(named: "a") == [.canada])
        #expect(await network.requests.count == 2)
    }

    @Test func aSearchThatFindsNothingIsAnAnswer() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([])))

        #expect(try await sut.searchCountries(named: "zzz").isEmpty)
    }

    @Test func aSearchSavesNothing() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([.niger])))

        _ = try await sut.searchCountries(named: "nig")

        #expect(await sut.cachedSnapshot() == nil)
    }

    @Test func aFailedSearchIsMapped() async {
        let sut = makeSUT(ScriptedNetworkProvider(.offline))

        do {
            _ = try await sut.searchCountries(named: "nig")
            Issue.record("Expected the search to fail")
        } catch {
            #expect((error as? CountriesError)?.reason == .offline)
        }
    }

    // MARK: - One country

    @Test func aCountryIsAskedOfTheServerByItsCode() async throws {
        let network = ScriptedNetworkProvider(.page([.germany]))
        let sut = makeSUT(network)

        #expect(try await sut.fetchCountry(code: "DEU") == .germany)
        #expect(await network.requests == [.countryDetails(code: "DEU")])
    }

    /// The server answers a code it does not know with an empty page.
    @Test func aCodeTheServerDoesNotKnowIsNoCountry() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([])))

        #expect(try await sut.fetchCountry(code: "XXX") == nil)
    }

    @Test func aCountryStartsNoList() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany])))

        _ = try await sut.fetchCountry(code: "DEU")

        #expect(await sut.cachedSnapshot() == nil)
    }

    @Test func aCountryTakesItsPlaceInTheCachedList() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([.france, .germany, .canada]), .page([Self.renamedGermany])))
        let last = try #require(try await refresh(sut).last)

        _ = try await sut.fetchCountry(code: "DEU")

        let updated = CountrySnapshot(fetchedAt: last.fetchedAt, countries: [.france, Self.renamedGermany, .canada])
        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: updated, isValid: true))
    }

    /// The database's list, cached while offline, stays not valid.
    @Test func aCountryKeepsTheSourceOfTheCachedList() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(ScriptedNetworkProvider(.page([.germany])), database: database)
        let saved = try #require(try await refresh(first).last)
        let cache = StandardCache()
        let sut = makeSUT(ScriptedNetworkProvider(.offline, .page([Self.renamedGermany])), database: database, cache: cache)
        #expect(await refreshFailure(of: sut)?.reason == .offline)

        _ = try await sut.fetchCountry(code: "DEU")

        let updated = CountrySnapshot(fetchedAt: saved.fetchedAt, countries: [Self.renamedGermany])
        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: updated, source: .database))
    }

    @Test func aCountryTheCachedListDoesNotHoldIsNotAdded() async throws {
        let sut = makeSUT(ScriptedNetworkProvider(.page([.france]), .page([.germany])))
        let last = try #require(try await refresh(sut).last)

        _ = try await sut.fetchCountry(code: "DEU")

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: true))
    }

    /// A list put back in the cache would have its time counted again; one that holds the record already is left alone.
    @Test func aCountryTheCachedListHoldsAsItIsLeavesTheListsTime() async throws {
        let cache = StandardCache(policy: TTLPolicy(ttl: 0.1))
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany]), .page([.germany])), cache: cache)
        let last = try #require(try await refresh(sut).last)
        try await Task.sleep(for: .milliseconds(60))

        _ = try await sut.fetchCountry(code: "DEU")
        try await Task.sleep(for: .milliseconds(60))

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    @Test func aCountryIsNotWrittenToTheDatabase() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let sut = makeSUT(ScriptedNetworkProvider(.page([.germany]), .page([Self.renamedGermany])), database: database)
        let last = try #require(try await refresh(sut).last)

        _ = try await sut.fetchCountry(code: "DEU")

        let relaunched = makeSUT(ScriptedNetworkProvider(), database: database)
        #expect(await relaunched.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    /// The refresh's list is the newer one: the country fetched meanwhile is not put into it.
    @Test func aRefreshThatStartsWhileACountryIsFetchedKeepsItsList() async throws {
        let gate = Gate()
        let network = ScriptedNetworkProvider(.page([.germany]), .page([Self.renamedGermany]), .page([.germany, .france]))
        await network.holdRequest(at: 1, with: gate)
        let sut = makeSUT(network)
        try await refresh(sut)

        let fetching = Task { try await sut.fetchCountry(code: "DEU") }
        #expect(await eventually { await network.requests.count == 2 })
        let last = try #require(try await refresh(sut).last)
        await gate.open()
        #expect(try await fetching.value == Self.renamedGermany)

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: true))
    }

    @Test func aFailedCountryIsMapped() async {
        let sut = makeSUT(ScriptedNetworkProvider(.status(401)))

        do {
            _ = try await sut.fetchCountry(code: "DEU")
            Issue.record("Expected the request to fail")
        } catch {
            #expect((error as? CountriesError)?.reason == .unauthorized)
        }
    }

    // MARK: - Helpers

    /// Germany as the server might have it a moment after the list was fetched.
    private static let renamedGermany = Country.fixture("DEU", name: "Deutschland", alpha2Code: "DE", flagEmoji: "🇩🇪")

    /// A page whose records are not of the shape the app reads, with more to come.
    private static let unreadablePage = #"{"data":{"objects":[{"population":"many"},{"population":"more"}],"meta":{"more":true}}}"#

    /// Runs a refresh to its end and gives the list after every page.
    @discardableResult
    private func refresh(_ sut: StandardCountryRepository) async throws -> [CountrySnapshot] {
        var snapshots: [CountrySnapshot] = []
        for try await snapshot in sut.refreshSnapshot() {
            snapshots.append(snapshot)
        }
        return snapshots
    }

    /// What a refresh fails with; nil when it succeeds, or fails with something
    /// that is not a ``CountriesError``.
    private func refreshFailure(of sut: StandardCountryRepository) async -> CountriesError? {
        do {
            try await refresh(sut)
            return nil
        } catch {
            return error as? CountriesError
        }
    }

    /// A repository over the network, a database in memory and a cache that
    /// expires nothing, unless others are given.
    private func makeSUT(
        _ network: ScriptedNetworkProvider,
        database: any DatabaseProvider = CountriesDatabase.makeProvider(storage: .memory),
        cache: StandardCache = StandardCache(policy: TTLPolicy(ttl: 600))
    ) -> StandardCountryRepository {
        let container = DIContainer.shared
        container.register(as: (any NetworkProvider).self, override: true) { network }
        container.register(as: (any DatabaseProvider).self, name: CountriesDatabase.name, override: true) { database }
        container.register(as: (any Cache).self, name: CountriesCacheName.snapshot, override: true) { cache }
        TestDependencies.registerLogger()
        return StandardCountryRepository()
    }
}
