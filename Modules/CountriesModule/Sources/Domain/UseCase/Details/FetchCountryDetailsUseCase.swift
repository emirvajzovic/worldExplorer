/// Fetches a country's details. When the valid list in the cache holds the
/// country, that is the answer and the server is not asked. Otherwise the
/// country as the list the device holds has it comes first, when the list
/// holds it, then as the server has it now. The countries on its borders are
/// the ones the list holds, whichever answer they come with.
///
/// The stream throws a ``CountriesError`` only when there is nothing to show —
/// the list does not hold the country and the server did not give it. Once
/// the country was reported, a failure of the server arrives as
/// ``CountryDetailsUpdate/refreshFailed(_:)``.
public protocol FetchCountryDetailsUseCase: Sendable {
    /// - Parameter code: the country's three-letter code.
    func execute(code: String) -> AsyncThrowingStream<CountryDetailsUpdate, any Error>
}
