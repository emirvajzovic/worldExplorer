import CountriesDomain
import Foundation

public actor StubCountryRepository: CountryRepository {
    /// The fetch time of every snapshot a successful refresh returns.
    public static let refreshDate = Date(timeIntervalSince1970: 1_800_000_000)

    private var cached: CountrySnapshot?
    private var cachedIsValid: Bool
    /// One refresh: the pages it gives, and the failure that ends it, if any.
    private struct Refresh {
        var pages: [[Country]]
        var failure: CountriesError?
    }

    private var refreshes: [Refresh] = []
    private var gate: Gate?
    private var pageGates: [Int: Gate] = [:]
    public private(set) var refreshCallCount = 0

    private var searchResults: [String: [Result<[Country], CountriesError>]] = [:]
    private var searchGates: [String: Gate] = [:]
    /// The text of every search, in the order they were asked.
    public private(set) var searchQueries: [String] = []

    private var countryResults: [String: [Result<Country?, CountriesError>]] = [:]
    private var countryGates: [String: Gate] = [:]
    /// The code of every country asked of the server, in the order they were asked.
    public private(set) var requestedCodes: [String] = []

    /// A list that is not valid is followed by a refresh; a valid one is not.
    public init(cached: CountrySnapshot? = nil, isValid: Bool = false) {
        self.cached = cached
        cachedIsValid = isValid
    }

    public func setCached(_ snapshot: CountrySnapshot?, isValid: Bool = false) {
        cached = snapshot
        cachedIsValid = isValid
    }

    /// The answers of `refreshSnapshot()`, each a list in one page or a
    /// failure, consumed in order; the last one repeats.
    public func setRefresh(_ results: Result<[Country], CountriesError>...) {
        refreshes = results.map { result in
            switch result {
            case let .success(countries): Refresh(pages: [countries])
            case let .failure(error): Refresh(pages: [], failure: error)
            }
        }
    }

    /// Makes every refresh give these pages, and then fail if a failure is given.
    public func setRefreshPages(_ pages: [[Country]], thenFailing failure: CountriesError? = nil) {
        refreshes = [Refresh(pages: pages, failure: failure)]
    }

    /// Makes every refresh wait for the gate before it answers.
    public func holdRefresh(with gate: Gate) {
        self.gate = gate
    }

    /// Makes every refresh wait for the gate before it gives the page at the
    /// index, counted from zero.
    public func holdRefreshPage(at index: Int, with gate: Gate) {
        pageGates[index] = gate
    }

    /// The answers of a search for the text, consumed in order; the last one
    /// repeats. A text that was never set finds nothing.
    public func setSearch(_ results: Result<[Country], CountriesError>..., for query: String) {
        searchResults[query] = results
    }

    /// Makes a search for the text wait for the gate before it answers.
    public func holdSearch(_ query: String, with gate: Gate) {
        searchGates[query] = gate
    }

    /// The answers of `fetchCountry(code:)` for the code, consumed in order;
    /// the last one repeats. A code that was never set is not on the server.
    public func setCountry(_ results: Result<Country?, CountriesError>..., for code: String) {
        countryResults[code] = results
    }

    /// Makes the server's answer about the code wait for the gate.
    public func holdCountry(_ code: String, with gate: Gate) {
        countryGates[code] = gate
    }

    public func cachedSnapshot() async -> CachedSnapshot? {
        cached.map { CachedSnapshot(snapshot: $0, isValid: cachedIsValid) }
    }

    public nonisolated func refreshSnapshot() -> AsyncThrowingStream<CountrySnapshot, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await self.refresh(into: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func refresh(into continuation: AsyncThrowingStream<CountrySnapshot, any Error>.Continuation) async throws {
        refreshCallCount += 1
        let refresh = refreshes.count > 1 ? refreshes.removeFirst() : refreshes.first
        if let gate {
            await gate.wait()
        }
        guard let refresh else {
            throw CountriesError(reason: .invalidResponse, detail: "StubCountryRepository: no refresh answer was set")
        }

        // As the real repository has it: a list that was complete stays so
        // while it is refreshed; otherwise only the last page of a refresh
        // that does not fail makes it complete.
        let wasComplete = cached?.isComplete ?? false
        var countries: [Country] = []
        for (index, page) in refresh.pages.enumerated() {
            if let gate = pageGates[index] {
                await gate.wait()
            }
            try Task.checkCancellation()

            countries += page
            let isLast = index == refresh.pages.count - 1 && refresh.failure == nil
            let snapshot = CountrySnapshot(
                fetchedAt: Self.refreshDate,
                countries: countries,
                isComplete: wasComplete || isLast
            )
            cached = snapshot
            continuation.yield(snapshot)
        }

        if let failure = refresh.failure {
            throw failure
        }
    }

    public func searchCountries(named query: String) async throws -> [Country] {
        searchQueries.append(query)
        let results = searchResults[query] ?? []
        let result = results.first
        if results.count > 1 {
            searchResults[query]?.removeFirst()
        }
        if let gate = searchGates[query] {
            await gate.wait()
        }

        return try result?.get() ?? []
    }

    public func fetchCountry(code: String) async throws -> Country? {
        requestedCodes.append(code)
        let results = countryResults[code] ?? []
        let result = results.first
        if results.count > 1 {
            countryResults[code]?.removeFirst()
        }
        if let gate = countryGates[code] {
            await gate.wait()
        }
        // As the network does: a request that was given up ends in cancellation.
        try Task.checkCancellation()

        return try result?.get() ?? nil
    }
}
