import SwiftUI

public struct CoordinatorView<C: Coordinatable, F: ViewFactory>: View
    where C.RouteType == F.RouteType
{
    @Bindable private var coordinator: C
    private let factory: F

    @MainActor
    public init(_ coordinator: C, factory: F) {
        self.coordinator = coordinator
        self.factory = factory
        coordinator.connectFlows()
    }

    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            factory.view(for: coordinator.root)
                .navigationDestination(for: C.RouteType.self) { route in
                    factory.view(for: route)
                }
        }
        .sheet(item: $coordinator.sheet) { route in
            factory.view(for: route)
        }
        .fullScreenCover(item: $coordinator.fullScreenCover) { route in
            factory.view(for: route)
        }
        .onChange(of: coordinator.path) { coordinator.syncStore() }
        .onChange(of: coordinator.sheet) { coordinator.syncStore() }
        .onChange(of: coordinator.fullScreenCover) { coordinator.syncStore() }
    }
}
