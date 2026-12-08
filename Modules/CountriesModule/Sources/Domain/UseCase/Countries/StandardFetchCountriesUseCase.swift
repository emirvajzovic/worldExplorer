import DI

public final class StandardFetchCountriesUseCase: FetchCountriesUseCase, @unchecked Sendable {
    @Injected private var repository: any CountryRepository

    public init() {}

    public func execute(forcingRefresh: Bool) -> AsyncThrowingStream<CountriesUpdate, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                // Whether a list has been given: a failure after that is reported
                // next to the list and does not take its place.
                var hasList = false
                if let cached = await repository.cachedSnapshot() {
                    continuation.yield(.saved(cached.snapshot))
                    // A valid list is the answer; the network is not asked,
                    // unless the refresh is forced.
                    if cached.isValid, !forcingRefresh {
                        continuation.finish()
                        return
                    }
                    hasList = true
                }

                do {
                    for try await fresh in repository.refreshSnapshot() {
                        continuation.yield(.fresh(fresh))
                        hasList = true
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch {
                    let failure = CountriesError(error)
                    if !hasList {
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
}
