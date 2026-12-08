import Foundation

public struct Currency: Codable, Hashable, Sendable {
    public let code: String
    public let name: String
    public let symbol: String?

    public init(code: String, name: String, symbol: String?) {
        self.code = code
        self.name = name
        self.symbol = symbol
    }
}

public struct Country: Codable, Hashable, Identifiable, Sendable {
    /// ISO alpha-3, uppercased: the country's identity and the form in which borders refer to it.
    public let code: String
    /// ISO alpha-2, uppercased; empty when unknown.
    public let alpha2Code: String
    public let commonName: String
    public let officialName: String
    public let flagEmoji: String
    public let region: String
    public let subregion: String?
    public let population: Int
    public let capitals: [String]
    public let currencies: [Currency]
    public let languages: [String]
    /// ISO alpha-3 codes, uppercased.
    public let borderCodes: [String]

    public var id: String { code }

    public init(
        code: String,
        alpha2Code: String,
        commonName: String,
        officialName: String,
        flagEmoji: String,
        region: String,
        subregion: String?,
        population: Int,
        capitals: [String],
        currencies: [Currency],
        languages: [String],
        borderCodes: [String]
    ) {
        self.code = code
        self.alpha2Code = alpha2Code
        self.commonName = commonName
        self.officialName = officialName
        self.flagEmoji = flagEmoji
        self.region = region
        self.subregion = subregion
        self.population = population
        self.capitals = capitals
        self.currencies = currencies
        self.languages = languages
        self.borderCodes = borderCodes
    }
}

public extension Country {
    /// Whether the text is part of the country's common or official name.
    /// Case and accents do not count: "aland" finds "Åland Islands".
    func nameContains(_ text: String) -> Bool {
        commonName.localizedStandardContains(text) || officialName.localizedStandardContains(text)
    }
}
