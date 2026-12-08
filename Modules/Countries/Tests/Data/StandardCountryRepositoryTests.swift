import Cache
import CountriesDomain
import CountriesTestSupport
import Database
import DI
import DITestSupport
import Foundation
import Testing
@testable import CountriesData

@Suite(.freshContainer)
struct StandardCountryRepositoryTests {
    @Test func thereIsNoListAtFirst() async {
        let sut = makeSUT(service: StubCountriesService())
        #expect(await sut.cachedSnapshot() == nil)
    }

    @Test func refreshGivesTheServicesCountriesWithTheTimeOfTheFetch() async throws {
        let sut = makeSUT(service: StubCountriesService(.success([.germany, .france])))
        let before = Date()

        let snapshots = try await refresh(sut)

        #expect(snapshots.count == 1)
        #expect(snapshots.last?.countries == [.germany, .france])
        #expect(try #require(snapshots.last).fetchedAt >= before)
        #expect(try #require(snapshots.last).fetchedAt <= Date())
    }

    // MARK: - The cache

    @Test func aCompleteRefreshIsAValidList() async throws {
        let sut = makeSUT(service: StubCountriesService(.success([.germany])))

        let last = try #require(try await refresh(sut).last)

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: true))
    }

    @Test func aCompleteRefreshPutsTheNetworksListInTheCache() async throws {
        let cache = StandardCache()
        let sut = makeSUT(service: StubCountriesService(.success([.germany])), cache: cache)

        let last = try #require(try await refresh(sut).last)

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: last, source: .network))
    }

    /// When the cache gives the list up, the database's is what there is: to show, not to rely on.
    @Test func theListIsNoLongerValidOnceTheCacheExpiresIt() async throws {
        let cache = StandardCache(policy: TTLPolicy(ttl: 0.05))
        let sut = makeSUT(service: StubCountriesService(.success([.germany])), cache: cache)
        let last = try #require(try await refresh(sut).last)

        try await Task.sleep(for: .milliseconds(150))

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    /// A second repository over the same database, with an empty cache, sees
    /// what the first one saved: the list survives a relaunch, and is not valid.
    @Test func theSavedListSurvivesANewRepository() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(service: StubCountriesService(.success([.germany])), database: database)
        let last = try #require(try await refresh(first).last)

        let second = makeSUT(service: StubCountriesService(), database: database)

        #expect(await second.cachedSnapshot() == CachedSnapshot(snapshot: last, isValid: false))
    }

    @Test func theSavedListIsNotPutInTheCacheByReadingIt() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(service: StubCountriesService(.success([.germany])), database: database)
        _ = try await refresh(first)
        let cache = StandardCache()
        let second = makeSUT(service: StubCountriesService(), database: database, cache: cache)

        _ = await second.cachedSnapshot()

        #expect(await cache.isEmpty())
    }

    // MARK: - Offline

    @Test func anOfflineRefreshPutsTheSavedListInTheCache() async throws {
        let database = CountriesDatabase.makeProvider(storage: .memory)
        let first = makeSUT(service: StubCountriesService(.success([.germany])), database: database)
        let saved = try #require(try await refresh(first).last)
        let cache = StandardCache()
        let sut = makeSUT(
            service: StubCountriesService(.failure(CountriesError.offline)),
            database: database,
            cache: cache
        )

        await #expect(throws: CountriesError.offline) { _ = try await refresh(sut) }

        let cached: CachedCountries? = await cache.value(forKey: StandardCountryRepository.cacheKey)
        #expect(cached == CachedCountries(snapshot: saved, source: .database))
    }

    /// The database's list is shown while offline, and the network is asked again at the next chance.
    @Test func theSavedListInTheCacheIsNotValid() async throws {
        let service = StubCountriesService(.success([.germany]), .failure(CountriesError.offline))
        let sut = makeSUT(service: service)
        let saved = try #require(try await refresh(sut).last)

        await #expect(throws: CountriesError.offline) { _ = try await refresh(sut) }

        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: false))
    }

    @Test func anOfflineRefreshWithNothingSavedLeavesTheCacheEmpty() async {
        let cache = StandardCache()
        let sut = makeSUT(service: StubCountriesService(.failure(CountriesError.offline)), cache: cache)

        await #expect(throws: CountriesError.offline) { _ = try await refresh(sut) }

        #expect(await cache.isEmpty())
        #expect(await sut.cachedSnapshot() == nil)
    }

    /// Only being offline puts the database's list in the cache.
    @Test func aRefreshThatFailsForAnotherReasonLeavesTheCacheEmptyAndTheSavedList() async throws {
        let cache = StandardCache()
        let service = StubCountriesService(.success([.germany]), .failure(CountriesError.server))
        let sut = makeSUT(service: service, cache: cache)
        let saved = try #require(try await refresh(sut).last)

        await #expect(throws: CountriesError.server) { _ = try await refresh(sut) }

        #expect(await cache.isEmpty())
        #expect(await sut.cachedSnapshot() == CachedSnapshot(snapshot: saved, isValid: false))
    }

    // MARK: - Pages

    @Test func refreshAsksForThePagesOneAfterAnother() async throws {
        let service = StubCountriesService(pages: [
            .success(CountriesPage(countries: [.afghanistan], hasMore: true)),
            .success(CountriesPage(countries: [.albania], hasMore: true)),
            .success(CountriesPage(countries: [.canada], hasMore: false)),
        ])
        let sut = makeSUT(service: service)

        let snapshots = try await refresh(sut)

        #expect(await service.offsets == [0, 100, 200])
        #expect(snapshots.map(\.countries) == [
            [.afghanistan],
            [.afghanistan, .albania],
            [.afghanistan, .albania, .canada],
        ])
    }

    /// A page is saved when it arrives; the list is valid only with the last one.
    @Test func everyPageIsSavedWhenItArrives() async throws {
        let gate = Gate()
        let service = StubCountriesService(pages: [
            .success(CountriesPage(countries: [.afghanistan], hasMore: true)),
            .success(CountriesPage(countries: [.canada], hasMore: false)),
        ])
        await service.holdCall(at: 1, with: gate)
        let sut = makeSUT(service: service)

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
        let service = StubCountriesService(pages: [
            .success(CountriesPage(countries: [.germany, .france], hasMore: false)),
            .success(CountriesPage(countries: [renamed], hasMore: true)),
            .success(CountriesPage(countries: [.france], hasMore: false)),
        ])
        let gate = Gate()
        await service.holdCall(at: 2, with: gate)
        let sut = makeSUT(service: service)
        let saved = try #require(try await refresh(sut).last)

        let refreshing = Task { try await refresh(sut) }

        // The first page replaces Germany; France, not yet fetched again, stays.
        #expect(await eventually { await sut.cachedSnapshot()?.snapshot.countries == [renamed, .france] })
        // Most of the list is still from the earlier fetch, and says so.
        #expect(await sut.cachedSnapshot()?.snapshot.fetchedAt == saved.fetchedAt)

        await gate.open()
        let last = try #require(try await refreshing.value.last)

        #expect(last.countries == [renamed, .france])
        #expect(last.fetchedAt > saved.fetchedAt)
    }

    @Test func aCountryTheServerNoLongerHasLeavesWithTheLastPage() async throws {
        let service = StubCountriesService(pages: [
            .success(CountriesPage(countries: [.canada, .france, .germany], hasMore: false)),
            .success(CountriesPage(countries: [.canada], hasMore: true)),
            .success(CountriesPage(countries: [.germany], hasMore: false)),
        ])
        let sut = makeSUT(service: service)
        _ = try await refresh(sut)

        let snapshots = try await refresh(sut)

        #expect(snapshots.map(\.countries) == [[.canada, .france, .germany], [.canada, .germany]])
        #expect(await sut.cachedSnapshot()?.snapshot.countries == [.canada, .germany])
    }

    @Test func aFailureOnALaterPageKeepsThePagesBeforeItAndTheSavedCountries() async throws {
        let service = StubCountriesService(pages: [
            .success(CountriesPage(countries: [.france, .germany], hasMore: false)),
            .success(CountriesPage(countries: [.canada], hasMore: true)),
            .failure(CountriesError.offline),
        ])
        let sut = makeSUT(service: service)
        _ = try await refresh(sut)

        await #expect(throws: CountriesError.offline) { _ = try await refresh(sut) }

        #expect(await sut.cachedSnapshot()?.snapshot.countries == [.france, .germany, .canada])
        #expect(await sut.cachedSnapshot()?.isValid == false)
    }

    @Test func aRefreshThatIsGivenUpSavesNoMorePages() async throws {
        let gate = Gate()
        let service = StubCountriesService(pages: [
            .success(CountriesPage(countries: [.afghanistan], hasMore: true)),
            .success(CountriesPage(countries: [.canada], hasMore: false)),
        ])
        await service.holdCall(at: 1, with: gate)
        let sut = makeSUT(service: service)

        let refreshing = Task { try await refresh(sut) }
        #expect(await eventually { await service.offsets == [0, 100] })
        refreshing.cancel()
        await gate.open()
        _ = try? await refreshing.value

        #expect(await sut.cachedSnapshot()?.snapshot.countries == [.afghanistan])
        #expect(await sut.cachedSnapshot()?.isValid == false)
    }

    // MARK: - Search

    @Test func aSearchIsTheServicesAnswer() async throws {
        let service = StubCountriesService(.success([.niger]))
        let sut = makeSUT(service: service)

        #expect(try await sut.searchCountries(named: "nig") == [.niger])
        #expect(await service.searchQueries == ["nig"])
    }

    @Test func aSearchSavesNothing() async throws {
        let sut = makeSUT(service: StubCountriesService(.success([.niger])))

        _ = try await sut.searchCountries(named: "nig")

        #expect(await sut.cachedSnapshot() == nil)
    }

    @Test func aFailedSearchThrowsTheServicesError() async {
        let sut = makeSUT(service: StubCountriesService(.failure(CountriesError.offline)))

        await #expect(throws: CountriesError.offline) {
            try await sut.searchCountries(named: "nig")
        }
    }

    // MARK: - Helpers

    /// Runs a refresh to its end and gives the list after every page.
    @discardableResult
    private func refresh(_ sut: StandardCountryRepository) async throws -> [CountrySnapshot] {
        var snapshots: [CountrySnapshot] = []
        for try await snapshot in sut.refreshSnapshot() {
            snapshots.append(snapshot)
        }
        return snapshots
    }

    /// A repository over the service, a database in memory and a cache that
    /// expires nothing, unless others are given.
    private func makeSUT(
        service: StubCountriesService,
        database: any DatabaseProvider = CountriesDatabase.makeProvider(storage: .memory),
        cache: StandardCache = StandardCache(policy: TTLPolicy(ttl: 600))
    ) -> StandardCountryRepository {
        let container = DIContainer.shared
        let store = SwiftDataCountriesStore()
        container.register(as: (any CountriesService).self, override: true) { service }
        container.register(as: (any DatabaseProvider).self, name: CountriesDatabase.name, override: true) { database }
        container.register(as: (any CountriesStore).self, override: true) { store }
        container.register(as: (any Cache).self, name: CountriesCacheName.snapshot, override: true) { cache }
        return StandardCountryRepository()
    }
}

