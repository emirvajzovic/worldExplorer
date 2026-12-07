import Foundation
import Testing
@testable import CountriesUI

/// The String Catalog is a resource of the module, and its generated symbols
/// resolve against the module's bundle.
struct CountriesCatalogTests {
    @Test func titleComesFromTheModuleCatalog() {
        #expect(String(localized: .countriesTitle) == "Countries")
    }
}
