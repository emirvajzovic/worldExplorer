/// One step of fetching a country's details.
public enum CountryDetailsUpdate: Equatable, Sendable {
    /// The country as the valid list in the cache has it. It is the whole
    /// answer: the server is not asked.
    case valid(CountryDetails)
    /// The country as the list the device holds has it, while that list is
    /// not valid. The server's answer follows.
    case saved(CountryDetails)
    /// The country as the server has it now.
    case fresh(CountryDetails)
    /// The server could not be reached or did not answer properly; the
    /// country that was reported is all there is.
    case refreshFailed(CountriesError)
}
