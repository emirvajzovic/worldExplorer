import CountriesDomain

public extension Country {
    /// A country with only the facts a test cares about; the rest are plausible fillers.
    static func fixture(
        _ code: String,
        name: String,
        officialName: String? = nil,
        region: String = "Europe",
        alpha2Code: String? = nil,
        flagEmoji: String = "🏳️",
        borderCodes: [String] = []
    ) -> Country {
        Country(
            code: code,
            alpha2Code: alpha2Code ?? String(code.prefix(2)),
            commonName: name,
            officialName: officialName ?? name,
            flagEmoji: flagEmoji,
            region: region,
            subregion: nil,
            population: 1_000_000,
            capitals: [],
            currencies: [],
            languages: [],
            borderCodes: borderCodes
        )
    }

    static let afghanistan = fixture("AFG", name: "Afghanistan", region: "Asia", alpha2Code: "AF", flagEmoji: "🇦🇫")
    static let aland = fixture("ALA", name: "Åland Islands", alpha2Code: "AX", flagEmoji: "🇦🇽")
    static let albania = fixture("ALB", name: "Albania", alpha2Code: "AL", flagEmoji: "🇦🇱")
    static let canada = fixture("CAN", name: "Canada", region: "Americas", alpha2Code: "CA", flagEmoji: "🇨🇦")
    static let france = fixture("FRA", name: "France", alpha2Code: "FR", flagEmoji: "🇫🇷")
    static let germany = fixture("DEU", name: "Germany", alpha2Code: "DE", flagEmoji: "🇩🇪")
    static let niger = fixture("NER", name: "Niger", region: "Africa", alpha2Code: "NE", flagEmoji: "🇳🇪")
}

public extension CountriesError {
    static let offline = CountriesError(reason: .offline, detail: "The Internet connection appears to be offline. (-1009)")
    static let unauthorized = CountriesError(reason: .unauthorized, detail: "HTTP 401")
    static let server = CountriesError(reason: .server, detail: "HTTP 503")
}
