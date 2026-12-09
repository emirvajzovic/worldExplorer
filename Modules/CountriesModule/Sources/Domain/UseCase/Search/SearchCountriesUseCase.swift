/// Searches the server's countries by name.
///
/// Text that is blank is not a search: it finds nothing and the server is not asked.
///
/// The list the device holds is not searched here: whoever shows the list
/// filters it with ``Country/nameContains(_:)``, with or without a connection.
public protocol SearchCountriesUseCase: Sendable {
    /// - Throws: ``CountriesError``, or `CancellationError` when the task was cancelled.
    func execute(named query: String) async throws -> [Country]
}
