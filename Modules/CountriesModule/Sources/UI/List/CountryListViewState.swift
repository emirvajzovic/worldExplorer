import MVVM
import StyleGuide

/// What the country list shows: presentation objects, ready to draw.
///
/// It holds no domain data and works nothing out. ``CountryListViewModel``
/// keeps the domain's data and maps it into this.
struct CountryListViewState: ViewState, Equatable {
    let screenTitle: String
    let searchPrompt: String
    /// What VoiceOver reads for the loading indicator.
    let loadingAccessibilityLabel: String
    /// What VoiceOver reads for the star of a favorite country, after the
    /// country's name and region.
    let favoriteAccessibilityLabel: String
    /// What VoiceOver reads for the small indicator beside the filters.
    let searchingAccessibilityLabel: String
    var filters: [FilterOption]
    /// What the list says about its own age when it could not be refreshed.
    var banner: Banner?
    var content: Content
    /// A pull to refresh is still being answered: the list keeps its spinner.
    var isRefreshing = false
    /// The small indicator beside the filters is shown: the server has not
    /// yet answered for the text in the search field, and the list shows
    /// what the device matched in the meantime.
    var showsSearchIndicator = false
}

// MARK: - Presentation objects

extension CountryListViewState {
    /// One chip above the list.
    struct FilterOption: Equatable, Identifiable {
        let id: String
        let title: String
        let icon: Icon?
        let isSelected: Bool
    }

    struct Banner: Equatable {
        let icon: Icon
        let title: String
        let message: String
    }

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

    /// One line of the list: the heading of a letter, or a country under it.
    ///
    /// The list is flat — headings and countries are rows of one sequence — so
    /// a heading scrolls away with its countries, and the index at the edge
    /// can ask for a heading by its letter.
    enum Item: Equatable, Identifiable {
        case header(title: String)
        /// A country, and where it stands in the card of its letter.
        case country(Row, position: StyleCardRowPosition)

        /// The letter of a heading, the code of a country.
        var id: String {
            switch self {
            case let .header(title):
                title
            case let .country(row, _):
                row.id
            }
        }
    }

    /// What stands in for the countries when there are none to show: an icon,
    /// a title, a sentence, optionally a line of technical detail and the
    /// title of the one thing to do about it.
    struct Message: Equatable {
        let icon: Icon
        let title: String
        let text: String
        let detail: String?
        let actionTitle: String?
    }

    enum Content: Equatable {
        case loading
        /// The lines of the list, and the letters of the index at its edge.
        case countries([Item], indexTitles: [String])
        case message(Message)
    }
}
