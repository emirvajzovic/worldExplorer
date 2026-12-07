import UIKit

@MainActor
public protocol ViewControllerFactory {
    associatedtype RouteType: Route

    func viewController(for route: RouteType) -> UIViewController
}
