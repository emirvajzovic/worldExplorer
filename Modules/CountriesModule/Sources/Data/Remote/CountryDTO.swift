import CountriesDomain
import Foundation

/// One page of the countries endpoint:
/// `{"data": {"objects": [...], "meta": {"more": true}}}`.
///
/// An element of `objects` that is not a country is left out instead of failing
/// the page. A body without `data.objects` is not a page and fails to decode —
/// the retired API versions answer that way, with `"data": null`.
struct CountryPageDTO: Decodable, Sendable {
    let objects: [CountryDTO]
    /// The length of `objects` as the server sent it, with the elements that
    /// are not countries.
    let receivedCount: Int
    let hasMore: Bool

    private enum RootKeys: String, CodingKey {
        case data
    }

    private enum DataKeys: String, CodingKey {
        case objects
        case meta
    }

    private enum MetaKeys: String, CodingKey {
        case more
    }

    private struct Lossy: Decodable {
        let country: CountryDTO?

        init(from decoder: any Decoder) throws {
            country = try? CountryDTO(from: decoder)
        }
    }

    init(from decoder: any Decoder) throws {
        let root = try decoder.container(keyedBy: RootKeys.self)
        let data = try root.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        let elements = try data.decode([Lossy].self, forKey: .objects)
        objects = elements.compactMap(\.country)
        receivedCount = elements.count

        let meta = try? data.nestedContainer(keyedBy: MetaKeys.self, forKey: .meta)
        hasMore = (try? meta?.decodeIfPresent(Bool.self, forKey: .more)) ?? false
    }

    /// The page the app works with: the records that are countries, and
    /// whether to ask for the next page.
    func toPage() -> CountriesPage {
        CountriesPage(
            countries: objects.compactMap { $0.toDomain() },
            receivedCount: receivedCount,
            // A page without a record ends the list even if the server says
            // there is more. Records that could not be read are records: the
            // list goes on after them.
            hasMore: hasMore && receivedCount > 0
        )
    }
}

/// A country as the service sends it. Every field is optional: what is missing
/// is filled in by ``toDomain()``.
struct CountryDTO: Decodable, Sendable {
    struct NamesDTO: Decodable {
        let common: String?
        let official: String?
    }

    struct CodesDTO: Decodable {
        let alpha2: String?
        let alpha3: String?

        private enum CodingKeys: String, CodingKey {
            case alpha2 = "alpha_2"
            case alpha3 = "alpha_3"
        }
    }

    struct FlagDTO: Decodable {
        let emoji: String?
    }

    struct NamedDTO: Decodable {
        let name: String?
    }

    struct CurrencyDTO: Decodable {
        let code: String?
        let name: String?
        let symbol: String?
    }

    let names: NamesDTO?
    let codes: CodesDTO?
    let flag: FlagDTO?
    let region: String?
    let subregion: String?
    let population: Int?
    let capitals: [NamedDTO]?
    let currencies: [CurrencyDTO]?
    let languages: [NamedDTO]?
    let borders: [String]?

    /// The country the app works with, or `nil` for a record without the two
    /// things the app cannot do without: the three-letter code and the name.
    func toDomain() -> Country? {
        guard let code = codes?.alpha3?.asCode, let commonName = names?.common?.nonBlank else {
            return nil
        }

        return Country(
            code: code,
            alpha2Code: codes?.alpha2?.asCode ?? "",
            commonName: commonName,
            officialName: names?.official?.nonBlank ?? commonName,
            flagEmoji: flag?.emoji?.nonBlank ?? "",
            region: region?.nonBlank ?? "",
            subregion: subregion?.nonBlank,
            population: population ?? 0,
            capitals: (capitals ?? []).compactMap { $0.name?.nonBlank },
            currencies: (currencies ?? []).compactMap { currency in
                guard let code = currency.code?.nonBlank, let name = currency.name?.nonBlank else { return nil }
                return Currency(code: code, name: name, symbol: currency.symbol?.nonBlank)
            },
            languages: (languages ?? []).compactMap { $0.name?.nonBlank },
            borderCodes: (borders ?? []).compactMap(\.asCode)
        )
    }
}

private extension String {
    /// The text without surrounding white space, or `nil` if nothing is left.
    var nonBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// The text as a country code: trimmed and in capitals.
    var asCode: String? {
        nonBlank?.uppercased()
    }
}
