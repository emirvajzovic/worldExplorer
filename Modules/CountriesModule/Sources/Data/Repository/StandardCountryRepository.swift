import Cache
import CountriesDomain
import Database
import DI
import Foundation
import Logger
import Networking
import SwiftData

/// The countries: the list on the server, the list saved in the database and
/// the one of them the cache holds.
///
/// The cache registered as ``CountriesCacheName/snapshot`` holds one list. A
/// complete answer of the network goes into it and is valid until the cache's
/// policy expires it; a refresh that runs, fails or is given up leaves it
/// there, and only the next complete answer replaces it. When the device is
/// offline and the cache holds no valid list, the database's list goes into
/// it, and is not valid: the network is asked again at the next chance.
/// When the cache gives nothing, the database's list is what there is to show.
/// A country fetched on its own takes the place of its record in the cached
/// list; the database keeps the record of the list's last refresh.
///
/// The repository asks the network and the database itself: its requests are
/// ``CountriesAPI``, its saved rows ``CountryEntity`` and ``CountryListStampEntity``.
public actor StandardCountryRepository: CountryRepository {
    static let cacheKey = "snapshot"

    @Injected
    private var network: any NetworkProvider
    
    @Injected(name: CountriesDatabase.name)
    private var database: any DatabaseProvider
    
    @Injected(name: CountriesCacheName.snapshot)
    private var cache: any Cache

    @Injected
    private var logger: any Logger

    /// The saved list as this repository last read or wrote it, so the
    /// database is not read again for what is already at hand. Nothing else
    /// writes the list.
    private var saved: CountrySnapshot?

    /// The refreshes started so far. A country fetched while a refresh starts
    /// is not put into the cached list: the refresh replaces that list.
    private var refreshCount = 0

    public init() {}

    public func cachedSnapshot() async -> CachedSnapshot? {
        if let cached: CachedCountries = await cache.value(forKey: Self.cacheKey) {
            logger.log(.debug, "The cache holds \(cached.snapshot.countries.count) countries from the \(cached.source)")
            return CachedSnapshot(snapshot: cached.snapshot, isValid: cached.source == .network)
        }
        guard let saved = await savedSnapshot() else {
            logger.log(.debug, "No list in the cache or the database")
            return nil
        }
        logger.log(.debug, "The database holds \(saved.countries.count) countries")
        return CachedSnapshot(snapshot: saved, isValid: false)
    }

    private func savedSnapshot() async -> CountrySnapshot? {
        if let saved { return saved }
        saved = await readSnapshot()
        return saved
    }

    private func save(_ snapshot: CountrySnapshot) async {
        await write(snapshot)
        saved = snapshot
    }

    public nonisolated func refreshSnapshot() -> AsyncThrowingStream<CountrySnapshot, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await self.sync(into: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Merges the server's pages into the saved list, saving after each one.
    ///
    /// Until the last page the list keeps the countries saved before, so a sync
    /// that stops partway never leaves less than there was. It also keeps the
    /// time of the earlier fetch, since most of it is still from then. A list
    /// started from nothing is not complete until its last page; one that was
    /// complete stays so.
    ///
    /// Each page starts after the records the server has sent so far. A page
    /// that brings nothing new while the server says there is more fails the
    /// sync: see `checkForNewCountries(in:at:after:)`.
    ///
    /// The cache keeps the list it holds until the last page replaces it with
    /// the whole list, so a refresh that fails or is given up leaves a valid
    /// list where it was. When the device turns out to be offline and the
    /// cache holds no valid list, what the database holds goes into it.
    private func sync(into continuation: AsyncThrowingStream<CountrySnapshot, any Error>.Continuation) async throws {
        logger.log(.debug, "Refreshing the list from the network")
        let saved = await savedSnapshot()
        var latest = saved
        refreshCount += 1

        do {
            var countries = saved?.countries ?? []
            // Where each country stands in the list, by its code.
            var indices: [String: Int] = [:]
            for (index, country) in countries.enumerated() {
                indices[country.code] = index
            }
            var fetchedCodes: Set<String> = []
            var offset = 0
            var hasMore = true

            while hasMore {
                let page = try await fetchCountriesPage(offset: offset)
                try Task.checkCancellation()
                logger.log(.debug, "Fetched \(page.countries.count) countries at offset \(offset)")
                try checkForNewCountries(in: page, at: offset, after: fetchedCodes)

                for country in page.countries {
                    fetchedCodes.insert(country.code)
                    if let index = indices[country.code] {
                        countries[index] = country
                    } else {
                        indices[country.code] = countries.count
                        countries.append(country)
                    }
                }
                offset += page.receivedCount
                hasMore = page.hasMore

                let fetchedAt: Date
                if hasMore {
                    fetchedAt = saved?.fetchedAt ?? Date()
                } else {
                    countries.removeAll { !fetchedCodes.contains($0.code) }
                    fetchedAt = Date()
                }

                let snapshot = CountrySnapshot(
                    fetchedAt: fetchedAt,
                    countries: countries,
                    isComplete: !hasMore || saved?.isComplete == true
                )
                await save(snapshot)
                latest = snapshot
                if !hasMore {
                    await cache.insert(CachedCountries(snapshot: snapshot, source: .network), forKey: Self.cacheKey)
                    logger.log(.debug, "Refresh complete: \(countries.count) countries")
                }
                continuation.yield(snapshot)
            }
        } catch let error as CountriesError where error.reason == .offline {
            logger.log(.debug, "Refresh stopped: the device is offline")
            let keepsValidList = await holdsValidList()
            if let latest, !keepsValidList {
                await cache.insert(CachedCountries(snapshot: latest, source: .database), forKey: Self.cacheKey)
            }
            throw error
        }
    }

    public func searchCountries(named query: String) async throws -> [Country] {
        var countries: [Country] = []
        var foundCodes: Set<String> = []
        var offset = 0
        var hasMore = true

        while hasMore {
            let page = try await fetchPage(.searchCountries(query: query, offset: offset))
            try checkForNewCountries(in: page, at: offset, after: foundCodes)

            countries += page.countries
            foundCodes.formUnion(page.countries.map(\.code))
            offset += page.receivedCount
            hasMore = page.hasMore
        }

        logger.log(.debug, "Search found \(countries.count) countries")
        return countries
    }

    public func fetchCountry(code: String) async throws -> Country? {
        let refreshes = refreshCount
        // A code the server does not know is an empty page, not a failure.
        guard let country = try await fetchPage(.countryDetails(code: code)).countries.first else {
            logger.log(.debug, "The server has no country with the code")
            return nil
        }
        logger.log(.debug, "Fetched the country")
        await putInCachedList(country, unlessRefreshedSince: refreshes)
        return country
    }
}

// MARK: - Cache

private extension StandardCountryRepository {
    /// The cache holds a complete answer of the network that has not expired.
    func holdsValidList() async -> Bool {
        let cached: CachedCountries? = await cache.value(forKey: Self.cacheKey)
        return cached?.source == .network
    }

    /// Puts the server's newer record of a country in place of the one the
    /// cached list holds, and puts the list back otherwise as it was: the same
    /// order, time and source, complete or not as it was. The cache's policy
    /// counts the list's time again from then.
    ///
    /// Nothing changes when the cache holds no list, when the list does not
    /// have the country or already holds this record, or when a refresh
    /// started after `refreshes` were counted.
    func putInCachedList(_ country: Country, unlessRefreshedSince refreshes: Int) async {
        guard let cached: CachedCountries = await cache.value(forKey: Self.cacheKey),
              refreshes == refreshCount,
              let index = cached.snapshot.countries.firstIndex(where: { $0.code == country.code }),
              cached.snapshot.countries[index] != country
        else { return }

        var countries = cached.snapshot.countries
        countries[index] = country
        let snapshot = CountrySnapshot(
            fetchedAt: cached.snapshot.fetchedAt,
            countries: countries,
            isComplete: cached.snapshot.isComplete
        )
        await cache.insert(CachedCountries(snapshot: snapshot, source: cached.source), forKey: Self.cacheKey)
        logger.log(.debug, "Put the fetched country in the cached list")
    }
}

// MARK: - Network

private extension StandardCountryRepository {
    /// The page of the server's list that starts after `offset` countries.
    ///
    /// - Throws: ``CountriesError``, or `CancellationError` when the task was cancelled.
    func fetchCountriesPage(offset: Int) async throws -> CountriesPage {
        try await fetchPage(.fetchCountries(offset: offset))
    }

    /// Fails when the server says it has more and the page holds no country
    /// that the pages before it did not: asking on would never end, and
    /// stopping there would pass a part of the list off as the whole.
    ///
    /// - Throws: ``CountriesError`` with the reason `invalidResponse`.
    func checkForNewCountries(in page: CountriesPage, at offset: Int, after fetchedCodes: Set<String>) throws {
        guard page.hasMore, !page.countries.contains(where: { !fetchedCodes.contains($0.code) }) else { return }

        logger.log(.debug, "The page at offset \(offset) brings no new country although the server has more")
        throw CountriesError(reason: .invalidResponse, detail: "The page at offset \(offset) repeats earlier pages")
    }

    /// One page of a request that answers with countries.
    func fetchPage(_ request: CountriesAPI) async throws -> CountriesPage {
        do {
            let page: CountryPageDTO = try await network.request(request)
            return page.toPage()
        } catch {
            let failure = CountriesErrorMapper.map(error)
            logger.log(.debug, "The request ended with \(failure)")
            throw failure
        }
    }
}

// MARK: - Database

private extension StandardCountryRepository {
    /// The list in the database; nil when nothing was saved, or it cannot be read.
    func readSnapshot() async -> CountrySnapshot? {
        try? await database.read { context -> CountrySnapshot? in
            guard let stamp = try context.fetch(FetchDescriptor<CountryListStampEntity>()).first else { return nil }

            let inOrder = FetchDescriptor<CountryEntity>(sortBy: [SortDescriptor(\.sortIndex)])
            let countries = try context.fetch(inOrder).map { $0.toDomain() }
            return CountrySnapshot(
                fetchedAt: stamp.fetchedAt,
                countries: countries,
                isComplete: stamp.isComplete ?? true
            )
        }
    }

    /// Makes the list in the database this one: its countries in its order, its
    /// time, and whether it is complete. A list that cannot be written is not
    /// saved; what was saved before stays.
    func write(_ snapshot: CountrySnapshot) async {
        _ = try? await database.write { context in
            var rows: [String: CountryEntity] = [:]
            for entity in try context.fetch(FetchDescriptor<CountryEntity>()) {
                rows[entity.code] = entity
            }

            for (index, country) in snapshot.countries.enumerated() {
                if let entity = rows.removeValue(forKey: country.code) {
                    // A row that is as it should be is left alone, so a save
                    // writes only what a page changed.
                    if entity.sortIndex != index || entity.toDomain() != country {
                        entity.update(from: country, sortIndex: index)
                    }
                } else {
                    context.insert(CountryEntity(country, sortIndex: index))
                }
            }
            // What is left is no longer in the list.
            for entity in rows.values {
                context.delete(entity)
            }

            if let stamp = try context.fetch(FetchDescriptor<CountryListStampEntity>()).first {
                stamp.fetchedAt = snapshot.fetchedAt
                stamp.isComplete = snapshot.isComplete
            } else {
                context.insert(CountryListStampEntity(fetchedAt: snapshot.fetchedAt, isComplete: snapshot.isComplete))
            }
        }
    }
}
