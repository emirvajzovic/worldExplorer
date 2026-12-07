import Foundation

@MainActor
public protocol Flow<RouteType>: AnyObject {
    /// The coordinator's route type — the shared navigation vocabulary.
    associatedtype RouteType: Route

    /// The flow's own route subtype. Foreign routes are unrepresentable in it,
    /// so the flow can never be asked about a screen it does not own.
    associatedtype FlowRoute: Hashable

    var onNavigate: ((RouteType) -> Void)? { get set }

    /// Pulls this flow's own route out of a coordinator route — the flow's
    /// case of the coordinator enum. Returns nil for every other case.
    func extract(from route: RouteType) -> FlowRoute?

    /// Builds the view model for one of the flow's own routes. Non-optional:
    /// ownership was already proven by `extract`, so there is no "not mine"
    /// answer here.
    func makeViewModel(for route: FlowRoute, activeRoutes: [RouteType]) -> AnyObject
}

public extension Flow {
    /// Framework dispatch helper: view model if this flow owns the route,
    /// nil otherwise. Keeps `FlowRoute` an implementation detail of the flow.
    func viewModelIfOwned(for route: RouteType, activeRoutes: [RouteType]) -> AnyObject? {
        guard let ownRoute = extract(from: route) else { return nil }
        return makeViewModel(for: ownRoute, activeRoutes: activeRoutes)
    }
}
