#if DEBUG
    import CountriesDomain
    import Foundation

    /// The states of the wireframes, for the previews.
    extension CountryListViewState {
        static let previewLoading = CountryListViewState()

        static let previewEmpty = CountryListViewState(phase: .loaded)

        static let previewList = CountryListViewState(
            phase: .loaded,
            countries: previewCountries,
            savedAt: Date(),
            favoriteCodes: ["AND"]
        )

        static let previewFavorites = CountryListViewState(
            phase: .loaded,
            countries: previewCountries,
            savedAt: Date(),
            filter: .favorites,
            favoriteCodes: ["AND"]
        )

        static let previewNoFavorites = CountryListViewState(
            phase: .loaded,
            countries: previewCountries,
            savedAt: Date(),
            filter: .favorites
        )

        static let previewOfflineSaved = CountryListViewState(
            phase: .loaded,
            countries: previewCountries,
            savedAt: Date(),
            refreshFailure: previewOfflineError,
            favoriteCodes: ["AND"]
        )

        static let previewSearchResults = CountryListViewState(
            phase: .loaded,
            countries: previewCountries,
            savedAt: Date(),
            favoriteCodes: ["AND"],
            query: "an",
            searchResults: previewCountries.filter { $0.commonName.localizedCaseInsensitiveContains("an") }
        )

        static let previewNoMatches = CountryListViewState(
            phase: .loaded,
            countries: previewCountries,
            savedAt: Date(),
            query: "zzz",
            searchResults: []
        )

        static let previewFailedOffline = CountryListViewState(phase: .failed(previewOfflineError))

        static let previewFailedServer = CountryListViewState(
            phase: .failed(CountriesError(reason: .server, detail: "HTTP 503"))
        )

        private static let previewOfflineError = CountriesError(
            reason: .offline,
            detail: "The Internet connection appears to be offline. (-1009)"
        )

        private static let previewCountries: [Country] = [
            country("AFG", "Afghanistan", "Asia", "🇦🇫"),
            country("ALA", "Åland Islands", "Europe", "🇦🇽"),
            country("ALB", "Albania", "Europe", "🇦🇱"),
            country("DZA", "Algeria", "Africa", "🇩🇿"),
            country("ASM", "American Samoa", "Oceania", "🇦🇸"),
            country("AND", "Andorra", "Europe", "🇦🇩"),
            country("AGO", "Angola", "Africa", "🇦🇴"),
            country("ATG", "Antigua and Barbuda", "Americas", "🇦🇬"),
            country("BIH", "Bosnia and Herzegovina", "Europe", "🇧🇦"),
            country("CAN", "Canada", "Americas", "🇨🇦"),
            country("COD", "Democratic Republic of the Congo", "Africa", "🇨🇩"),
            country("DEU", "Germany", "Europe", "🇩🇪"),
            country("NER", "Niger", "Africa", "🇳🇪"),
            country("ZWE", "Zimbabwe", "Africa", "🇿🇼"),
        ]

        private static func country(_ code: String, _ name: String, _ region: String, _ flag: String) -> Country {
            Country(
                code: code,
                alpha2Code: String(code.prefix(2)),
                commonName: name,
                officialName: name,
                flagEmoji: flag,
                region: region,
                subregion: nil,
                population: 0,
                capitals: [],
                currencies: [],
                languages: [],
                borderCodes: []
            )
        }
    }
#endif
