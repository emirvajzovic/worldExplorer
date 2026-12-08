import MVVM

/// What a person does on the country list.
enum CountryListViewEvent: ViewEvent, Equatable {
    case onAppear
    /// Try Again or Reload was tapped, with this text in the search field.
    case retry(searchText: String)
    /// A chip was tapped: the `id` of its ``CountryListViewState/FilterOption``.
    case filterSelected(id: String)
    case countrySelected(code: String)
    case searchQueryChanged(String)
}
