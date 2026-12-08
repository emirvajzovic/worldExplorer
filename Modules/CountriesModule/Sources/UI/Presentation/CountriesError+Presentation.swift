import CountriesDomain
import Foundation
import StyleGuide

/// How a failure is shown on the error screen.
extension CountriesError {
    var icon: Icon {
        switch reason {
        case .offline:
            return .offline
        case .notFound:
            return .search
        case .unauthorized, .server, .invalidResponse:
            return .info
        }
    }

    var message: LocalizedStringResource {
        switch reason {
        case .offline:
            return .errorOfflineMessage
        case .unauthorized:
            return .errorUnauthorizedMessage
        case .server, .invalidResponse:
            return .errorServerMessage
        case .notFound:
            return .errorNotFoundMessage
        }
    }
}
