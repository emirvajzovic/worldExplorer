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

        static let previewList = preview(content: countries(previewSections))

        static let previewFavorites = preview(
            selected: .favorites,
            content: countries([("A", [row("AND", "Andorra", "Europe", "🇦🇩", isFavorite: true)])])
        )

        static let previewNoFavorites = preview(selected: .favorites, content: .message(Message(
            icon: .star,
            title: String(localized: .emptyFavoritesTitle),
            text: String(localized: .emptyFavoritesMessage),
            detail: nil,
            actionTitle: nil
        )))

        static let previewIncomplete = preview(
            banner: Banner(
                icon: .info,
                title: String(localized: .bannerIncompleteTitle),
                message: String(localized: .bannerIncompleteMessage)
            ),
            content: countries(previewSections)
        )

        static let previewOfflineSaved = preview(
            banner: Banner(
                icon: .offline,
                title: String(localized: .bannerOfflineTitle),
                message: String(localized: .bannerOfflineMessage)
            ),
            content: countries(previewSections)
        )

        static let previewSearchResults = preview(content: countries([
            ("A", [
                row("AFG", "Afghanistan", "Asia", "🇦🇫"),
                row("AND", "Andorra", "Europe", "🇦🇩", isFavorite: true),
                row("AGO", "Angola", "Africa", "🇦🇴"),
            ]),
            ("C", [row("CAN", "Canada", "Americas", "🇨🇦")]),
        ]))

        /// What the list matched, while the server is still being asked.
        static let previewSearchPending = preview(
            content: countries([("C", [row("CAN", "Canada", "Americas", "🇨🇦")])]),
            showsSearchIndicator: true
        )

        static let previewNoMatches = preview(content: .message(Message(
            icon: .search,
            title: String(localized: .searchEmptyTitle),
            text: String(localized: .searchEmptyMessage),
            detail: nil,
            actionTitle: nil
        )))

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
            content: Content,
            showsSearchIndicator: Bool = false
        ) -> CountryListViewState {
            CountryListViewState(
                screenTitle: String(localized: .countriesTitle),
                searchPrompt: String(localized: .searchPrompt),
                loadingAccessibilityLabel: String(localized: .countriesLoading),
                favoriteAccessibilityLabel: String(localized: .rowFavorite),
                searchingAccessibilityLabel: String(localized: .searchInProgress),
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
                content: content,
                showsSearchIndicator: showsSearchIndicator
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

        private static let previewSections: [(title: String, rows: [Row])] = [
            ("A", [
                row("AFG", "Afghanistan", "Asia", "🇦🇫"),
                row("ALA", "Åland Islands", "Europe", "🇦🇽"),
                row("ALB", "Albania", "Europe", "🇦🇱"),
                row("DZA", "Algeria", "Africa", "🇩🇿"),
                row("ASM", "American Samoa", "Oceania", "🇦🇸"),
                row("AND", "Andorra", "Europe", "🇦🇩", isFavorite: true),
                row("AGO", "Angola", "Africa", "🇦🇴"),
                row("ATG", "Antigua and Barbuda", "Americas", "🇦🇬"),
            ]),
            ("B", [row("BIH", "Bosnia and Herzegovina", "Europe", "🇧🇦")]),
            ("C", [row("CAN", "Canada", "Americas", "🇨🇦")]),
            ("D", [row("COD", "Democratic Republic of the Congo", "Africa", "🇨🇩")]),
            ("G", [row("DEU", "Germany", "Europe", "🇩🇪")]),
            ("N", [row("NER", "Niger", "Africa", "🇳🇪")]),
            ("Z", [row("ZWE", "Zimbabwe", "Africa", "🇿🇼")]),
        ]

        /// The lines of the list for the letters and their countries.
        private static func countries(_ sections: [(title: String, rows: [Row])]) -> Content {
            let items = sections.flatMap { section in
                [Item.header(title: section.title)] + section.rows.enumerated().map { index, row in
                    .country(row, position: .init(index: index, count: section.rows.count))
                }
            }
            return .countries(items, indexTitles: sections.map(\.title))
        }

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
