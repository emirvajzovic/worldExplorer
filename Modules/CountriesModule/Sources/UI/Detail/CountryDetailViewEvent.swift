import MVVM

/// What a person does on the detail screen of a country.
enum CountryDetailViewEvent: ViewEvent, Equatable {
    case onAppear
    /// Try Again was tapped.
    case retry
    /// The star in the navigation bar was tapped.
    case favoriteToggled
    case borderSelected(code: String)
}
