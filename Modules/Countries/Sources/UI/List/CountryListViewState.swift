import MVVM
import StyleGuide

/// What the country list shows: presentation objects, ready to draw.
///
/// It holds no domain data and works nothing out. ``CountryListViewModel``
/// keeps the domain's data and maps it into this.
struct CountryListViewState: ViewState, Equatable {
    let screenTitle: String
    let searchPrompt: String
    var filters: [FilterOption]
    /// What the list says about its own age when it could not be refreshed.
    var banner: Banner?
    var content: Content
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

    /// The countries whose names start with one letter.
    struct Section: Equatable, Identifiable {
        let title: String
        let rows: [Row]

        var id: String {
            title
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
        case countries([Section])
        case message(Message)
        /// A search found nothing.
        case noSearchResults
    }
}
