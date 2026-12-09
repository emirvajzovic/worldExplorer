import CountriesDomain
import CountriesTestSupport
import Testing

/// The rule by which a list of countries is searched on the device.
struct CountryNameTests {
    private static let greece = Country.fixture("GRC", name: "Greece", officialName: "Hellenic Republic")

    @Test func aPartOfTheCommonNameIsFound() {
        #expect(Country.germany.nameContains("erma"))
        #expect(Country.niger.nameContains("ger"))
    }

    @Test func theCaseOfTheTextDoesNotCount() {
        #expect(Country.germany.nameContains("GERM"))
    }

    @Test func accentsDoNotCount() {
        #expect(Country.aland.nameContains("aland"))
    }

    @Test func theOfficialNameIsSearchedToo() {
        #expect(Self.greece.nameContains("hellenic"))
    }

    @Test func aNameWithoutTheTextIsNotFound() {
        #expect(!Country.canada.nameContains("ger"))
        #expect(!Self.greece.nameContains("zzz"))
    }
}
