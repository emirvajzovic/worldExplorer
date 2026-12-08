import CountriesDI
import DI
import Networking

/// Registers what the app provides and what its features provide.
public enum DependencyContainer {
    public static func register(in container: DIContainer, configuration: AppConfiguration) {
        // Every request of the app goes to the API and carries its key.
        container.register(as: (any NetworkProvider).self, override: true) {
            StandardNetworkProvider(
                baseURL: AppConfiguration.apiBaseURL,
                interceptor: APIKeyInterceptor(apiKey: configuration.apiKey)
            )
        }

        CountriesDependencyContainer.register(in: container, isDemoMode: configuration.isDemoMode)
    }
}
