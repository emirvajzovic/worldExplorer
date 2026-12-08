import CountriesDI
import DI
import Networking

/// Registers what the app provides and what its features provide.
public enum DependencyContainer {
    public static func register(in container: DIContainer, configuration: AppConfiguration) {
        // Every request of the app carries the API key.
        container.register(as: (any NetworkProvider).self, override: true) {
            StandardNetworkProvider(baseURL: nil, interceptor: APIKeyInterceptor(apiKey: configuration.apiKey))
        }

        CountriesDependencyContainer.register(in: container, isDemoMode: configuration.isDemoMode)
    }
}
