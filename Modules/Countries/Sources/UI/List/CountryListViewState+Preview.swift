#if DEBUG
    import Foundation
    import StyleGuide

    /// The states of the wireframes, for the previews.
    extension CountryListViewState {
        static let previewLoading = preview(content: .loading)

        static let previewEmpty = preview(content: .message(Message(
            icon: .globe,
            title: String(localized: .emptyCountriesTitle),
            text: String(localized: .emptyCountriesMessage),
            detail: nil,
            actionTitle: String(localized: .actionReload)
        )))

        static let previewList = preview(content: .countries(previewSections))

        static let previewFavorites = preview(
            selected: .favorites,
            content: .countries([Section(title: "A", rows: [row("AND", "Andorra", "Europe", "🇦🇩", isFavorite: true)])])
        )

        static let previewNoFavorites = preview(selected: .favorites, content: .message(Message(
            icon: .star,
            title: String(localized: .emptyFavoritesTitle),
            text: String(localized: .emptyFavoritesMessage),
            detail: nil,
            actionTitle: nil
        )))

        static let previewOfflineSaved = preview(
            banner: Banner(
                icon: .offline,
                title: String(localized: .bannerOfflineTitle),
                message: String(localized: .bannerOfflineMessage)
            ),
            content: .countries(previewSections)
        )

        static let previewSearchResults = preview(content: .countries([
            Section(title: "A", rows: [
                row("AFG", "Afghanistan", "Asia", "🇦🇫"),
                row("AND", "Andorra", "Europe", "🇦🇩", isFavorite: true),
                row("AGO", "Angola", "Africa", "🇦🇴"),
            ]),
            Section(title: "C", rows: [row("CAN", "Canada", "Americas", "🇨🇦")]),
        ]))

        static let previewNoMatches = preview(content: .noSearchResults)

        static let previewFailedOffline = preview(content: .message(failure(
            icon: .offline,
            text: String(localized: .errorOfflineMessage),
            detail: "The Internet connection appears to be offline. (-1009)"
        )))

        static let previewFailedServer = preview(content: .message(failure(
            icon: .info,
            text: String(localized: .errorServerMessage),
            detail: "HTTP 503"
        )))

        // MARK: - Parts

        private enum SelectedFilter {
            case all
            case favorites
        }

        private static func preview(
            selected: SelectedFilter = .all,
            banner: Banner? = nil,
            content: Content
        ) -> CountryListViewState {
            CountryListViewState(
                screenTitle: String(localized: .countriesTitle),
                searchPrompt: String(localized: .searchPrompt),
                filters: [
                    FilterOption(
                        id: "all",
                        title: String(localized: .filterAll),
                        icon: nil,
                        isSelected: selected == .all
                    ),
                    FilterOption(
                        id: "favorites",
                        title: String(localized: .filterFavorites),
                        icon: .starFilled,
                        isSelected: selected == .favorites
                    ),
                ],
                banner: banner,
                content: content
            )
        }

        private static func failure(icon: Icon, text: String, detail: String) -> Message {
            Message(
                icon: icon,
                title: String(localized: .errorTitle),
                text: text,
                detail: detail,
                actionTitle: String(localized: .actionTryAgain)
            )
        }

        private static let previewSections: [Section] = [
            Section(title: "A", rows: [
                row("AFG", "Afghanistan", "Asia", "🇦🇫"),
                row("ALA", "Åland Islands", "Europe", "🇦🇽"),
                row("ALB", "Albania", "Europe", "🇦🇱"),
                row("DZA", "Algeria", "Africa", "🇩🇿"),
                row("ASM", "American Samoa", "Oceania", "🇦🇸"),
                row("AND", "Andorra", "Europe", "🇦🇩", isFavorite: true),
                row("AGO", "Angola", "Africa", "🇦🇴"),
                row("ATG", "Antigua and Barbuda", "Americas", "🇦🇬"),
            ]),
            Section(title: "B", rows: [row("BIH", "Bosnia and Herzegovina", "Europe", "🇧🇦")]),
            Section(title: "C", rows: [row("CAN", "Canada", "Americas", "🇨🇦")]),
            Section(title: "D", rows: [row("COD", "Democratic Republic of the Congo", "Africa", "🇨🇩")]),
            Section(title: "G", rows: [row("DEU", "Germany", "Europe", "🇩🇪")]),
            Section(title: "N", rows: [row("NER", "Niger", "Africa", "🇳🇪")]),
            Section(title: "Z", rows: [row("ZWE", "Zimbabwe", "Africa", "🇿🇼")]),
        ]

        private static func row(
            _ code: String,
            _ name: String,
            _ region: String,
            _ flag: String,
            isFavorite: Bool = false
        ) -> Row {
            Row(code: code, name: name, region: region, flagEmoji: flag, isFavorite: isFavorite)
        }
    }
#endif
