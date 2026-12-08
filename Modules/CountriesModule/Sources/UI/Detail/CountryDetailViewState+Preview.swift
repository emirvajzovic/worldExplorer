#if DEBUG
    import Foundation
    import StyleGuide

    /// The states of the wireframes, for the previews.
    extension CountryDetailViewState {
        static let previewGermany = preview(content: .details(germany))

        static let previewSwitzerland = preview(content: .details(Details(
            header: header("CH", "🇨🇭", "Switzerland", "Swiss Confederation"),
            facts: facts(
                population: ("8.7M", "8,654,622"),
                capitals: ["Bern"],
                region: "Europe",
                subregion: "Western Europe"
            ),
            currencies: currencies([("Fr.", "Swiss franc", "CHF")]),
            languages: languages(["French", "Swiss German", "Italian", "Romansh"]),
            borders: borders([
                ("AUT", "Austria", "AT", "🇦🇹"),
                ("FRA", "France", "FR", "🇫🇷"),
                ("DEU", "Germany", "DE", "🇩🇪"),
                ("ITA", "Italy", "IT", "🇮🇹"),
                ("LIE", "Liechtenstein", "LI", "🇱🇮"),
            ])
        )))

        /// A country with no land borders and no subregion.
        static let previewIsland = preview(content: .details(Details(
            header: header("BV", "🇧🇻", "Bouvet Island", "Bouvet Island"),
            facts: facts(population: ("0", nil), capitals: [], region: "Antarctic", subregion: nil),
            currencies: currencies([("kr", "Norwegian krone", "NOK")]),
            languages: languages(["Norwegian"]),
            borders: borders([])
        )))

        static let previewRefreshing = preview(content: .details(germany), showsRefreshIndicator: true)

        static let previewOfflineSaved = preview(
            banner: Banner(
                icon: .offline,
                title: String(localized: .bannerOfflineTitle),
                message: String(localized: .detailBannerSavedMessage)
            ),
            content: .details(germany)
        )

        static let previewLoading = preview(title: nil, content: .loading)

        static let previewFailedOffline = preview(title: nil, content: .message(Message(
            icon: .offline,
            title: String(localized: .detailErrorTitle),
            text: String(localized: .errorOfflineMessage),
            detail: "The Internet connection appears to be offline. (-1009)",
            actionTitle: String(localized: .actionTryAgain)
        )))

        // MARK: - Parts

        private static let germany = Details(
            header: header("DE", "🇩🇪", "Germany", "Federal Republic of Germany"),
            facts: facts(
                population: ("83.2M", "83,240,525"),
                capitals: ["Berlin"],
                region: "Europe",
                subregion: "Western Europe"
            ),
            currencies: currencies([("€", "Euro", "EUR")]),
            languages: languages(["German"]),
            borders: borders([
                ("AUT", "Austria", "AT", "🇦🇹"),
                ("BEL", "Belgium", "BE", "🇧🇪"),
                ("CZE", "Czechia", "CZ", "🇨🇿"),
                ("DNK", "Denmark", "DK", "🇩🇰"),
                ("FRA", "France", "FR", "🇫🇷"),
                ("LUX", "Luxembourg", "LU", "🇱🇺"),
                ("NLD", "Netherlands", "NL", "🇳🇱"),
                ("POL", "Poland", "PL", "🇵🇱"),
                ("CHE", "Switzerland", "CH", "🇨🇭"),
            ])
        )

        private static func preview(
            title: String? = "Germany",
            banner: Banner? = nil,
            content: Content,
            showsRefreshIndicator: Bool = false
        ) -> CountryDetailViewState {
            CountryDetailViewState(
                loadingAccessibilityLabel: String(localized: .detailLoading),
                refreshingAccessibilityLabel: String(localized: .detailRefreshing),
                title: title,
                favorite: FavoriteButton(icon: .starFilled, accessibilityLabel: String(localized: .favoriteRemove)),
                banner: banner,
                content: content,
                showsRefreshIndicator: showsRefreshIndicator
            )
        }

        private static func flag(_ alpha2Code: String, _ emoji: String, _ width: FlagImage.Width) -> Flag {
            Flag(imageURL: FlagImage.url(alpha2Code: alpha2Code, width: width), emoji: emoji)
        }

        private static func header(_ alpha2Code: String, _ emoji: String, _ name: String, _ officialName: String) -> Header {
            Header(flag: flag(alpha2Code, emoji, .large), name: name, officialName: officialName)
        }

        private static func facts(
            population: (short: String, whole: String?),
            capitals: [String],
            region: String,
            subregion: String?
        ) -> [Fact] {
            let notAvailable = String(localized: .detailNotAvailable)
            return [
                fact("population", .people, String(localized: .detailPopulation), population.short, population.whole),
                fact(
                    "capitals",
                    .capital,
                    String(localized: .detailCapitalsLabel(capitals: max(capitals.count, 1))),
                    capitals.isEmpty ? notAvailable : capitals.formatted(.list(type: .and, width: .narrow))
                ),
                fact("region", .globe, String(localized: .detailRegion), region),
                fact("subregion", .pin, String(localized: .detailSubregion), subregion ?? notAvailable),
            ]
        }

        private static func fact(_ id: String, _ icon: Icon, _ label: String, _ value: String, _ detail: String? = nil) -> Fact {
            Fact(id: id, icon: icon, label: label, value: value, detail: detail)
        }

        private static func currencies(_ currencies: [(symbol: String, name: String, code: String)]) -> Section<Currency> {
            Section(
                title: String(localized: .detailCurrenciesTitle(currencies: currencies.count)),
                items: currencies.enumerated().map { index, currency in
                    Currency(
                        symbol: currency.symbol,
                        name: currency.name,
                        code: currency.code,
                        position: StyleCardRowPosition(index: index, count: currencies.count)
                    )
                },
                note: nil
            )
        }

        private static func languages(_ languages: [String]) -> Section<String> {
            Section(
                title: String(localized: .detailLanguagesTitle(languages: languages.count)),
                items: languages,
                note: nil
            )
        }

        private static func borders(
            _ borders: [(code: String, name: String, alpha2Code: String, emoji: String)]
        ) -> Section<Border> {
            Section(
                title: String(localized: .detailBordersTitle(borders.count)),
                items: borders.enumerated().map { index, border in
                    Border(
                        code: border.code,
                        name: border.name,
                        flag: flag(border.alpha2Code, border.emoji, .small),
                        position: StyleCardRowPosition(index: index, count: borders.count)
                    )
                },
                note: borders.isEmpty ? String(localized: .detailNoBorders) : nil
            )
        }
    }
#endif
