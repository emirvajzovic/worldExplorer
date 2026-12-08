import DI
import Foundation
import Logger

public final class StandardSearchCountriesUseCase: SearchCountriesUseCase, @unchecked Sendable {
    @Injected private var repository: any CountryRepository
    @Injected private var logger: any Logger

    public init() {}

    public func execute(named query: String) async throws -> [Country] {
        let name = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            logger.log(.debug, "The text is blank, nothing is searched for")
            return []
        }

        logger.log(.debug, "Searching the countries")
        return try await repository.searchCountries(named: name)
    }
}
