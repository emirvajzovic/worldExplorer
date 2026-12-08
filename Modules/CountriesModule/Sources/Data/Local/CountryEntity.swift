import CountriesDomain
import Foundation
import SwiftData

/// One saved country.
@Model
final class CountryEntity {
    @Attribute(.unique) var code: String
    var alpha2Code: String
    var commonName: String
    var officialName: String
    var flagEmoji: String
    var region: String
    var subregion: String?
    var population: Int
    var capitals: [String]
    /// The currencies as JSON; they are only ever read with their country.
    var currenciesData: Data
    var languages: [String]
    var borderCodes: [String]
    /// The country's place in the list, which is the server's order.
    var sortIndex: Int

    init(_ country: Country, sortIndex: Int) {
        code = country.code
        alpha2Code = country.alpha2Code
        commonName = country.commonName
        officialName = country.officialName
        flagEmoji = country.flagEmoji
        region = country.region
        subregion = country.subregion
        population = country.population
        capitals = country.capitals
        currenciesData = Self.encode(country.currencies)
        languages = country.languages
        borderCodes = country.borderCodes
        self.sortIndex = sortIndex
    }

    /// Takes over everything but the code, which is the country's identity.
    func update(from country: Country, sortIndex: Int) {
        alpha2Code = country.alpha2Code
        commonName = country.commonName
        officialName = country.officialName
        flagEmoji = country.flagEmoji
        region = country.region
        subregion = country.subregion
        population = country.population
        capitals = country.capitals
        currenciesData = Self.encode(country.currencies)
        languages = country.languages
        borderCodes = country.borderCodes
        self.sortIndex = sortIndex
    }

    func toDomain() -> Country {
        Country(
            code: code,
            alpha2Code: alpha2Code,
            commonName: commonName,
            officialName: officialName,
            flagEmoji: flagEmoji,
            region: region,
            subregion: subregion,
            population: population,
            capitals: capitals,
            currencies: (try? JSONDecoder().decode([Currency].self, from: currenciesData)) ?? [],
            languages: languages,
            borderCodes: borderCodes
        )
    }

    private static func encode(_ currencies: [Currency]) -> Data {
        (try? JSONEncoder().encode(currencies)) ?? Data()
    }
}
