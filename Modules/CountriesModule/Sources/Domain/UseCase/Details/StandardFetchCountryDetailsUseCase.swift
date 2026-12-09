import DI
import Logger

public final class StandardFetchCountryDetailsUseCase: FetchCountryDetailsUseCase, @unchecked Sendable {
    @Injected private var repository: any CountryRepository
    @Injected private var logger: any Logger

    public init() {}

    public func execute(code: String) -> AsyncThrowingStream<CountryDetailsUpdate, any Error> {
        logger.log(.debug, "Fetching the details of a country")
        return AsyncThrowingStream { continuation in
            let task = Task {
                let cached = await repository.cachedSnapshot()
                let saved = Self.byCode(cached?.snapshot.countries ?? [])
                // A valid list that holds the country is the answer; the
                // server is asked only for what the cache does not give.
                if let cached, cached.isValid, let country = saved[code] {
                    logger.log(.debug, "The valid list holds the country, the server is not asked")
                    continuation.yield(.valid(Self.details(of: country, in: saved)))
                    continuation.finish()
                    return
                }

                // Whether the country has been given: a failure after that is
                // reported next to it and does not take its place.
                var hasCountry = false
                if let country = saved[code] {
                    continuation.yield(.saved(Self.details(of: country, in: saved)))
                    hasCountry = true
                }

                do {
                    if let fresh = try await repository.fetchCountry(code: code) {
                        continuation.yield(.fresh(Self.details(of: fresh, in: saved)))
                    } else if !hasCountry {
                        logger.log(.debug, "Neither the list nor the server has the country")
                        throw CountriesError(reason: .notFound, detail: "codes.alpha_3/\(code)")
                    } else {
                        logger.log(.debug, "The server does not have the country the list holds")
                    }
                    continuation.finish()
                } catch is CancellationError {
                    logger.log(.debug, "The details were given up")
                    continuation.finish()
                } catch {
                    let failure = CountriesError(error)
                    logger.log(.debug, "The details could not be fetched: \(failure.reason)")
                    if !hasCountry {
                        continuation.finish(throwing: failure)
                    } else {
                        continuation.yield(.refreshFailed(failure))
                        continuation.finish()
                    }
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// The countries of the list the device holds, by code.
    private static func byCode(_ countries: [Country]) -> [String: Country] {
        Dictionary(countries.map { ($0.code, $0) }) { first, _ in first }
    }

    /// The country with the countries on its borders that the list holds.
    private static func details(of country: Country, in saved: [String: Country]) -> CountryDetails {
        CountryDetails(country: country, neighbors: country.borderCodes.compactMap { saved[$0] })
    }
}
