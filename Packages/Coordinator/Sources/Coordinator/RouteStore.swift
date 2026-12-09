import Foundation

/// Route-keyed storage for a flow's screen-scoped state (typically view models).
/// Entries live exactly as long as their route is on screen — the framework
/// evicts everything else on every navigation change. Flows never clean up by hand.
@MainActor
public final class RouteStore<R: Route> {
    private var storage: [R: AnyObject] = [:]

    public init() {}

    public subscript(route: R) -> AnyObject? {
        get { storage[route] }
        set { storage[route] = newValue }
    }

    public subscript<T: AnyObject>(route: R, as _: T.Type) -> T? {
        storage[route] as? T
    }

    public func contains(where predicate: (R) -> Bool) -> Bool {
        storage.keys.contains(where: predicate)
    }

    public func evict(keeping activeRoutes: [R]) {
        let active = Set(activeRoutes)
        storage = storage.filter { active.contains($0.key) }
    }

    public func removeAll() {
        storage.removeAll()
    }
}
