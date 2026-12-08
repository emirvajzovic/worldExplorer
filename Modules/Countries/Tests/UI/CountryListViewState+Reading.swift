import CountriesDomain
import Foundation
@testable import CountriesUI

/// What a test reads off the state, and the presentation objects it expects there.
extension CountryListViewState {
    var sections: [Section] {
        guard case let .countries(sections) = content else { return [] }
        return sections
    }

    var sectionTitles: [String] {
        sections.map(\.title)
    }

    /// The names of the countries on screen, from top to bottom.
    var names: [String] {
        sections.flatMap(\.rows).map(\.name)
    }

    var titlesAndNames: [String: [String]] {
        Dictionary(uniqueKeysWithValues: sections.map { ($0.title, $0.rows.map(\.name)) })
    }

    var favoriteNames: [String] {
        sections.flatMap(\.rows).filter(\.isFavorite).map(\.name)
    }

    var selectedFilterID: String? {
        filters.first(where: \.isSelected)?.id
    }
}

extension CountryListViewState.Message {
    static var noCountries: CountryListViewState.Message {
        CountryListViewState.Message(
            icon: .globe,
            title: String(localized: .emptyCountriesTitle),
            text: String(localized: .emptyCountriesMessage),
            detail: nil,
            actionTitle: String(localized: .actionReload)
        )
    }

    static var noFavorites: CountryListViewState.Message {
        CountryListViewState.Message(
            icon: .star,
            title: String(localized: .emptyFavoritesTitle),
            text: String(localized: .emptyFavoritesMessage),
            detail: nil,
            actionTitle: nil
        )
    }

    static func failure(_ error: CountriesError) -> CountryListViewState.Message {
        CountryListViewState.Message(
            icon: error.icon,
            title: String(localized: .errorTitle),
            text: String(localized: error.message),
            detail: error.detail,
            actionTitle: String(localized: .actionTryAgain)
        )
    }
}

extension CountryListViewState.Banner {
    static var offline: CountryListViewState.Banner {
        CountryListViewState.Banner(
            icon: .offline,
            title: String(localized: .bannerOfflineTitle),
            message: String(localized: .bannerOfflineMessage)
        )
    }

    static var refreshFailed: CountryListViewState.Banner {
        CountryListViewState.Banner(
            icon: .info,
            title: String(localized: .bannerRefreshFailedTitle),
            message: String(localized: .bannerRefreshFailedMessage)
        )
    }
}
