import MVVM

/// What the detail screen of a country asks of navigation.
enum CountryDetailViewModelEvent: ViewModelEvent, Equatable {
    case openCountry(code: String)
}
