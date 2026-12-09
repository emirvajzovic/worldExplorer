import Foundation

/// Where the picture of a country's flag is: the flag service of the REST
/// Countries API, which needs no key.
///
/// The service has renditions of a few fixed widths, and knows a country by
/// its two-letter code in lower case; any other width or spelling is refused.
enum FlagImage {
    private static let base = "https://flags.restcountries.com/v5"
    /// The width the detail's header asks for; the bar's small copy of the
    /// header is downsampled from the same picture.
    private static let width = "w640"

    /// The picture of the flag of the country with the two-letter code; nil
    /// when the code is not known.
    static func url(alpha2Code: String) -> URL? {
        let code = alpha2Code.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !code.isEmpty else { return nil }
        return URL(string: "\(base)/\(width)/\(code).png")
    }
}
