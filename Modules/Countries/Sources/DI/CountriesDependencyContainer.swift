import CountriesDomain
import DI

/// Registers everything the Countries feature provides.
public enum CountriesDependencyContainer {
    public static func register(in container: DIContainer, isDemoMode: Bool) {
        let configuration = CountriesConfiguration(isDemoMode: isDemoMode)
        container.register(as: CountriesConfiguration.self, override: true) { configuration }
    }
}
