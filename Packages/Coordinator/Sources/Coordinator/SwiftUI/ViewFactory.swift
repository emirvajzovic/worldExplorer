import SwiftUI

@MainActor
public protocol ViewFactory {
    associatedtype RouteType: Route
    associatedtype Body: View

    @ViewBuilder func view(for route: RouteType) -> Body
}
