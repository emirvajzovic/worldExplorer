import CountriesDomain
import CountriesUI
import DI
import DITestSupport
import Logger
import Networking
import Testing
@testable import AppComposition

/// The app puts its parts together: after registration everything the first
/// screen needs can be resolved, and navigation starts at the country list.
@MainActor
@Suite(.freshContainer)
struct CompositionTests {
    @Test func registersTheNetworkAndTheFeature() {
        let container = DIContainer.shared
        DependencyContainer.register(in: container, configuration: AppConfiguration(configuredAPIKey: "rc_live_abc"))

        #expect(container.resolve((any NetworkProvider).self) is StandardNetworkProvider)
        #expect(container.isRegistered((any FetchCountriesUseCase).self))
        #expect(container.isRegistered((any FetchFavoritesUseCase).self))
        #expect(container.isRegistered((any ObserveConnectivityUseCase).self))
        #expect(!container.resolve(CountriesConfiguration.self).isDemoMode)
    }

    /// The feature's repositories, use cases and view models write to it.
    @Test func registersTheLogger() {
        let container = DIContainer.shared
        DependencyContainer.register(in: container, configuration: AppConfiguration(configuredAPIKey: "rc_live_abc"))

        #expect(container.resolve((any Logger).self) is StandardLogger)
    }

    @Test func withoutAKeyTheFeatureIsToldItRunsInDemoMode() {
        let container = DIContainer.shared
        DependencyContainer.register(in: container, configuration: AppConfiguration(configuredAPIKey: nil))

        #expect(container.resolve(CountriesConfiguration.self).isDemoMode)
    }

    @Test func navigationStartsAtTheCountryList() {
        let coordinator = AppCoordinator()

        #expect(coordinator.countries.root == .countryList)
        #expect(coordinator.countries.path.isEmpty)
    }
}
