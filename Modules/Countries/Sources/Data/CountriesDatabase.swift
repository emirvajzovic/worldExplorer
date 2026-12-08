import Database
import SwiftData

/// The feature's database: the saved list of countries.
public enum CountriesDatabase {
    /// The name under which the database is registered in the dependency container.
    public static let name = "countries.database"

    /// A database that holds the feature's models.
    public static func makeProvider(storage: DatabaseStorage = .disk(name: "Countries")) -> any DatabaseProvider {
        StandardDatabaseProvider(models: [CountryEntity.self, CountryListStampEntity.self], storage: storage)
    }
}
