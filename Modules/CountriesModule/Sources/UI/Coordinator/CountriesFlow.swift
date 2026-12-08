import Coordinator

/// Builds the view models of the feature's screens.
@MainActor
final class CountriesFlow: Flow {
    enum FlowRoute: Hashable {
        case list
    }

    var onNavigate: ((CountriesRoute) -> Void)?

    func extract(from route: CountriesRoute) -> FlowRoute? {
        switch route {
        case .countryList:
            return .list
        }
    }

    func makeViewModel(for route: FlowRoute, activeRoutes _: [CountriesRoute]) -> AnyObject {
        switch route {
        case .list:
            return CountryListViewModel()
        }
    }
}
