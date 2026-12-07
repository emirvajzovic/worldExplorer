import Foundation

@MainActor
public protocol Coordinatable: AnyObject, Observable {
    associatedtype RouteType: Route

    var path: [RouteType] { get set }
    var sheet: RouteType? { get set }
    var fullScreenCover: RouteType? { get set }
    var root: RouteType { get }

    var flows: [any Flow<RouteType>] { get }
    var store: RouteStore<RouteType> { get }

    func handle(route: RouteType, from flow: any Flow<RouteType>)
}

// MARK: - Flow wiring

public extension Coordinatable {
    /// Wires every flow's navigation output to `handle(route:from:)`.
    /// Called automatically by the renderers — coordinators never wire flows by hand.
    func connectFlows() {
        for flow in flows {
            flow.onNavigate = { [weak self, weak flow] route in
                guard let self, let flow else { return }
                self.handle(route: route, from: flow)
            }
        }
    }
}

// MARK: - View model lifecycle

public extension Coordinatable {
    /// Returns the stored view model for a route, creating it through the
    /// owning flow on first access. Rendering reads state through this.
    func viewModel<T: AnyObject>(for route: RouteType, as _: T.Type) -> T? {
        materialize(route)
        return store[route, as: T.self]
    }

    /// Creates and stores the view model for a route if it does not exist yet.
    /// Ownership is structural: each flow extracts its own route subtype from
    /// the coordinator route, so exactly one flow can answer. The routes
    /// currently on screen are passed along so creation can depend on where
    /// the user is coming from.
    func materialize(_ route: RouteType) {
        guard store[route] == nil else { return }
        for flow in flows {
            if let viewModel = flow.viewModelIfOwned(for: route, activeRoutes: activeRoutes()) {
                store[route] = viewModel
                return
            }
        }
    }

    /// Evicts stored view models whose route left the screen. Called
    /// automatically by the renderers on every navigation change, including
    /// system back — nobody cleans up by hand.
    func syncStore() {
        store.evict(keeping: activeRoutes())
    }

    private func activeRoutes() -> [RouteType] {
        var routes = [root] + path
        if let sheet {
            routes.append(sheet)
        }
        if let fullScreenCover {
            routes.append(fullScreenCover)
        }
        return routes
    }
}

// MARK: - Navigation

public extension Coordinatable {
    func handle(_ action: NavigationAction<RouteType>) {
        switch action {
        case let .navigate(route):
            navigate(to: route)
        case let .present(route, style):
            present(route, as: style)
        case .pop:
            pop()
        case .popToRoot:
            popToRoot()
        case .dismiss:
            dismiss()
        }
    }

    func navigate(to route: RouteType) {
        present(route, as: route.presentation)
    }

    func present(_ route: RouteType, as style: PresentationStyle) {
        materialize(route)
        switch style {
        case .push:
            path.append(route)
        case .sheet:
            sheet = route
        case .fullScreenCover:
            fullScreenCover = route
        }
    }

    /// Replaces the whole stack at once (deep links). View models are created
    /// before the stack changes, so they can see where the user came from.
    func replaceStack(with routes: [RouteType]) {
        routes.forEach { materialize($0) }
        path = routes
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func popToRoot() {
        path.removeAll()
    }

    func dismiss() {
        sheet = nil
        fullScreenCover = nil
    }
}
