/// Fetches the countries: the list the device holds first, when there is one,
/// then the network's, once for every page that arrives. A list that is still
/// valid is the whole answer, and the network is not asked — unless the refresh
/// is forced, which asks the network whatever the device holds.
///
/// The stream throws a ``CountriesError`` only when there is nothing to show —
/// no list on the device and no page from the network. Once a list was reported,
/// a failure of the network arrives as ``CountriesUpdate/refreshFailed(_:)``.
public protocol FetchCountriesUseCase: Sendable {
    /// - Parameter forcingRefresh: `true` asks the network even when the list
    ///   the device holds is still valid.
    func execute(forcingRefresh: Bool) -> AsyncThrowingStream<CountriesUpdate, any Error>
}

public extension FetchCountriesUseCase {
    /// The fetch that leaves a valid list alone.
    func execute() -> AsyncThrowingStream<CountriesUpdate, any Error> {
        execute(forcingRefresh: false)
    }
}
