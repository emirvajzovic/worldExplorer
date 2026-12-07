import Foundation

public protocol Route: Hashable, Identifiable {
    var presentation: PresentationStyle { get }
}

public extension Route {
    var id: Self {
        self
    }
}
