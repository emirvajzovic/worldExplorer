import MVVM

/// What the country list asks of navigation.
enum CountryListViewModelEvent: ViewModelEvent, Equatable {
    case openCountry(code: String)
}
