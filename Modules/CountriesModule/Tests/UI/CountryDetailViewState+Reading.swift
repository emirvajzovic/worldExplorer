import CountriesDomain
import Foundation
@testable import CountriesUI

/// What a test reads off the detail state, and the presentation objects it
/// expects there.
extension CountryDetailViewState {
    /// Everything shown about the country; nil while there is none.
    var details: Details? {
        guard case let .details(details) = content else { return nil }
        return details
    }

    /// The message shown instead of the country; nil while there is none.
    var message: Message? {
        guard case let .message(message) = content else { return nil }
        return message
    }

    /// The country's name, as the header shows it.
    var name: String? {
        details?.header.name
    }

    var officialName: String? {
        details?.header.officialName
    }

    /// The tile of the fact with the id: population, capitals, region, subregion.
    func fact(_ id: String) -> Fact? {
        details?.facts.first { $0.id == id }
    }

    /// The names of the bordering countries, from top to bottom.
    var borderNames: [String] {
        details?.borders.items.map(\.name) ?? []
    }

    var isFavorite: Bool? {
        favorite.map { $0.icon == .starFilled }
    }
}

extension CountryDetailViewState.Message {
    static func failure(_ error: CountriesError) -> CountryDetailViewState.Message {
        CountryDetailViewState.Message(
            icon: error.icon,
            title: String(localized: .detailErrorTitle),
            text: String(localized: error.message),
            detail: error.detail,
            actionTitle: String(localized: .actionTryAgain)
        )
    }
}

extension CountryDetailViewState.Banner {
    static var offline: CountryDetailViewState.Banner {
        CountryDetailViewState.Banner(
            icon: .offline,
            title: String(localized: .bannerOfflineTitle),
            message: String(localized: .detailBannerSavedMessage)
        )
    }

    static var refreshFailed: CountryDetailViewState.Banner {
        CountryDetailViewState.Banner(
            icon: .info,
            title: String(localized: .detailBannerRefreshFailedTitle),
            message: String(localized: .detailBannerSavedMessage)
        )
    }
}
