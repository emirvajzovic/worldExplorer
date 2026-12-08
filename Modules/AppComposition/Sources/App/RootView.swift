import Coordinator
import CountriesUI
import StyleGuide
import SwiftUI

/// The app's window: the Countries feature, starting at the country list.
public struct RootView: View {
    let coordinator: AppCoordinator

    public init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    public var body: some View {
        CoordinatorView(
            coordinator.countries,
            factory: CountriesViewFactory(coordinator: coordinator.countries)
        )
        .tint(Palette.accent.color)
    }
}
