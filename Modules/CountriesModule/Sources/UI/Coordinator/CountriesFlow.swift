import Combine
import Coordinator

/// Builds the view models of the feature's screens, and turns what they ask of
/// navigation into routes.
@MainActor
final class CountriesFlow: Flow {
    enum FlowRoute: Hashable {
        case list
        case detail(code: String)
    }

    var onNavigate: ((CountriesRoute) -> Void)?

    /// The subscription to each route's view model. Building a route's view
    /// model again — the route left the stack and came back — replaces the
    /// subscription to the one before.
    private var subscriptions: [FlowRoute: AnyCancellable] = [:]

    func extract(from route: CountriesRoute) -> FlowRoute? {
        switch route {
        case .countryList:
            return .list
        case let .countryDetail(code):
            return .detail(code: code)
        }
    }

    func makeViewModel(for route: FlowRoute, activeRoutes _: [CountriesRoute]) -> AnyObject {
        switch route {
        case .list:
            let viewModel = CountryListViewModel()
            subscriptions[route] = viewModel.eventPublisher
                .sink { [weak self] event in
                    switch event {
                    case let .openCountry(code):
                        self?.onNavigate?(.countryDetail(code: code))
                    }
                }
            return viewModel
        case let .detail(code):
            let viewModel = CountryDetailViewModel(code: code)
            subscriptions[route] = viewModel.eventPublisher
                .sink { [weak self] event in
                    switch event {
                    case let .openCountry(code):
                        self?.onNavigate?(.countryDetail(code: code))
                    }
                }
            return viewModel
        }
    }
}
