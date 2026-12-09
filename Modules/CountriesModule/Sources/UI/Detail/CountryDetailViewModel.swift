import Combine
import CountriesDomain
import DI
import Foundation
import Logger
import MVVM
import Observation
import StyleGuide

/// Drives the detail screen of one country: asks the use cases for the
/// country and whether it is a favorite, keeps what they answer, and maps it
/// into ``CountryDetailViewState``. Marks and unmarks the favorite.
@MainActor
@Observable
final class CountryDetailViewModel: ViewModel {
    private(set) var state = CountryDetailViewState(
        loadingAccessibilityLabel: String(localized: .detailLoading),
        refreshingAccessibilityLabel: String(localized: .detailRefreshing),
        title: nil,
        favorite: nil,
        banner: nil,
        content: .loading
    )

    @ObservationIgnored private let eventSubject = PassthroughSubject<CountryDetailViewModelEvent, Never>()
    var eventPublisher: AnyPublisher<CountryDetailViewModelEvent, Never> {
        eventSubject.eraseToAnyPublisher()
    }

    @ObservationIgnored @Injected private var fetchCountryDetails: any FetchCountryDetailsUseCase
    @ObservationIgnored @Injected private var fetchFavorites: any FetchFavoritesUseCase
    @ObservationIgnored @Injected private var addToFavorites: any AddToFavoritesUseCase
    @ObservationIgnored @Injected private var removeFromFavorites: any RemoveFromFavoritesUseCase
    @ObservationIgnored @Injected private var observeConnectivity: any ObserveConnectivityUseCase
    @ObservationIgnored @Injected private var logger: any Logger

    // MARK: - Domain data

    /// The three-letter code of the country the screen is about.
    @ObservationIgnored private let code: String
    /// The country and its neighbors; nil while there is none — it is
    /// loading, or could not be fetched.
    @ObservationIgnored private var details: CountryDetails?
    /// Why the country on hand could not be refreshed.
    @ObservationIgnored private var refreshFailure: CountriesError?
    /// The server is being asked for the country.
    @ObservationIgnored private var isAskingServer = false
    /// Whether the country is a favorite; nil until the favorites were read.
    @ObservationIgnored private var isFavorite: Bool?
    /// The device cannot reach the network.
    @ObservationIgnored private var isOffline = false

    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private(set) var loadTask: Task<Void, Never>?
    /// The last change of the favorite that was asked for. Each change waits
    /// for the one before, so they are saved in the order they were made.
    @ObservationIgnored private(set) var favoriteTask: Task<Void, Never>?
    @ObservationIgnored private var connectivityTask: Task<Void, Never>?

    init(code: String) {
        self.code = code
    }

    deinit {
        connectivityTask?.cancel()
    }

    func trigger(_ event: CountryDetailViewEvent) {
        // The name of the event alone: what it carries stays out of the log.
        logger.log(.debug, "Triggered \(event.logDescription)")

        switch event {
        case .onAppear:
            // The same country further up the stack may have changed it, so
            // the favorite is read on every appearance.
            Task { await loadFavorite() }
            start()
        case .retry:
            retry()
        case .favoriteToggled:
            toggleFavorite()
        case let .borderSelected(code):
            eventSubject.send(.openCountry(code: code))
        }
    }

    // MARK: - Content

    /// Shows the country on hand. Without one, what is on screen stays.
    private func updateContent() {
        guard let details else { return }
        state.content = .details(.init(details: details))
    }

    private func updateTitle() {
        state.title = details?.country.commonName
    }

    /// The banner says that the server could not be asked when that is the
    /// case and a country is on hand.
    private func updateBanner() {
        if details != nil, let refreshFailure {
            state.banner = .init(failure: refreshFailure)
        } else {
            state.banner = nil
        }
    }

    /// The small indicator is shown while the server is asked about a country
    /// that is already on screen.
    private func updateRefreshIndicator() {
        let isShown = isAskingServer && details != nil
        guard state.showsRefreshIndicator != isShown else { return }
        state.showsRefreshIndicator = isShown
    }

    /// Nothing is on hand any more: the loading indicator is shown until an
    /// answer arrives.
    private func showLoading() {
        details = nil
        refreshFailure = nil

        state.content = .loading
        updateTitle()
        updateBanner()
        updateRefreshIndicator()
    }

    // MARK: - Country

