import CountriesDomain
import DI
import Foundation
import MVVM
import Observation
import StyleGuide

/// Drives the country list: asks the use cases for the countries and the
/// favorites, keeps what they answer, and maps it into ``CountryListViewState``.
@MainActor
@Observable
final class CountryListViewModel: ViewModel {
    private(set) var state = CountryListViewState(
        screenTitle: String(localized: .countriesTitle),
        searchPrompt: String(localized: .searchPrompt),
        filters: [],
        banner: nil,
        content: .loading
    )

    @ObservationIgnored var onEvent: ((CountryListViewModelEvent) -> Void)?

    @ObservationIgnored @Injected private var fetchCountries: any FetchCountriesUseCase
    @ObservationIgnored @Injected private var fetchFavorites: any FetchFavoritesUseCase
    @ObservationIgnored @Injected private var observeReconnection: any ObserveReconnectionUseCase
    @ObservationIgnored @Injected private var searchCountries: any SearchCountriesUseCase
    @ObservationIgnored @Injected private var configuration: CountriesConfiguration

    // MARK: - Domain data

    @ObservationIgnored private let availableFilters = CountryListFilter.allCases
    @ObservationIgnored private var selectedFilter: CountryListFilter = .all
    /// The countries on hand, which the filter is applied to: the list, or
    /// what the server found during a search. `nil` while there are none —
    /// they are loading, or could not be fetched.
    @ObservationIgnored private var countries: [Country]?
    @ObservationIgnored private var favoriteCodes: Set<String> = []
    /// Why the list on hand could not be refreshed.
    @ObservationIgnored private var refreshFailure: CountriesError?

    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    /// The search for the text in the search field; `nil` when it is blank.
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?

    init() {
        updateFilters()
    }

    func trigger(_ event: CountryListViewEvent) {
        switch event {
        case .onAppear:
            // Favorites can change on another screen, so they are read on every appearance.
            Task { await loadFavorites() }
            start()
        case let .retry(searchText):
            retry(searchText: searchText)
        case let .filterSelected(id):
            updateFilterSelection(id)
        case let .countrySelected(code):
            onEvent?(.openCountry(code: code))
        case let .searchQueryChanged(text):
            updateSearch(text, after: configuration.searchDebounce)
        }
    }

    // MARK: - Filters

    private func updateFilterSelection(_ id: String) {
        guard let filter = availableFilters.first(where: { $0.rawValue == id }) else { return }
        selectedFilter = filter

        updateFilters()
        updateContent()
    }

    private func updateFilters() {
        state.filters = availableFilters.map { .init(filter: $0, isSelected: $0 == selectedFilter) }
    }

    // MARK: - Content

    /// Filters the countries on hand and shows them, or says why there are
    /// none to show. Without countries on hand, what is on screen stays.
    private func updateContent() {
        guard let countries else { return }

        let visible = filtered(countries)
        if !visible.isEmpty {
            state.content = .countries(.init(countries: visible, favoriteCodes: favoriteCodes))
        } else if isSearching {
            state.content = .noSearchResults
        } else if countries.isEmpty {
            state.content = .message(.noCountries)
        } else {
            state.content = .message(.noFavorites)
        }
    }

    /// The countries the selected filter lets through.
    private func filtered(_ countries: [Country]) -> [Country] {
        switch selectedFilter {
        case .all:
            countries
        case .favorites:
            countries.filter { favoriteCodes.contains($0.code) }
        }
    }

    private func updateBanner() {
        if countries != nil, let refreshFailure {
            state.banner = .init(refreshFailure: refreshFailure)
        } else {
            state.banner = nil
        }
    }

    /// Nothing is on hand any more: the skeleton is shown until an answer arrives.
    private func showLoading() {
        countries = nil
        refreshFailure = nil

        state.content = .loading
        updateBanner()
    }

    // MARK: - Countries

    /// Shows the saved list as soon as it is read, then the server's list as it
    /// grows page by page — or, when the server cannot be reached, says why.
    func load() async {
        do {
            for try await update in fetchCountries.execute() {
                guard !Task.isCancelled else { return }

                switch update {
                case let .saved(snapshot):
                    updateCountries(snapshot.countries)
                case let .fresh(snapshot):
                    refreshFailure = nil
                    updateCountries(snapshot.countries)
                case let .refreshFailed(error):
                    updateRefreshFailure(error)
                }
            }
        } catch {
            guard !Task.isCancelled else { return }
            updateLoadFailure((error as? CountriesError) ?? .unexpected(error))
        }
    }

    /// Starts a load. One that is still under way is given up, so the newest
    /// request is the one that gets answered: a connection that comes back
    /// while an attempt made without it is still waiting is not lost.
    private func reload() {
        loadTask?.cancel()
        loadTask = Task { await load() }
    }

    private func updateCountries(_ countries: [Country]) {
        self.countries = countries

        updateContent()
        updateBanner()
    }

    /// The list on hand stays; the banner says it could not be refreshed.
    private func updateRefreshFailure(_ error: CountriesError) {
        refreshFailure = error

        updateBanner()
    }

    /// There is no list to show: the failure takes its place.
    private func updateLoadFailure(_ error: CountriesError) {
        countries = nil
        refreshFailure = nil

        state.content = .message(.init(failure: error))
        updateBanner()
    }

    /// Try Again and Reload: the search again when there is text in the
    /// search field, the list otherwise.
    private func retry(searchText: String) {
        if Self.isBlank(searchText) {
            showLoading()
            reload()
        } else {
            updateSearch(searchText, after: .zero)
        }
    }

    // MARK: - Search

