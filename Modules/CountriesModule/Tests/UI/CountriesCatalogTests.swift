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

    @Test func theBannerOfAListThatIsNotCompleteSaysThatCountriesAreMissing() {
        #expect(String(localized: .bannerIncompleteTitle) == "Can’t load all countries")
        #expect(String(localized: .bannerIncompleteMessage) == "Showing the ones loaded so far.")
    }

    /// The words of the detail screen's design, as the catalog holds them.
    @Test func theDetailsTextIsTheTextOfTheDesign() {
        #expect(String(localized: .detailPopulation) == "Population")
        #expect(String(localized: .detailCapitalsLabel(capitals: 1)) == "Capital")
        #expect(String(localized: .detailCapitalsLabel(capitals: 2)) == "Capitals")
        #expect(String(localized: .detailRegion) == "Region")
        #expect(String(localized: .detailSubregion) == "Subregion")
        #expect(String(localized: .detailCurrenciesTitle(currencies: 1)) == "Currency")
        #expect(String(localized: .detailCurrenciesTitle(currencies: 2)) == "Currencies")
        #expect(String(localized: .detailLanguagesTitle(languages: 1)) == "Language")
        #expect(String(localized: .detailLanguagesTitle(languages: 4)) == "Languages")
        #expect(String(localized: .detailBordersTitle(9)) == "Bordering Countries · 9")
        #expect(String(localized: .detailNoBorders) == "No land borders")
        #expect(String(localized: .detailNotAvailable) == "Not available")
    }

    /// The star's label names what a tap does.
    @Test func theStarSaysWhatATapDoes() {
        #expect(String(localized: .favoriteAdd) == "Add to favorites")
        #expect(String(localized: .favoriteRemove) == "Remove from favorites")
    }

    @Test func theDetailsStatesSayWhatHappened() {
        #expect(String(localized: .detailLoading) == "Loading country")
        #expect(String(localized: .detailRefreshing) == "Checking for newer details")
        #expect(String(localized: .detailErrorTitle) == "Can’t load this country")
        #expect(String(localized: .errorNotFoundMessage) == "This country couldn’t be found.")
        #expect(String(localized: .detailBannerRefreshFailedTitle) == "Can’t refresh this country")
        #expect(String(localized: .detailBannerSavedMessage) == "Showing the details saved on this device.")
    }
}
