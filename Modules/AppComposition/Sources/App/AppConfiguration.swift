import Foundation

/// What the build told the app: the key for the REST Countries API.
///
/// The key comes from the `REST_COUNTRIES_API_KEY` build setting, through
/// `Config/Info.plist`. Without one the app uses the service's public demo
/// key, which answers every request with one sample country.
public struct AppConfiguration: Equatable, Sendable {
    /// Where the REST Countries API lives. Every request's path starts here.
    static let apiBaseURL = URL(string: "https://api.restcountries.com")
    /// The public demo key of the REST Countries API.
    static let demoAPIKey = "rc_live_demo"
    /// The Info.plist entry the build writes the key into.
    static let apiKeyInfoKey = "RESTCountriesAPIKey"

    let apiKey: String

    /// Whether the app runs on the demo key.
    var isDemoMode: Bool {
        apiKey == Self.demoAPIKey
    }

    /// - Parameter configuredAPIKey: the key as the build delivered it. Nothing,
    ///   white space, or a build setting that was never filled in means no key.
    init(configuredAPIKey: String?) {
        let key = configuredAPIKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let isMissing = key.isEmpty || key.hasPrefix("$(")
        apiKey = isMissing ? Self.demoAPIKey : key
    }

    public init(infoDictionary: [String: Any]?) {
        self.init(configuredAPIKey: infoDictionary?[Self.apiKeyInfoKey] as? String)
    }
}