/// A service that answers from a script, one answer per request; the last one
/// repeats. A search answers from the same script as a page.
actor StubCountriesService: CountriesService {
    private var answers: [Result<CountriesPage, any Error>]
    private var gates: [Int: Gate] = [:]
    /// The offset of every page that was asked for, in order.
    private(set) var offsets: [Int] = []
    private(set) var searchQueries: [String] = []

    /// Every answer is a whole list in one page, or a failure.
    init(_ answers: Result<[Country], any Error>...) {
        self.answers = answers.map { $0.map { CountriesPage(countries: $0, hasMore: false) } }
    }

    init(pages: [Result<CountriesPage, any Error>]) {
        answers = pages
    }

    /// Makes the request at the index, counted from zero over every page asked
    /// for, wait for the gate before it answers.
    func holdCall(at index: Int, with gate: Gate) {
        gates[index] = gate
    }

    func fetchCountriesPage(offset: Int) async throws -> CountriesPage {
        offsets.append(offset)
        let answer = answers.count > 1 ? answers.removeFirst() : answers.first
        if let gate = gates[offsets.count - 1] {
            await gate.wait()
        }
        return try answer?.get() ?? CountriesPage(countries: [], hasMore: false)
    }

    func searchCountries(named query: String) async throws -> [Country] {
        searchQueries.append(query)
        return try await fetchCountriesPage(offset: 0).countries
    }
}
