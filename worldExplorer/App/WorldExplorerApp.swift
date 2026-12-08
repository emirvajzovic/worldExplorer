import AppComposition
import DI
import Foundation
import SwiftUI

@main
struct WorldExplorerApp: App {
    @State private var coordinator: AppCoordinator

    init() {
        DependencyContainer.register(
            in: .shared,
            configuration: AppConfiguration(infoDictionary: Bundle.main.infoDictionary)
        )
        _coordinator = State(initialValue: AppCoordinator())
    }

    var body: some Scene {
        WindowGroup {
            RootView(coordinator: coordinator)
        }
    }
}
