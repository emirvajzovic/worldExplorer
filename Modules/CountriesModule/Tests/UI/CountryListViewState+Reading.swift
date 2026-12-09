import CountriesDomain
import Foundation
@testable import CountriesUI

/// What a test reads off the state, and the presentation objects it expects there.
extension CountryListViewState {
    /// The lines of the list, from top to bottom.
    var items: [Item] {
        guard case let .countries(items, _) = content else { return [] }
        return items
    }

    /// The letters of the index at the edge of the list.
    var indexTitles: [String] {
        guard case let .countries(_, indexTitles) = content else { return [] }
        return indexTitles
    }

    /// The headings of the list, from top to bottom.
    var sectionTitles: [String] {
        items.compactMap { item -> String? in
            guard case let .header(title) = item else { return nil }
            return title
        }
    }

    /// The countries on screen, from top to bottom.
    var rows: [Row] {
        items.compactMap { item -> Row? in
            guard case let .country(row, _) = item else { return nil }
            return row
        }
    }

    /// The names of the countries on screen, from top to bottom.
    var names: [String] {
        rows.map(\.name)
    }

    /// The names of the countries under each heading.
    var titlesAndNames: [String: [String]] {
        var result: [String: [String]] = [:]
        var heading = ""
        for item in items {
            switch item {
            case let .header(title):
                heading = title
                result[title] = []
            case let .country(row, _):
                result[heading, default: []].append(row.name)
            }
        }
        return result
    }

    var favoriteNames: [String] {
        rows.filter(\.isFavorite).map(\.name)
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

    static var noSearchResults: CountryListViewState.Message {
        CountryListViewState.Message(
            icon: .search,
            title: String(localized: .searchEmptyTitle),
            text: String(localized: .searchEmptyMessage),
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

    static var incompleteList: CountryListViewState.Banner {
        CountryListViewState.Banner(
            icon: .info,
            title: String(localized: .bannerIncompleteTitle),
            message: String(localized: .bannerIncompleteMessage)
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