    /// Shows the country of the valid list in the cache, and nothing more. Or
    /// the country as the device holds it as soon as it is read, then as the
    /// server has it — or, when there is nothing to show, says why.
    func load() async {
        isAskingServer = true
        // A load that was given up leaves the answer to the one that replaced it.
        defer {
            if !Task.isCancelled {
                isAskingServer = false
                updateRefreshIndicator()
            }
        }

        do {
            for try await update in fetchCountryDetails.execute(code: code) {
                guard !Task.isCancelled else { return }

                switch update {
                case let .valid(details):
                    logger.log(.debug, "Showing the country of the valid list")
                    // Nothing follows: the server is not asked.
                    isAskingServer = false
                    updateDetails(details)
                case let .saved(details):
                    logger.log(.debug, "Showing the saved country")
                    updateDetails(details)
                case let .fresh(details):
                    logger.log(.debug, "Showing the country from the server")
                    refreshFailure = nil
                    updateDetails(details)
                case let .refreshFailed(error):
                    logger.log(.debug, "The country could not be refreshed: \(error.reason)")
                    updateRefreshFailure(error)
                }
            }
        } catch {
            guard !Task.isCancelled else { return }
            let failure = CountriesError(error)
            logger.log(.debug, "The country could not be loaded: \(failure.reason)")
            updateLoadFailure(failure)
        }
    }

    /// Starts a load. One that is still under way is given up, so the newest
    /// request is the one that gets answered.
    private func reload() {
        loadTask?.cancel()
        loadTask = Task { await load() }
    }

    private func updateDetails(_ details: CountryDetails) {
        self.details = details

        updateContent()
        updateTitle()
        updateBanner()
        updateRefreshIndicator()
    }

    /// The country on hand stays; the banner says it could not be refreshed.
    private func updateRefreshFailure(_ error: CountriesError) {
        refreshFailure = error

        updateBanner()
    }

    /// There is nothing to show: the failure takes its place.
    private func updateLoadFailure(_ error: CountriesError) {
        details = nil
        refreshFailure = nil

        state.content = .message(.init(failure: error))
        updateTitle()
        updateBanner()
        updateRefreshIndicator()
    }

    /// Try Again: the country is asked for again.
    private func retry() {
        showLoading()
        reload()
    }

    // MARK: - Favorite

    /// Reads whether the country is a favorite. The changes asked for before
    /// are saved first, so what is read includes them; a change asked for
    /// while reading is newer than what was read, and stays.
    func loadFavorite() async {
        let pending = favoriteTask
        await pending?.value
        let codes = await fetchFavorites.execute()
        guard favoriteTask == pending else { return }

        updateFavorite(codes.contains(code))
    }

    private func updateFavorite(_ isFavorite: Bool) {
        guard isFavorite != self.isFavorite else { return }
        self.isFavorite = isFavorite

        updateFavoriteButton()
    }

    private func updateFavoriteButton() {
        state.favorite = isFavorite.map { CountryDetailViewState.FavoriteButton(isFavorite: $0) }
    }

    /// The star changes at once; the change is saved after the ones before it.
    private func toggleFavorite() {
        // The star is not shown before the favorites were read.
        guard let isFavorite else { return }
        let willBeFavorite = !isFavorite
        updateFavorite(willBeFavorite)

        let previous = favoriteTask
        let code = code
        favoriteTask = Task {
            await previous?.value
            if willBeFavorite {
                await addToFavorites.execute(code: code)
            } else {
                await removeFromFavorites.execute(code: code)
            }
        }
    }

    // MARK: - Start

    /// The first appearance loads the country and starts listening for the
    /// connection going away and coming back. Coming back to the screen does
    /// not load it again.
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

    /// A connection that comes back asks for the country again, and for the
    /// flag's picture if it could not be had. Being online from the start is
    /// not coming back.
    private func updateConnectivity(isOnline: Bool) {
        let hasReturned = isOnline && isOffline
        isOffline = !isOnline
        guard hasReturned else { return }

        // A refresh that failed for want of a connection is no longer the news.
        if refreshFailure?.reason == .offline {
            refreshFailure = nil
            updateBanner()
        }
        retryImage()
        reload()
    }

    /// The flags whose picture could not be had ask for it again.
    private func retryImage() {
        state.imageRetry += 1
    }
}

// MARK: - Mapping the domain to the state's presentation objects

private extension CountryDetailViewState.FavoriteButton {
    /// The star says what a tap does: a favorite is taken out, any other
    /// country is added.
    init(isFavorite: Bool) {
        icon = isFavorite ? .starFilled : .star
        accessibilityLabel = isFavorite ? String(localized: .favoriteRemove) : String(localized: .favoriteAdd)
    }
}

private extension CountryDetailViewState.Banner {
    /// What the screen says when the server could not be asked for a newer
    /// record of the country on hand.
    init(failure: CountriesError) {
        if failure.reason == .offline {
            icon = .offline
            title = String(localized: .bannerOfflineTitle)
        } else {
            icon = .info
            title = String(localized: .detailBannerRefreshFailedTitle)
        }
        message = String(localized: .detailBannerSavedMessage)
    }
}

