import DI
import Foundation

public final class StandardSearchCountriesUseCase: SearchCountriesUseCase, @unchecked Sendable {
    @Injected private var repository: any CountryRepository

    public init() {}

    public func execute(named query: String) async throws -> [Country] {
        let name = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return [] }

        return try await repository.searchCountries(named: name)
    }
}
