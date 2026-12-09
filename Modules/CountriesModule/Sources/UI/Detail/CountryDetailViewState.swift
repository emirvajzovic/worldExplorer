import Foundation
import MVVM
import StyleGuide

/// What the detail screen of a country shows: presentation objects, ready to
/// draw.
///
/// It holds no domain data and works nothing out. ``CountryDetailViewModel``
/// keeps the domain's data and maps it into this.
struct CountryDetailViewState: ViewState, Equatable {
    /// What VoiceOver reads for the loading indicator.
    let loadingAccessibilityLabel: String
    /// What VoiceOver reads for the small indicator beside the header.
    let refreshingAccessibilityLabel: String
    /// The country's name, for the navigation bar and the back button of the
    /// screen above; nil until it is known.
    var title: String?
    /// The star in the navigation bar; nil until the favorites were read.
    var favorite: FavoriteButton?
    /// What the screen says when the server could not be asked for the
    /// country that is shown.
    var banner: Banner?
    var content: Content
    /// The small indicator beside the header is shown: the country is shown
    /// as the device holds it, and the server has not answered yet.
    var showsRefreshIndicator = false
    /// Each new value asks again for a flag's picture that could not be had.
    var imageRetry = 0
}

// MARK: - Presentation objects

extension CountryDetailViewState {
    /// The star that marks the country as a favorite, or takes the mark away.
    struct FavoriteButton: Equatable {
        let icon: Icon
        /// What the star does when it is tapped, for VoiceOver.
        let accessibilityLabel: String
    }

    struct Banner: Equatable {
        let icon: Icon
        let title: String
        let message: String
    }

    /// A flag: its picture, and the emoji shown while the picture loads or
    /// when it cannot.
    struct Flag: Equatable {
        let imageURL: URL?
        let emoji: String
    }

    /// The top of the screen, and the bar once it has scrolled away.
    struct Header: Equatable {
        let flag: Flag
        let name: String
        let officialName: String
    }

    /// One tile of the grid of facts.
    struct Fact: Equatable, Identifiable {
        let id: String
        let icon: Icon
        let label: String
        let value: String
        let detail: String?
    }

    struct Currency: Equatable, Identifiable {
        /// What stands in the badge: the symbol, or the code without one.
        let symbol: String
        let name: String
        let code: String
        let position: StyleCardRowPosition

        var id: String {
            code
        }
    }

    /// A bordering country, led by the emoji of its flag as the list's rows
    /// are.
    struct Border: Equatable, Identifiable {
        let code: String
        let name: String
        /// Nil for a country the saved list does not hold.
        let flagEmoji: String?
        let position: StyleCardRowPosition

        var id: String {
            code
        }
    }

    /// A titled card of the screen.
    struct Section<Item: Equatable & Sendable>: Equatable, Sendable {
        let title: String
        let items: [Item]
        /// What the card says instead when there is nothing to list.
        let note: String?
    }

    /// Everything the screen shows about the country.
    struct Details: Equatable {
        let header: Header
        let facts: [Fact]
        let currencies: Section<Currency>
        let languages: Section<String>
        let borders: Section<Border>
    }

    /// What stands in for the country when there is none to show: an icon, a
    /// title, a sentence, optionally a line of technical detail and the title
    /// of the one thing to do about it.
    struct Message: Equatable {
        let icon: Icon
        let title: String
        let text: String
        let detail: String?
        let actionTitle: String?
    }

    enum Content: Equatable {
        case loading
        case details(Details)
        case message(Message)
    }
}
