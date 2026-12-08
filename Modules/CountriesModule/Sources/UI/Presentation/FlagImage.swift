import Foundation

/// Where the picture of a country's flag is: the flag service of the REST
/// Countries API, which needs no key.
///
/// The service has renditions of a few fixed widths, and knows a country by
/// its two-letter code in lower case; any other width or spelling is refused.
enum FlagImage {
    /// The widths the app asks for.
    enum Width: String {
        /// Beside a name, in a row or a bar.
        case small = "w160"
        /// The top of a detail screen.
        case large = "w640"
    }

    private static let base = "https://flags.restcountries.com/v5"

    /// The picture of the flag of the country with the two-letter code; nil
    /// when the code is not known.
    static func url(alpha2Code: String, width: Width) -> URL? {
        let code = alpha2Code.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !code.isEmpty else { return nil }
        return URL(string: "\(base)/\(width.rawValue)/\(code).png")
    }
}
