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

    // MARK: - Saved date

    /// The design: "Showing countries saved today at 09:41."
    @Test func aListSavedTodayReadsAsTodayWithItsTime() throws {
        let morning = try #require(Calendar.current.date(bySettingHour: 9, minute: 41, second: 0, of: Date()))

        let text = SavedDateText.text(for: morning, locale: Locale(identifier: "en_GB"))

        #expect(text.lowercased().hasPrefix("today"))
        #expect(text.hasSuffix("09:41"))
    }

    @Test func anOlderListReadsAsItsDateWithItsTime() throws {
        let morning = try #require(Calendar.current.date(bySettingHour: 9, minute: 41, second: 0, of: Date()))
        let lastWeek = try #require(Calendar.current.date(byAdding: .day, value: -7, to: morning))

        let text = SavedDateText.text(for: lastWeek, locale: Locale(identifier: "en_GB"))

        #expect(!text.lowercased().contains("today"))
        #expect(text.hasSuffix("09:41"))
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
