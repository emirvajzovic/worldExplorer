import CountriesDomain
import DI
import Logger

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
        registerLogger()

        let fetchCountries = StandardFetchCountriesUseCase()
        let searchCountries = StandardSearchCountriesUseCase()
        let fetchFavorites = StandardFetchFavoritesUseCase()
        let observeConnectivity = StandardObserveConnectivityUseCase()
        let fetchCountryDetails = StandardFetchCountryDetailsUseCase()
        let addToFavorites = StandardAddToFavoritesUseCase()
        let removeFromFavorites = StandardRemoveFromFavoritesUseCase()
        container.register(as: (any FetchCountriesUseCase).self, override: true) { fetchCountries }
        container.register(as: (any SearchCountriesUseCase).self, override: true) { searchCountries }
        container.register(as: (any FetchFavoritesUseCase).self, override: true) { fetchFavorites }
        container.register(as: (any ObserveConnectivityUseCase).self, override: true) { observeConnectivity }
        container.register(as: (any FetchCountryDetailsUseCase).self, override: true) { fetchCountryDetails }
        container.register(as: (any AddToFavoritesUseCase).self, override: true) { addToFavorites }
        container.register(as: (any RemoveFromFavoritesUseCase).self, override: true) { removeFromFavorites }
    }

    /// Registers the logger everything in the feature writes to. Without a
    /// provider what is logged goes nowhere; give an `InMemoryLogProvider` to
    /// read it.
    public static func registerLogger(providers: [any LogProvider] = []) {
        DIContainer.shared.register(as: (any Logger).self, override: true) {
            StandardLogger(providers: providers)
        }
    }
}
