import CountriesDomain
import DI
import Foundation
import Networking

/// Reads the countries from the REST Countries API, page by page.
public final class RESTCountriesService: CountriesService, @unchecked Sendable {
    /// The fields the app reads. Asking only for these keeps a page small.
    static let projection = [
        "names.common", "names.official", "codes.alpha_2", "codes.alpha_3", "flag.emoji", "region", "subregion",
        "population", "capitals", "currencies", "languages", "borders",
    ].joined(separator: ",")

    /// The property a search reads, as its path under the base URL: the common
    /// name alone. The `name` aggregate also matches the alternate and native
    /// names, which finds countries whose shown name does not hold the text.
    static let searchPath = "names.common"

    @Injected private var provider: any NetworkProvider

    public init() {}

    public func fetchCountriesPage(offset: Int) async throws -> CountriesPage {
        try await page(at: CountriesAPI.baseURL, offset: offset)
    }

    public func searchCountries(named query: String) async throws -> [Country] {
        let url = CountriesAPI.baseURL.appending(path: Self.searchPath)
        var countries: [Country] = []
        var offset = 0
        var hasMore = true

        while hasMore {
            let page = try await page(at: url, parameters: ["q": query], offset: offset)
            countries += page.countries
            offset += CountriesAPI.pageSize
            hasMore = page.hasMore
        }

        return countries
    }

    /// One page of an endpoint that answers with countries.
    private func page(at url: URL, parameters: [String: String] = [:], offset: Int) async throws -> CountriesPage {
        do {
            let paging = [
                "limit": String(CountriesAPI.pageSize),
                "offset": String(offset),
                "response_fields": Self.projection,
            ]
            let body = try await provider.get(
                url: url.absoluteString,
                headers: nil,
                queryParameters: parameters.merging(paging) { _, paging in paging }
            )
            let page = try JSONDecoder().decode(CountryPageDTO.self, from: body)

            return CountriesPage(
                countries: page.objects.compactMap { $0.toDomain() },
                // An empty page ends the list even if the server says there is more.
                hasMore: page.hasMore && !page.objects.isEmpty
            )
        } catch {
            throw CountriesErrorMapper.map(error)
        }
    }
}
