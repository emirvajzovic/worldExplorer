import CountriesDomain
import DI
import MVVM
import Observation

/// Drives the country list: asks the use cases for the countries and the
/// favorites, and turns their answers into ``CountryListViewState``.
@MainActor
@Observable
final class CountryListViewModel: ViewModel {
    private(set) var state = CountryListViewState()

    @ObservationIgnored var onEvent: ((CountryListViewModelEvent) -> Void)?

    @ObservationIgnored @Injected private var fetchCountries: any FetchCountriesUseCase
    @ObservationIgnored @Injected private var fetchFavorites: any FetchFavoritesUseCase
    @ObservationIgnored @Injected private var observeReconnection: any ObserveReconnectionUseCase
    @ObservationIgnored @Injected private var searchCountries: any SearchCountriesUseCase
    @ObservationIgnored @Injected private var configuration: CountriesConfiguration

    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?

    init() {}

    func trigger(_ event: CountryListViewEvent) {
        switch event {
        case .onAppear:
            // Favorites can change on another screen, so they are read on every appearance.
            Task { await loadFavorites() }
            start()
        case .retry:
            if state.isSearching {
                search(for: state.query, after: .zero)
            } else {
                state.phase = .loading
                reload()
            }
        case let .filterSelected(filter):
            state.filter = filter
        case let .countrySelected(code):
            onEvent?(.openCountry(code: code))
        case let .searchQueryChanged(query):
            // The search field also reports text that has not changed.
            guard query != state.query else { return }
            state.query = query
            search(for: query, after: configuration.searchDebounce)
        }
    }

    // MARK: - Countries

    /// Shows the saved list as soon as it is read, then the server's list as it
    /// grows page by page — or, when the server cannot be reached, says why.
    func load() async {
        do {
            for try await update in fetchCountries.execute() {
                guard !Task.isCancelled else { return }
                apply(update)
            }
        } catch {
            guard !Task.isCancelled else { return }
            state.phase = .failed((error as? CountriesError) ?? .unexpected(error))
        }
    }

    /// Starts a load. One that is still under way is given up, so the newest
    /// request is the one that gets answered: a connection that comes back
    /// while an attempt made without it is still waiting is not lost.
    private func reload() {
        loadTask?.cancel()
        loadTask = Task { await load() }
    }

    private func apply(_ update: CountriesUpdate) {
        switch update {
        case let .saved(snapshot):
            show(snapshot)
        case let .fresh(snapshot):
            show(snapshot)
            state.refreshFailure = nil
        case let .refreshFailed(error):
            state.refreshFailure = error
        }
    }

    private func show(_ snapshot: CountrySnapshot) {
        state.countries = snapshot.countries
        state.savedAt = snapshot.fetchedAt
        state.phase = .loaded
    }

    // MARK: - Search

    /// Starts the search for the text after a pause, so that typing a word is
    /// one request and not one per letter. A search that is waiting or under
    /// way is given up, and its answer leaves the screen with it: the list
    /// shows what was found for the text in the field, never for an earlier one.
    private func search(for query: String, after pause: Duration) {
        searchTask?.cancel()
        searchTask = nil
        state.searchResults = nil
        state.searchFailure = nil

        guard state.isSearching else { return }

        searchTask = Task {
            do {
                try await Task.sleep(for: pause)
            } catch {
                return
            }
            await performSearch(query)
        }
    }

    /// Asks the server for the text and shows its answer, unless the text in
    /// the field has changed in the meantime.
    func performSearch(_ query: String) async {
        do {
            let countries = try await searchCountries.execute(named: query)
            guard !Task.isCancelled, query == state.query else { return }
            state.searchResults = countries
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, query == state.query else { return }
            state.searchFailure = (error as? CountriesError) ?? .unexpected(error)
        }
    }

    // MARK: - Favorites

    func loadFavorites() async {
        state.favoriteCodes = await fetchFavorites.execute()
    }

    // MARK: - Start

    /// The first appearance loads the list and starts listening for the
    /// connection coming back, which loads it again.
    private func start() {
        guard !hasStarted else { return }
        hasStarted = true

        reload()

        let reconnections = observeReconnection.execute()
        Task { [weak self] in
            for await _ in reconnections {
                guard let self else { return }
                self.reload()
            }
        }
    }
}
