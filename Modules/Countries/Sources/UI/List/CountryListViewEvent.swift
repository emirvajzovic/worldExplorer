import MVVM

/// What a person does on the country list.
enum CountryListViewEvent: ViewEvent, Equatable {
    case onAppear
    case retry
    case filterSelected(CountryListFilter)
    case countrySelected(code: String)
    case searchQueryChanged(String)
}
