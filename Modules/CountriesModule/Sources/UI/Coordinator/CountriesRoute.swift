import Coordinator

/// The screens of the Countries feature.
public enum CountriesRoute: Route {
    /// The list of all countries: the feature's first screen.
    case countryList
    /// One country, by its three-letter code.
    case countryDetail(code: String)

    public var presentation: PresentationStyle {
        switch self {
        case .countryList, .countryDetail:
            return .push
        }
    }
}
