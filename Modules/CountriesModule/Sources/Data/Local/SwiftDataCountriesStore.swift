import CountriesDomain
import Database
import DI
import Foundation
import SwiftData

/// The saved list in the database registered as ``CountriesDatabase/name``.
public final class SwiftDataCountriesStore: CountriesStore, @unchecked Sendable {
    @Injected(name: CountriesDatabase.name) private var database: any DatabaseProvider

    public init() {}

    public func savedSnapshot() async -> CountrySnapshot? {
        try? await database.read { context -> CountrySnapshot? in
            guard let stamp = try context.fetch(FetchDescriptor<CountryListStampEntity>()).first else { return nil }

            let inOrder = FetchDescriptor<CountryEntity>(sortBy: [SortDescriptor(\.sortIndex)])
            let countries = try context.fetch(inOrder).map { $0.toDomain() }
            return CountrySnapshot(fetchedAt: stamp.fetchedAt, countries: countries)
        }
    }

    public func save(_ snapshot: CountrySnapshot) async {
        _ = try? await database.write { context in
            var saved: [String: CountryEntity] = [:]
            for entity in try context.fetch(FetchDescriptor<CountryEntity>()) {
                saved[entity.code] = entity
            }

            for (index, country) in snapshot.countries.enumerated() {
                if let entity = saved.removeValue(forKey: country.code) {
                    // A row that is as it should be is left alone, so a save
                    // writes only what a page changed.
                    if entity.sortIndex != index || entity.toDomain() != country {
                        entity.update(from: country, sortIndex: index)
                    }
                } else {
                    context.insert(CountryEntity(country, sortIndex: index))
                }
            }
            // What is left is no longer in the list.
            for entity in saved.values {
                context.delete(entity)
            }

            if let stamp = try context.fetch(FetchDescriptor<CountryListStampEntity>()).first {
                stamp.fetchedAt = snapshot.fetchedAt
            } else {
                context.insert(CountryListStampEntity(fetchedAt: snapshot.fetchedAt))
            }
        }
    }
}
