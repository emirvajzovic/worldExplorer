import Cache
import CountriesDomain
import Foundation
import StyleGuide
import SwiftUI
import Testing
@testable import worldExplorer

/// The project is put together correctly: configuration reaches the app, the
/// local packages and the feature module link, and package resources are in
/// the app bundle.
@MainActor
struct FoundationSmokeTests {
    @Test func infoPlistExposesConfiguration() {
        let info = Bundle.main.infoDictionary
        #expect(info?["RESTCountriesAPIKey"] is String)
    }

    @Test func packagesLinkAndPersistAcrossInstances() async {
        let directory = "tests.\(UUID().uuidString)"
        let cache = StandardCache(storage: FileStorage(directory: directory, storageDirectory: .temporary))
        await cache.insert(Data([1, 2, 3]), forKey: "k")

        let reopened = StandardCache(storage: FileStorage(directory: directory, storageDirectory: .temporary))
        let value: Data? = await reopened.value(forKey: "k")
        #expect(value == Data([1, 2, 3]))

        await cache.removeAll()
    }

    /// A colour from the style guide's asset catalog has its design value, so
    /// the package's resources travelled into the app bundle.
    @Test func styleGuideResourcesAreEmbeddedInTheApp() {
        var environment = EnvironmentValues()
        environment.colorScheme = .light
        let accent = Palette.accent.color.resolve(in: environment)
        let channels = [accent.red, accent.green, accent.blue].map { Int(($0 * 255).rounded()) }
        #expect(channels == [0x0E, 0x74, 0x90])
    }

    @Test func featureModuleIsLinked() {
        #expect(CountriesConfiguration(isDemoMode: true).isDemoMode)
    }
}
