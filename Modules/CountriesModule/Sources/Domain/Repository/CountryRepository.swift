public protocol CountryRepository: Sendable {
    /// The list the device holds; nil when there is none. It is valid while it
    /// is a complete answer of the network that has not expired; otherwise it
    /// is the list saved on the device, to show until the network answers.
    func cachedSnapshot() async -> CachedSnapshot?
    /// Fetches the list from the network page by page. Each page is merged into
    /// the saved list and saved, and the stream gives the list as it then stands;
    /// it ends after the last page, and the list is valid from then on. A valid
    /// list stays the cached one until then, also when the refresh fails or
    /// is given up.
    /// Countries the server no longer has leave the saved list with the last page.
    /// A list started from nothing is not complete until the last page; one
    /// that was complete stays so.
    /// Fails with a ``CountriesError``, or `CancellationError`. A page that
    /// brings no new country while the server says it has more is such a
    /// failure, with the reason `invalidResponse`.
    func refreshSnapshot() -> AsyncThrowingStream<CountrySnapshot, any Error>
    /// The server's countries whose name contains the text. Nothing is saved.
    /// Throws a ``CountriesError``, or `CancellationError`; a page that brings
    /// no new country while the server says it has more is an `invalidResponse`.
    func searchCountries(named query: String) async throws -> [Country]
    /// The server's record of the country with the code; nil when the server
    /// has none. When the list the cache holds has the country, the record
    /// takes its place there; the list saved on the device is not changed.
    /// Throws a ``CountriesError``, or `CancellationError`.
    func fetchCountry(code: String) async throws -> Country?
}