    /// A search is on screen, not the list.
    private var isSearching: Bool {
        searchTask != nil
    }

    /// Blank text is not a search: the list is shown.
    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Starts the search for the text after a pause, so that typing a word is
    /// one request and not one per letter. A search that is waiting or under
    /// way is given up, and so is a load of the list: the countries on hand
    /// are the answer to the newest request, never to an earlier one.
    ///
    /// Blank text ends the search, and the list is fetched again.
    private func updateSearch(_ text: String, after pause: Duration) {
        let wasSearching = isSearching
        searchTask?.cancel()
        searchTask = nil

        guard !Self.isBlank(text) else {
            // What the search found is not the list: the list is fetched again.
            if wasSearching {
                showLoading()
                reload()
            }
            return
        }

        loadTask?.cancel()
        showLoading()

        searchTask = Task {
            do {
                try await Task.sleep(for: pause)
            } catch {
                return
            }
            await performSearch(text)
        }
    }

    /// Asks the server for the text and shows its answer, unless the search
    /// was given up in the meantime.
    private func performSearch(_ text: String) async {
        do {
            let found = try await searchCountries.execute(named: text)
            guard !Task.isCancelled else { return }

            updateCountries(found)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }

            state.content = .message(.init(failure: (error as? CountriesError) ?? .unexpected(error)))
        }
    }

    // MARK: - Favorites

    func loadFavorites() async {
        favoriteCodes = await fetchFavorites.execute()

        updateContent()
    }

    // MARK: - Start

    /// The first appearance loads the list and starts listening for the
    /// connection coming back, which loads it again — unless a search is on
    /// screen, which the list would replace.
    private func start() {
        guard !hasStarted else { return }
        hasStarted = true

        reload()

        let reconnections = observeReconnection.execute()
        Task { [weak self] in
            for await _ in reconnections {
                guard let self else { return }
                if !self.isSearching {
                    self.reload()
                }
            }
        }
    }
}

// MARK: - Mapping the domain to the state's presentation objects

private extension CountryListViewState.FilterOption {
    init(filter: CountryListFilter, isSelected: Bool) {
        id = filter.rawValue
        self.isSelected = isSelected

        switch filter {
        case .all:
            title = String(localized: .filterAll)
            icon = nil
        case .favorites:
            title = String(localized: .filterFavorites)
            icon = .starFilled
        }
    }
}

private extension CountryListViewState.Banner {
    /// What the list says when it could not be refreshed.
    init(refreshFailure: CountriesError) {
        if refreshFailure.reason == .offline {
            icon = .offline
            title = String(localized: .bannerOfflineTitle)
            message = String(localized: .bannerOfflineMessage)
        } else {
            icon = .info
            title = String(localized: .bannerRefreshFailedTitle)
            message = String(localized: .bannerRefreshFailedMessage)
        }
    }
}

private extension CountryListViewState.Message {
    /// The server's list is empty.
    static var noCountries: Self {
        .init(
            icon: .globe,
            title: String(localized: .emptyCountriesTitle),
            text: String(localized: .emptyCountriesMessage),
            detail: nil,
            actionTitle: String(localized: .actionReload)
        )
    }

    /// No country of the list is a favorite.
    static var noFavorites: Self {
        .init(
            icon: .star,
            title: String(localized: .emptyFavoritesTitle),
            text: String(localized: .emptyFavoritesMessage),
            detail: nil,
            actionTitle: nil
        )
    }

    init(failure: CountriesError) {
        icon = failure.icon
        title = String(localized: .errorTitle)
        text = String(localized: failure.message)
        detail = failure.detail
        actionTitle = String(localized: .actionTryAgain)
    }
}

private extension CountryListViewState.Row {
    init(country: Country, isFavorite: Bool) {
        code = country.code
        name = country.commonName
        region = country.region
        flagEmoji = country.flagEmoji
        self.isFavorite = isFavorite
    }
}

private extension [CountryListViewState.Section] {
    /// The title of the section for names that do not start with a letter.
    static var otherSectionTitle: String {
        "#"
    }

    /// The countries in alphabetical order, grouped by first letter. Accents
    /// and case do not count: "Åland Islands" stands under A, between
    /// "Afghanistan" and "Albania".
    init(countries: [Country], favoriteCodes: Set<String>) {
        let sorted = countries
            .map { (key: Self.sortKey(of: $0.commonName), country: $0) }
            .sorted { ($0.key, $0.country.commonName, $0.country.code) < ($1.key, $1.country.commonName, $1.country.code) }

        var sections: [(title: String, rows: [CountryListViewState.Row])] = []
        for entry in sorted {
            let title = Self.sectionTitle(of: entry.key)
            let row = CountryListViewState.Row(
                country: entry.country,
                isFavorite: favoriteCodes.contains(entry.country.code)
            )

            if let index = sections.firstIndex(where: { $0.title == title }) {
                sections[index].rows.append(row)
            } else {
                sections.append((title, [row]))
            }
        }

        self = sections
            .sorted { Self.isOrdered($0.title, before: $1.title) }
            .map { CountryListViewState.Section(title: $0.title, rows: $0.rows) }
    }

    static func sortKey(of name: String) -> String {
        name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }

    static func sectionTitle(of sortKey: String) -> String {
        guard let first = sortKey.first, first.isLetter else { return otherSectionTitle }
        return String(first).uppercased()
    }

    /// Letters in their order; the section of the other names comes last.
    static func isOrdered(_ first: String, before second: String) -> Bool {
        if first == otherSectionTitle { return false }
        if second == otherSectionTitle { return true }
        return first < second
    }
}
