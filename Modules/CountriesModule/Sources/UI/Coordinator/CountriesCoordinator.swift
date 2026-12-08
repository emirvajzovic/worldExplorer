import Coordinator
import Observation

/// Navigation inside the Countries feature. It starts at the country list.
@MainActor
@Observable
public final class CountriesCoordinator: Coordinatable {
    public var path: [CountriesRoute] = []
    public var sheet: CountriesRoute?
    public var fullScreenCover: CountriesRoute?

    public let root: CountriesRoute = .countryList
    public let flows: [any Flow<CountriesRoute>]
    public let store = RouteStore<CountriesRoute>()

    public init() {
        flows = [CountriesFlow()]
    }

    public func handle(route: CountriesRoute, from _: any Flow<CountriesRoute>) {
        navigate(to: route)
    }
}
