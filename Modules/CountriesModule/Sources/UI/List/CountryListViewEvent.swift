import MVVM

/// What a person does on the country list.
enum CountryListViewEvent: ViewEvent, Equatable {
    case onAppear
    /// Try Again or Reload was tapped.
    case retry
    /// The list was pulled down.
    case refresh
    /// A chip was tapped: the `id` of its ``CountryListViewState/FilterOption``.
    case filterSelected(id: String)
    case countrySelected(code: String)
    case searchQueryChanged(String)
}
