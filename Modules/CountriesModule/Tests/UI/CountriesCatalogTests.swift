import Foundation
import Testing
@testable import CountriesUI

/// The String Catalog is a resource of the module, and its generated symbols
/// resolve against the module's bundle.
struct CountriesCatalogTests {
    @Test func titleComesFromTheModuleCatalog() {
        #expect(String(localized: .countriesTitle) == "Countries")
    }

    /// The words of the design, as the catalog holds them.
    @Test func theListsTextIsTheTextOfTheDesign() {
        #expect(String(localized: .filterAll) == "All countries")
        #expect(String(localized: .filterFavorites) == "Favorites")
        #expect(String(localized: .emptyCountriesTitle) == "No countries yet")
        #expect(String(localized: .emptyCountriesMessage) == "The server sent back an empty list. Try reloading.")
        #expect(String(localized: .actionReload) == "Reload")
        #expect(String(localized: .errorTitle) == "Can’t load countries")
        #expect(String(localized: .actionTryAgain) == "Try Again")
        #expect(String(localized: .bannerOfflineTitle) == "You’re offline")
        #expect(String(localized: .searchPrompt) == "Search countries")
        #expect(String(localized: .searchEmptyTitle) == "No Results")
        #expect(String(localized: .searchEmptyMessage) == "Check the spelling or try a new search.")
        #expect(String(localized: .searchInProgress) == "Searching")
    }

    @Test func theBannersSayThatTheListIsASavedOne() {
        #expect(String(localized: .bannerOfflineMessage)
            == "Showing saved countries. They refresh on their own when you reconnect.")
        #expect(String(localized: .bannerRefreshFailedTitle) == "Can’t refresh countries")
        #expect(String(localized: .bannerRefreshFailedMessage) == "Showing saved countries.")
    }
}
