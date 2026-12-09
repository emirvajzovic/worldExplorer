import Combine
import CountriesDomain
import DI
import Foundation
import Logger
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
        loadingAccessibilityLabel: String(localized: .countriesLoading),
        favoriteAccessibilityLabel: String(localized: .rowFavorite),
        searchingAccessibilityLabel: String(localized: .searchInProgress),
        filters: [],
        banner: nil,
        content: .loading
    )

    @ObservationIgnored private let eventSubject = PassthroughSubject<CountryListViewModelEvent, Never>()
    var eventPublisher: AnyPublisher<CountryListViewModelEvent, Never> {
        eventSubject.eraseToAnyPublisher()
    }

    @ObservationIgnored @Injected private var fetchCountries: any FetchCountriesUseCase
    @ObservationIgnored @Injected private var fetchFavorites: any FetchFavoritesUseCase
    @ObservationIgnored @Injected private var observeConnectivity: any ObserveConnectivityUseCase
    @ObservationIgnored @Injected private var searchCountries: any SearchCountriesUseCase
    @ObservationIgnored @Injected private var configuration: CountriesConfiguration
    @ObservationIgnored @Injected private var logger: any Logger

    // MARK: - Domain data

    @ObservationIgnored private let availableFilters = CountryListFilter.allCases
    @ObservationIgnored private var selectedFilter: CountryListFilter = .all
    /// The list of countries, which the filter and the search are applied
    /// to. `nil` while there is none — it is loading, or could not be fetched.
    @ObservationIgnored private var countries: [Country]?
    /// Countries are missing from the list on hand: the fetch that brought it
    /// has not reached the server's last page.
    @ObservationIgnored private var isListIncomplete = false
    @ObservationIgnored private var favoriteCodes: Set<String> = []
    /// Why the list on hand could not be refreshed.
    @ObservationIgnored private var refreshFailure: CountriesError?
    /// The device cannot reach the network.
    @ObservationIgnored private var isOffline = false

    /// The text that is searched for: what is in the search field, without
    /// the white space around it. Empty when there is no search.
    @ObservationIgnored private var searchText = ""
    /// The countries the server found for ``searchText``. Empty until it
    /// answers.
    @ObservationIgnored private var foundCountries: [Country] = []
    /// Why the server could not be asked for ``searchText``.
    @ObservationIgnored private var searchFailure: CountriesError?

    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    /// The load under way has to ask the server, whatever the list on hand
    /// is worth: a pull to refresh, Try Again or Reload started it.
    @ObservationIgnored private var isForcedLoadUnderWay = false
    /// The search for ``searchText`` that is waiting or under way; `nil` once
    /// the server has answered, and when there is no text.
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?
    @ObservationIgnored private var connectivityTask: Task<Void, Never>?

    init() {
        updateFilters()
    }

    deinit {
        connectivityTask?.cancel()
    }

    func trigger(_ event: CountryListViewEvent) {
        // The name of the event alone: what it carries stays out of the log.
        logger.log(.debug, "Triggered \(event.logDescription)")

        switch event {
        case .onAppear:
            // Favorites can change on another screen, so they are read on every appearance.
            Task { await loadFavorites() }
            start()
        case .retry:
            retry()
        case .refresh:
            refresh()
        case let .filterSelected(id):
            updateFilterSelection(id)
        case let .countrySelected(code):
            eventSubject.send(.openCountry(code: code))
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

    /// Shows the countries of the list that the filter and the search let
    /// through, or says why there are none to show. Without a list on hand,
    /// what is on screen stays.
    private func updateContent() {
        defer { updateSearchIndicator() }
        guard let countries else { return }

        let visible = filtered(countries)
        if !visible.isEmpty {
            state.content = .init(countries: visible, favoriteCodes: favoriteCodes)
        } else if isAwaitingSearch {
            // The server may still find what the list did not.
            state.content = .loading
        } else if isSearching {
            state.content = .message(.noSearchResults)
        } else if countries.isEmpty {
            state.content = .message(.noCountries)
        } else {
            state.content = .message(.noFavorites)
        }
    }

    /// The countries the search and the selected filter let through.
    private func filtered(_ countries: [Country]) -> [Country] {
        searched(countries).filter { passesFilter($0) }
    }

    private func passesFilter(_ country: Country) -> Bool {
        switch selectedFilter {
        case .all:
            true
        case .favorites:
            favoriteCodes.contains(country.code)
        }
    }

    /// What a search makes of the list. A country of the list stays when its
    /// name contains the text, or when the server found it: the server also
    /// knows names that the list does not hold. A country the server found
    /// that is not in the list is added, since the list may be missing
    /// countries. Without a search it is the whole list.
    private func searched(_ countries: [Country]) -> [Country] {
        guard isSearching else { return countries }

        let foundCodes = Set(foundCountries.map(\.code))
        var shown = countries.filter { $0.nameContains(searchText) || foundCodes.contains($0.code) }

        // A country of the list is shown as the list has it, and one the
        // server sent twice is one row.
        var knownCodes = Set(countries.map(\.code))
        for country in foundCountries where knownCodes.insert(country.code).inserted {
            shown.append(country)
        }
        return shown
    }

    /// Offline, the banner says so whatever is on screen. Otherwise, with a
    /// list on hand, it says that countries are missing when the fetch of the
    /// list stopped before its last page, and else that the server could not
    /// be asked — for a newer list, or for the text of a search.
    private func updateBanner() {
        if isOffline {
            state.banner = .offline
        } else if countries != nil, isListIncomplete, let refreshFailure, refreshFailure.reason != .offline {
            state.banner = .incompleteList
        } else if countries != nil, let failure = refreshFailure ?? searchFailure {
            state.banner = .init(failure: failure)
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
        updateSearchIndicator()
    }

    // MARK: - Countries

    /// Shows the saved list as soon as it is read, then the server's list as it
    /// grows page by page — or, when the server cannot be reached, says why.
    /// A forced load asks the server even when the saved list is still valid.
    func load(forcingRefresh: Bool = false) async {
        // A load that was given up leaves the answer to the one that replaced it.
        defer {
            if !Task.isCancelled {
                isForcedLoadUnderWay = false
                updateRefreshing(false)
            }
        }

        do {
            for try await update in fetchCountries.execute(forcingRefresh: forcingRefresh) {
                guard !Task.isCancelled else { return }

                switch update {
                case let .saved(snapshot):
                    logger.log(.debug, "Showing \(snapshot.countries.count) saved countries")
                    updateCountries(snapshot)
                case let .fresh(snapshot):
                    logger.log(.debug, "Showing \(snapshot.countries.count) countries from the server")
                    refreshFailure = nil
                    updateCountries(snapshot)
                case let .refreshFailed(error):
                    logger.log(.debug, "The list could not be refreshed: \(error.reason)")
                    updateRefreshFailure(error)
                }
            }
        } catch {
            guard !Task.isCancelled else { return }
            let failure = CountriesError(error)
            logger.log(.debug, "The list could not be loaded: \(failure.reason)")
            updateLoadFailure(failure)
        }
    }

    /// Starts a load. One that is still under way is given up, so the newest
    /// request is the one that gets answered: a connection that comes back
    /// while an attempt made without it is still waiting is not lost.
    /// A load that has to ask the server hands that on to the one that
    /// replaces it, so the connection coming back during a pull to refresh
    /// does not turn it into a look at the list on hand.
    /// A search the server could not be asked for is asked again with it.
    private func reload(forcingRefresh: Bool = false) {
        let forcingRefresh = forcingRefresh || isForcedLoadUnderWay
        isForcedLoadUnderWay = forcingRefresh

        loadTask?.cancel()
        loadTask = Task { await load(forcingRefresh: forcingRefresh) }

        if searchFailure != nil {
            startSearch(after: .zero)
        }
    }

    private func updateCountries(_ snapshot: CountrySnapshot) {
        countries = snapshot.countries
        isListIncomplete = !snapshot.isComplete

        updateContent()
        updateBanner()
    }

    /// The list on hand stays; the banner says it could not be refreshed.
    private func updateRefreshFailure(_ error: CountriesError) {
        refreshFailure = error

        updateBanner()
    }

    /// There is nothing to show: the failure takes its place.
    private func updateLoadFailure(_ error: CountriesError) {
        countries = nil
        refreshFailure = nil

        state.content = .message(.init(failure: error))
        updateBanner()
        updateSearchIndicator()
    }

    /// Try Again and Reload: the server is asked for the list. Reload stands
    /// under an empty list, which can still be valid, so the load is forced.
    private func retry() {
        showLoading()
        reload(forcingRefresh: true)
    }

    /// Pull to refresh: the server is asked even when the list on hand is
    /// still valid, and what is on screen stays until it answers.
    private func refresh() {
        updateRefreshing(true)
        reload(forcingRefresh: true)
    }

    /// The list keeps its spinner from a pull to refresh until the load that
    /// answers it has ended.
    private func updateRefreshing(_ isRefreshing: Bool) {
        guard state.isRefreshing != isRefreshing else { return }
        state.isRefreshing = isRefreshing
    }

    // MARK: - Search

    /// There is text in the search field: the list shows what matches it.
    private var isSearching: Bool {
        !searchText.isEmpty
    }

    /// The server has not yet answered for the text.
    private var isAwaitingSearch: Bool {
        searchTask != nil
    }

    /// Takes over the text of the search field. Text that is blank is not a
    /// search: the whole list is shown again.
    private func updateSearch(_ text: String, after pause: Duration) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text != searchText else { return }
        searchText = text

        startSearch(after: pause)
    }

    /// Starts the search for the text. The list is filtered by it at once;
    /// the server is asked after the pause, so that typing a word is one
    /// request and not one per letter. What the server said before is
    /// forgotten, and a search that is waiting or under way is given up: the
    /// answer that is kept is the one to the newest request.
    private func startSearch(after pause: Duration) {
        searchTask?.cancel()
        searchTask = nil
        foundCountries = []
        searchFailure = nil

        if isSearching {
            let text = searchText
            searchTask = Task {
                do {
                    try await Task.sleep(for: pause)
                } catch {
                    return
                }
                await performSearch(text)
            }
        }

        updateContent()
        updateBanner()
    }

    /// Asks the server for the text and keeps what it found, or why it could
    /// not be asked — unless the search was given up in the meantime.
    private func performSearch(_ text: String) async {
        do {
            let found = try await searchCountries.execute(named: text)
            // A search that was given up leaves the answer to what replaced it.
            guard !Task.isCancelled else { return }

            logger.log(.debug, "The server found \(found.count) countries")
            foundCountries = found
        } catch {
            guard !Task.isCancelled else { return }

            let failure = CountriesError(error)
            logger.log(.debug, "The search failed: \(failure.reason)")
            searchFailure = failure
        }
        searchTask = nil

        updateContent()
        updateBanner()
    }

    /// The small indicator beside the filters is shown while the server has
    /// not answered for the text — unless the loading indicator already
    /// stands where the countries would.
    private func updateSearchIndicator() {
        let isShown = isAwaitingSearch && state.content != .loading
        guard state.showsSearchIndicator != isShown else { return }
        state.showsSearchIndicator = isShown
    }

    // MARK: - Favorites

    func loadFavorites() async {
        let codes = await fetchFavorites.execute()
        guard codes != favoriteCodes else { return }
        favoriteCodes = codes

        updateContent()
    }

    // MARK: - Start

    /// The first appearance loads the list and starts listening for the
    /// connection going away and coming back.
    private func start() {
        guard !hasStarted else { return }
        hasStarted = true

        reload()

        let connectivity = observeConnectivity.execute()
        connectivityTask = Task { [weak self] in
            for await isOnline in connectivity {
                self?.updateConnectivity(isOnline: isOnline)
            }
        }
    }

    // MARK: - Connectivity

    /// The banner follows the connection. A connection that comes back loads
    /// the list again. Being online from the start is not coming back.
    private func updateConnectivity(isOnline: Bool) {
        let hasReturned = isOnline && isOffline
        isOffline = !isOnline

        if hasReturned {
            // A refresh that failed for want of a connection is no longer the news.
            if refreshFailure?.reason == .offline {
                refreshFailure = nil
            }
            reload()
        }
        updateBanner()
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
    /// The device cannot reach the network.
    static var offline: Self {
        .init(
            icon: .offline,
            title: String(localized: .bannerOfflineTitle),
            message: String(localized: .bannerOfflineMessage)
        )
    }

    /// Countries are missing from the list: its fetch stopped before the
    /// server's last page.
    static var incompleteList: Self {
        .init(
            icon: .info,
            title: String(localized: .bannerIncompleteTitle),
            message: String(localized: .bannerIncompleteMessage)
        )
    }

    /// What the list says when the server could not be asked: for a newer
    /// list, or for the text of a search.
    init(failure: CountriesError) {
        if failure.reason == .offline {
            self = .offline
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

    /// A search found no country.
    static var noSearchResults: Self {
        .init(
            icon: .search,
            title: String(localized: .searchEmptyTitle),
            text: String(localized: .searchEmptyMessage),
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

private extension CountryListViewState.Content {
    /// The title of the letter for names that do not start with one.
    static var otherTitle: String {
        "#"
    }

    /// The countries in alphabetical order, each letter's heading before its
    /// countries. Accents and case do not count: "Åland Islands" stands under
    /// A, between "Afghanistan" and "Albania".
    init(countries: [Country], favoriteCodes: Set<String>) {
        let sorted = countries
            .map { (key: Self.sortKey(of: $0.commonName), country: $0) }
            .sorted { ($0.key, $0.country.commonName, $0.country.code) < ($1.key, $1.country.commonName, $1.country.code) }

        // Grouping keeps the order the countries were sorted into.
        let groups = Dictionary(grouping: sorted) { Self.title(of: $0.key) }
        let titles = groups.keys.sorted { Self.isOrdered($0, before: $1) }

        var items: [CountryListViewState.Item] = []
        items.reserveCapacity(sorted.count + titles.count)
        for title in titles {
            let entries = groups[title] ?? []

            items.append(.header(title: title))
            for (index, entry) in entries.enumerated() {
                let row = CountryListViewState.Row(
                    country: entry.country,
                    isFavorite: favoriteCodes.contains(entry.country.code)
                )
                items.append(.country(row, position: .init(index: index, count: entries.count)))
            }
        }

        self = .countries(items, indexTitles: titles)
    }

    static func sortKey(of name: String) -> String {
        name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }

    static func title(of sortKey: String) -> String {
        guard let first = sortKey.first, first.isLetter else { return otherTitle }
        return String(first).uppercased()
    }

    /// Letters in their order; the other names come last.
    static func isOrdered(_ first: String, before second: String) -> Bool {
        if first == otherTitle { return false }
        if second == otherTitle { return true }
        return first < second
    }
}
