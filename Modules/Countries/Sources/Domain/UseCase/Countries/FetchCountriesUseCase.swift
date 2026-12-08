/// Fetches the countries: the list the device holds first, when there is one,
/// then the network's, once for every page that arrives. A list that is still
/// valid is the whole answer, and the network is not asked.
///
/// The stream throws a ``CountriesError`` only when there is nothing to show —
/// no list on the device and no page from the network. Once a list was reported,
/// a failure of the network arrives as ``CountriesUpdate/refreshFailed(_:)``.
public protocol FetchCountriesUseCase: Sendable {
    func execute() -> AsyncThrowingStream<CountriesUpdate, any Error>
}
