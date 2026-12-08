import CountriesDI
import DI
import Logger
import Networking

/// Registers what the app provides and what its features provide.
public enum DependencyContainer {
    public static func register(in container: DIContainer, configuration: AppConfiguration) {
        // One logger for the whole app, writing to the console.
        container.register(as: (any Logger).self, override: true) {
            StandardLogger(providers: [ConsoleLogProvider()])
        }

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