private extension CountryDetailViewState.Message {
    init(failure: CountriesError) {
        icon = failure.icon
        title = String(localized: .detailErrorTitle)
        text = String(localized: failure.message)
        detail = failure.detail
        actionTitle = String(localized: .actionTryAgain)
    }
}

private extension CountryDetailViewState.Flag {
    init(country: Country) {
        imageURL = FlagImage.url(alpha2Code: country.alpha2Code)
        emoji = country.flagEmoji
    }
}

private extension CountryDetailViewState.Details {
    init(details: CountryDetails) {
        let country = details.country
        header = .init(
            flag: .init(country: country),
            name: country.commonName,
            officialName: country.officialName
        )
        facts = [
            .population(country.population),
            .capitals(country.capitals),
            .region(country.region),
            .subregion(country.subregion),
        ]
        currencies = .init(currencies: country.currencies)
        languages = .init(languages: country.languages)
        borders = .init(codes: country.borderCodes, neighbors: details.neighbors)
    }
}

private extension CountryDetailViewState.Fact {
    /// The population in short, with the whole number under it when the
    /// short form leaves digits out.
    static func population(_ population: Int) -> Self {
        let short = population.formatted(.number.notation(.compactName).precision(.fractionLength(0 ... 1)))
        let whole = population.formatted()
        return .init(
            id: "population",
            icon: .people,
            label: String(localized: .detailPopulation),
            value: short,
            detail: short == whole ? nil : whole
        )
    }

    static func capitals(_ capitals: [String]) -> Self {
        .init(
            id: "capitals",
            icon: .capital,
            // The label of one capital when there is none.
            label: String(localized: .detailCapitalsLabel(capitals: max(capitals.count, 1))),
            value: capitals.isEmpty ? notAvailable : capitals.formatted(.list(type: .and, width: .narrow)),
            detail: nil
        )
    }

    static func region(_ region: String) -> Self {
        .init(
            id: "region",
            icon: .globe,
            label: String(localized: .detailRegion),
            value: region.isEmpty ? notAvailable : region,
            detail: nil
        )
    }

    static func subregion(_ subregion: String?) -> Self {
        .init(
            id: "subregion",
            icon: .pin,
            label: String(localized: .detailSubregion),
            value: subregion ?? notAvailable,
            detail: nil
        )
    }

    /// What a tile says for a fact the API does not give.
    static var notAvailable: String {
        String(localized: .detailNotAvailable)
    }
}

private extension CountryDetailViewState.Section where Item == CountryDetailViewState.Currency {
    init(currencies: [CountriesDomain.Currency]) {
        title = String(localized: .detailCurrenciesTitle(currencies: currencies.count))
        items = currencies.enumerated().map { index, currency in
            let symbol = currency.symbol?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return CountryDetailViewState.Currency(
                symbol: symbol.isEmpty ? currency.code : symbol,
                name: currency.name,
                code: currency.code,
                position: StyleCardRowPosition(index: index, count: currencies.count)
            )
        }
        note = currencies.isEmpty ? String(localized: .detailNotAvailable) : nil
    }
}

private extension CountryDetailViewState.Section where Item == String {
    init(languages: [String]) {
        title = String(localized: .detailLanguagesTitle(languages: languages.count))
        items = languages
        note = languages.isEmpty ? String(localized: .detailNotAvailable) : nil
    }
}

private extension CountryDetailViewState.Section where Item == CountryDetailViewState.Border {
    /// The bordering countries in alphabetical order. A code the list does
    /// not hold is shown as the code, without a flag. Accents and case do not
    /// count in the order.
    init(codes: [String], neighbors: [Country]) {
        let known = Dictionary(neighbors.map { ($0.code, $0) }) { first, _ in first }
        let entries = codes
            .map { code -> (code: String, name: String, country: Country?) in
                let country = known[code]
                return (code, country?.commonName ?? code, country)
            }
            .sorted { Self.sortKey(of: $0.name) < Self.sortKey(of: $1.name) }

        title = String(localized: .detailBordersTitle(codes.count))
        items = entries.enumerated().map { index, entry in
            CountryDetailViewState.Border(
                code: entry.code,
                name: entry.name,
                flagEmoji: entry.country?.flagEmoji,
                position: StyleCardRowPosition(index: index, count: entries.count)
            )
        }
        note = codes.isEmpty ? String(localized: .detailNoBorders) : nil
    }

    static func sortKey(of name: String) -> String {
        name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }
}
