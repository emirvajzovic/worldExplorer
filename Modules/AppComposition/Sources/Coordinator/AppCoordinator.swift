import CountriesUI

/// Owns the navigation of the app's features. There is one: Countries.
@MainActor
public final class AppCoordinator {
    let countries = CountriesCoordinator()

    public init() {}
}
