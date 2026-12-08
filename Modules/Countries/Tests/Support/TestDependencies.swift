import CountriesDomain
import DI

/// Registers the given stubs and the real use cases over them in the current
/// container. Call it inside a test of a `@Suite(.freshContainer)`, before
/// creating the subject.
public enum TestDependencies {
    public static func register(
        repository: StubCountryRepository = StubCountryRepository(),
        favorites: StubFavoritesRepository = StubFavoritesRepository(),
        connectivity: StubConnectivityMonitor = StubConnectivityMonitor(),
        configuration: CountriesConfiguration = .testing
    ) {
        let container = DIContainer.shared
        container.register(as: (any CountryRepository).self, override: true) { repository }
        container.register(as: (any FavoritesRepository).self, override: true) { favorites }
        container.register(as: (any ConnectivityMonitoring).self, override: true) { connectivity }
        container.register(as: CountriesConfiguration.self, override: true) { configuration }

        let fetchCountries = StandardFetchCountriesUseCase()
        let searchCountries = StandardSearchCountriesUseCase()
        let fetchFavorites = StandardFetchFavoritesUseCase()
        let observeReconnection = StandardObserveReconnectionUseCase()
        container.register(as: (any FetchCountriesUseCase).self, override: true) { fetchCountries }
        container.register(as: (any SearchCountriesUseCase).self, override: true) { searchCountries }
        container.register(as: (any FetchFavoritesUseCase).self, override: true) { fetchFavorites }
        container.register(as: (any ObserveReconnectionUseCase).self, override: true) { observeReconnection }
    }
}
