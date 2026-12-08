import CountriesDomain
import CountriesTestSupport
import Foundation
import StyleGuide
import Testing
@testable import CountriesUI

struct PresentationTests {
    // MARK: - Failure

    @Test func anOfflineFailureShowsTheOfflineIconAndAsksToCheckTheConnection() {
        #expect(CountriesError.offline.icon == .offline)
        #expect(String(localized: CountriesError.offline.message) == "Check your connection, then try again.")
    }

    @Test func aRejectedKeyIsExplained() {
        #expect(CountriesError.unauthorized.icon == .info)
        #expect(String(localized: CountriesError.unauthorized.message)
            == "The server didn’t accept the API key. Check the key, then try again.")
    }

    @Test(arguments: [CountriesError.server, CountriesError(reason: .invalidResponse, detail: "broken")])
    func aFailureOfTheServerIsExplained(error: CountriesError) {
        #expect(error.icon == .info)
        #expect(String(localized: error.message) == "The server couldn’t send the countries. Try again in a moment.")
    }

    @Test func aCountryNobodyHasIsExplained() {
        let error = CountriesError(reason: .notFound, detail: "codes.alpha_3/XXX")

        #expect(error.icon == .search)
        #expect(String(localized: error.message) == "This country couldn’t be found.")
    }

    // MARK: - Flag

    @Test func aFlagIsAskedForByItsLowerCaseCodeInTheWidthOfItsPlace() {
        #expect(FlagImage.url(alpha2Code: "DE", width: .large)?.absoluteString
            == "https://flags.restcountries.com/v5/w640/de.png")
        #expect(FlagImage.url(alpha2Code: "fr", width: .small)?.absoluteString
            == "https://flags.restcountries.com/v5/w160/fr.png")
    }

    @Test func aCountryWithoutATwoLetterCodeHasNoFlagPicture() {
        #expect(FlagImage.url(alpha2Code: "", width: .small) == nil)
        #expect(FlagImage.url(alpha2Code: "  ", width: .large) == nil)
    }

    // MARK: - Index

    @Test(arguments: [
        (-20.0, "A"), (0.0, "A"), (9.9, "A"), (10.0, "B"), (25.0, "C"), (29.9, "C"), (30.0, "C"), (400.0, "C"),
    ])
    func theIndexFindsTheLetterUnderTheFinger(offset: Double, expected: String) {
        #expect(SectionIndexView.title(at: offset, height: 30, in: ["A", "B", "C"]) == expected)
    }

    @Test func anIndexWithoutLettersOrHeightFindsNothing() {
        #expect(SectionIndexView.title(at: 10, height: 30, in: []) == nil)
        #expect(SectionIndexView.title(at: 10, height: 0, in: ["A"]) == nil)
    }
}
