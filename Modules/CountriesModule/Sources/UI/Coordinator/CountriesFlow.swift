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

    /// What the flow keeps to hear a view model: the subscription to its
    /// events, and the view model itself, which the flow does not keep alive.
    struct Subscription {
        weak var viewModel: AnyObject?
        let cancellable: AnyCancellable
    }

    /// The subscription to each route's view model. The coordinator lets a
    /// view model go when its route leaves the stack; the subscription to it
    /// goes when the next view model is built. Building a route's view model
    /// again replaces the subscription to the one before.
    private(set) var subscriptions: [FlowRoute: Subscription] = [:]

    func extract(from route: CountriesRoute) -> FlowRoute? {
        switch route {
        case .countryList:
            return .list
        case let .countryDetail(code):
            return .detail(code: code)
        }
    }

    func makeViewModel(for route: FlowRoute, activeRoutes _: [CountriesRoute]) -> AnyObject {
        // A subscription keeps its view model's publisher alive, so the ones
        // whose view model is gone are let go here.
        subscriptions = subscriptions.filter { $0.value.viewModel != nil }

        switch route {
        case .list:
            let viewModel = CountryListViewModel()
            let events = viewModel.eventPublisher
                .sink { [weak self] event in
                    switch event {
                    case let .openCountry(code):
                        self?.onNavigate?(.countryDetail(code: code))
                    }
                }
            subscriptions[route] = Subscription(viewModel: viewModel, cancellable: events)
            return viewModel
        case let .detail(code):
            let viewModel = CountryDetailViewModel(code: code)
            let events = viewModel.eventPublisher
                .sink { [weak self] event in
                    switch event {
                    case let .openCountry(code):
                        self?.onNavigate?(.countryDetail(code: code))
                    }
                }
            subscriptions[route] = Subscription(viewModel: viewModel, cancellable: events)
            return viewModel
        }
    }
}
