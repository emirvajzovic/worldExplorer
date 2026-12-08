import Cache
import CountriesData
import CountriesDomain
import Database
import DI
import Foundation

/// Registers everything the Countries feature provides.
///
/// The feature expects one thing from outside: a `NetworkProvider` that
/// already carries the API key.
public enum CountriesDependencyContainer {
    public static func register(in container: DIContainer, isDemoMode: Bool) {
        let configuration = CountriesConfiguration(isDemoMode: isDemoMode)
        container.register(as: CountriesConfiguration.self, override: true) { configuration }

        registerData(in: container, configuration: configuration)
        registerUseCases(in: container)
    }

    // MARK: - Data

    private static func registerData(in container: DIContainer, configuration: CountriesConfiguration) {
        // The list in use lives in memory and expires; the database keeps it
        // across launches.
        let listValidity = TimeInterval(configuration.listValidity.components.seconds)
        container.register(as: (any Cache).self, name: CountriesCacheName.snapshot, override: true) {
            StandardCache(storage: MemoryStorage(), policy: TTLPolicy(ttl: listValidity))
        }
        container.register(as: (any DatabaseProvider).self, name: CountriesDatabase.name, override: true) {
            CountriesDatabase.makeProvider()
        }
        // The favorites cannot be fetched again, so they live with the documents.
        container.register(as: (any Cache).self, name: CountriesCacheName.favorites, override: true) {
            StandardCache(storage: FileStorage(directory: "favorites", storageDirectory: .document))
        }

        container.register(as: (any CountriesService).self, override: true) { RESTCountriesService() }
        container.register(as: (any CountriesStore).self, override: true) { SwiftDataCountriesStore() }
        container.register(as: (any CountryRepository).self, override: true) { StandardCountryRepository() }
        container.register(as: (any FavoritesRepository).self, override: true) { StandardFavoritesRepository() }
        container.register(as: (any ConnectivityMonitoring).self, override: true) { NetworkPathConnectivityMonitor() }
    }

    // MARK: - Use cases

    private static func registerUseCases(in container: DIContainer) {
        container.register(as: (any FetchCountriesUseCase).self, override: true) { StandardFetchCountriesUseCase() }
        container.register(as: (any ObserveReconnectionUseCase).self, override: true) {
            StandardObserveReconnectionUseCase()
        }
        container.register(as: (any SearchCountriesUseCase).self, override: true) { StandardSearchCountriesUseCase() }
        container.register(as: (any FetchFavoritesUseCase).self, override: true) { StandardFetchFavoritesUseCase() }
    }
}
