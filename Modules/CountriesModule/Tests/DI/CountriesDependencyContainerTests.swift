import Cache
import CountriesData
import CountriesDI
import CountriesDomain
import Database
import DI
import DITestSupport
import Foundation
import Logger
import Networking
import Testing

@Suite(.freshContainer)
struct CountriesDependencyContainerTests {
    @Test(arguments: [true, false])
    func registersTheConfiguration(isDemoMode: Bool) {
        CountriesDependencyContainer.register(in: .shared, isDemoMode: isDemoMode)

        let configuration = DIContainer.shared.resolve(CountriesConfiguration.self)
        #expect(configuration == CountriesConfiguration(isDemoMode: isDemoMode))
    }

    @Test func registeringAgainReplacesTheConfiguration() {
        CountriesDependencyContainer.register(in: .shared, isDemoMode: false)
        CountriesDependencyContainer.register(in: .shared, isDemoMode: true)

        #expect(DIContainer.shared.resolve(CountriesConfiguration.self).isDemoMode)
    }

    @Test func registersTheUseCases() {
        let container = DIContainer.shared
        CountriesDependencyContainer.register(in: container, isDemoMode: false)

        #expect(container.resolve((any FetchCountriesUseCase).self) is StandardFetchCountriesUseCase)
        #expect(container.resolve((any ObserveConnectivityUseCase).self) is StandardObserveConnectivityUseCase)
        #expect(container.resolve((any SearchCountriesUseCase).self) is StandardSearchCountriesUseCase)
        #expect(container.resolve((any FetchFavoritesUseCase).self) is StandardFetchFavoritesUseCase)
        #expect(container.resolve((any AddToFavoritesUseCase).self) is StandardAddToFavoritesUseCase)
        #expect(container.resolve((any RemoveFromFavoritesUseCase).self) is StandardRemoveFromFavoritesUseCase)
        #expect(container.resolve((any FetchCountryDetailsUseCase).self) is StandardFetchCountryDetailsUseCase)
    }

    @Test func registersTheDataLayer() {
        let container = DIContainer.shared
        CountriesDependencyContainer.register(in: container, isDemoMode: false)

        #expect(container.resolve((any CountryRepository).self) is StandardCountryRepository)
        #expect(container.resolve((any FavoritesRepository).self) is StandardFavoritesRepository)
        #expect(container.resolve((any ConnectivityMonitoring).self) is NetworkPathConnectivityMonitor)
        #expect(container.isRegistered((any Cache).self, name: CountriesCacheName.snapshot))
        #expect(container.isRegistered((any DatabaseProvider).self, name: CountriesDatabase.name))
        #expect(container.isRegistered((any Cache).self, name: CountriesCacheName.favorites))
    }

    /// Everything the feature registers finds what it needs: with a logger and
    /// a network that answers one page, as the app provides them, the fetch use
    /// case delivers the country, and the next fetch is answered by that list,
    /// which is still valid.
    @Test func theRegisteredPartsWorkTogether() async throws {
        let container = DIContainer.shared
        CountriesDependencyContainer.register(in: container, isDemoMode: false)
        container.register(as: (any DatabaseProvider).self, name: CountriesDatabase.name, override: true) {
            CountriesDatabase.makeProvider(storage: .memory)
        }
        container.register(as: (any NetworkProvider).self, override: true) { OnePageNetworkProvider() }
        container.register(as: (any Logger).self, override: true) { StandardLogger(providers: []) }

        let first = try await updates(of: container.resolve((any FetchCountriesUseCase).self))
        let second = try await updates(of: container.resolve((any FetchCountriesUseCase).self))

        guard case let .fresh(snapshot)? = first.first, first.count == 1 else {
            Issue.record("Expected one fresh list, got \(first)")
            return
        }
        #expect(snapshot.countries.map(\.code) == ["CAN"])
        #expect(second == [.saved(snapshot)])
    }

    // MARK: - Helpers

    private func updates(of useCase: any FetchCountriesUseCase) async throws -> [CountriesUpdate] {
        var updates: [CountriesUpdate] = []
        for try await update in useCase.execute() {
            updates.append(update)
        }
        return updates
    }
}

private struct OnePageNetworkProvider: NetworkProvider {
    private static let page =
        #"{"data":{"objects":[{"names":{"common":"Canada"},"codes":{"alpha_2":"CA","alpha_3":"CAN"}}],"meta":{"more":false}}}"#

    func request<T: Decodable & Sendable>(_: any NetworkRequest) async throws -> T {
        try JSONDecoder().decode(T.self, from: Data(Self.page.utf8))
    }

    func request(_: any NetworkRequest) async throws {
        throw URLError(.unsupportedURL)
    }

    func get(url _: String, headers _: [String: String]?, queryParameters _: [String: String]?) async throws -> Data {
        throw URLError(.unsupportedURL)
    }
}
