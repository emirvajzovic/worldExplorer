import CountriesDomain
import Foundation
import MVVM

/// Which countries the list shows.
enum CountryListFilter: Equatable, Sendable {
    case all
    case favorites
}

/// What the country list knows. What it shows — ``content`` and ``banner`` —
/// is worked out from that.
struct CountryListViewState: ViewState, Equatable {
    enum Phase: Equatable {
        /// Nothing to show yet.
        case loading
        /// A list — saved or fresh, possibly empty — is on screen.
        case loaded
        /// There is no list and the attempt to fetch one failed.
        case failed(CountriesError)
    }

    var phase: Phase = .loading
    var countries: [Country] = []
    /// When the list on screen was fetched from the server.
    var savedAt: Date?
    /// Why the last refresh failed. Set only while a saved list is on screen.
    var refreshFailure: CountriesError?
    var filter: CountryListFilter = .all
    var favoriteCodes: Set<String> = []

    /// The text of the search field, as typed.
    var query = ""
    /// What the server found for ``query``; `nil` until it has answered.
    var searchResults: [Country]?
    /// Why the search for ``query`` failed.
    var searchFailure: CountriesError?

    /// The text that is searched for: ``query`` without the space around it.
    var searchText: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Blank text is not a search: the list is shown.
    var isSearching: Bool {
        !searchText.isEmpty
    }
}

// MARK: - Content

extension CountryListViewState {
    struct Row: Equatable, Identifiable {
        let code: String
        let name: String
        let region: String
        let flagEmoji: String
        let isFavorite: Bool

        var id: String {
            code
        }
    }

    /// The countries whose names start with one letter.
    struct Section: Equatable, Identifiable {
        let title: String
        let rows: [Row]

        var id: String {
            title
        }
    }

    enum EmptyReason: Equatable {
        /// The server's list is empty.
        case noCountries
        /// No country of the list is a favorite.
        case noFavorites
        /// The server found no country for the text.
        case noMatches(query: String)
    }

    enum Content: Equatable {
        case loading
        case countries([Section])
        case empty(EmptyReason)
        case failed(CountriesError)

        /// The first letters of the listed countries, in order: what the
        /// index at the edge of the list shows.
        var sectionTitles: [String] {
            guard case let .countries(sections) = self else { return [] }
            return sections.map(\.title)
        }
    }

    var content: Content {
        isSearching ? searchContent : listContent
    }

    /// The server's answer for the text in the search field, and nothing
    /// older: while it is on its way the list is loading.
    private var searchContent: Content {
        if let searchFailure {
            return .failed(searchFailure)
        }
        guard let searchResults else { return .loading }

        let visible = filter == .all ? searchResults : searchResults.filter { favoriteCodes.contains($0.code) }
        guard !visible.isEmpty else { return .empty(.noMatches(query: searchText)) }

        return .countries(Self.sections(of: visible, favoriteCodes: favoriteCodes))
    }

    private var listContent: Content {
        switch phase {
        case .loading:
            return .loading
        case let .failed(error):
            return .failed(error)
        case .loaded:
            guard !countries.isEmpty else { return .empty(.noCountries) }

            let visible = filter == .all ? countries : countries.filter { favoriteCodes.contains($0.code) }
            guard !visible.isEmpty else { return .empty(.noFavorites) }

            return .countries(Self.sections(of: visible, favoriteCodes: favoriteCodes))
        }
    }
}

// MARK: - Banner

extension CountryListViewState {
    /// What the list says about its own age when it could not be refreshed.
    enum Banner: Equatable {
        /// The device is offline; the list on screen was saved at the given time.
        case offline(savedAt: Date)
        /// The server could not be asked for another reason.
        case refreshFailed(savedAt: Date)
    }

    var banner: Banner? {
        // The banner is about the saved list; a search shows the server's answer.
        guard !isSearching, phase == .loaded, let refreshFailure, let savedAt else { return nil }

        return refreshFailure.reason == .offline ? .offline(savedAt: savedAt) : .refreshFailed(savedAt: savedAt)
    }
}

// MARK: - Sections

extension CountryListViewState {
    /// The title of the section for names that do not start with a letter.
    static let otherSectionTitle = "#"

    /// The countries in alphabetical order, grouped by first letter. Accents
    /// and case do not count: "Åland Islands" stands under A, between
    /// "Afghanistan" and "Albania".
    static func sections(of countries: [Country], favoriteCodes: Set<String>) -> [Section] {
        let sorted = countries
            .map { (key: sortKey(of: $0.commonName), country: $0) }
            .sorted { ($0.key, $0.country.commonName, $0.country.code) < ($1.key, $1.country.commonName, $1.country.code) }

        var sections: [(title: String, rows: [Row])] = []
        for entry in sorted {
            let title = sectionTitle(of: entry.key)
            let row = Row(
                code: entry.country.code,
                name: entry.country.commonName,
                region: entry.country.region,
                flagEmoji: entry.country.flagEmoji,
                isFavorite: favoriteCodes.contains(entry.country.code)
            )

            if let index = sections.firstIndex(where: { $0.title == title }) {
                sections[index].rows.append(row)
            } else {
                sections.append((title, [row]))
            }
        }

        return sections
            .sorted { isOrdered($0.title, before: $1.title) }
            .map { Section(title: $0.title, rows: $0.rows) }
    }

    private static func sortKey(of name: String) -> String {
        name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }

    private static func sectionTitle(of sortKey: String) -> String {
        guard let first = sortKey.first, first.isLetter else { return otherSectionTitle }
        return String(first).uppercased()
    }

    /// Letters in their order; the section of the other names comes last.
    private static func isOrdered(_ first: String, before second: String) -> Bool {
        if first == otherSectionTitle { return false }
        if second == otherSectionTitle { return true }
        return first < second
    }
}
