import Coordinator
import SwiftUI

/// Builds the screen of each route, with the view model the coordinator keeps for it.
public struct CountriesViewFactory: ViewFactory {
    private let coordinator: CountriesCoordinator

    public init(coordinator: CountriesCoordinator) {
        self.coordinator = coordinator
    }

    @ViewBuilder
    public func view(for route: CountriesRoute) -> some View {
        switch route {
        case .countryList:
            if let viewModel = coordinator.viewModel(for: route, as: CountryListViewModel.self) {
                CountryListView(viewModel: viewModel)
            }
        case .countryDetail:
            if let viewModel = coordinator.viewModel(for: route, as: CountryDetailViewModel.self) {
                CountryDetailView(viewModel: viewModel)
            }
        }
    }
}
