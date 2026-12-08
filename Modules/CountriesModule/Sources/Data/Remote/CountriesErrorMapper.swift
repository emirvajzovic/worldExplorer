import CountriesDomain
import Foundation
import Networking

/// Turns what the network layer throws into what the feature understands.
enum CountriesErrorMapper {
    /// - Returns: a ``CountriesError``, or a `CancellationError` when the
    ///   request was cancelled.
    static func map(_ error: any Error) -> any Error {
        if error is CancellationError {
            return error
        }
        if let error = error as? CountriesError {
            return error
        }
        if let error = error as? URLError {
            return mapConnection(error)
        }
        if let error = error as? NetworkError {
            return mapNetwork(error)
        }
        if let error = error as? DecodingError {
            return CountriesError(reason: .invalidResponse, detail: detail(of: error))
        }
        return CountriesError.unexpected(error)
    }

    // MARK: - Connection

    /// The failures that mean the device did not reach the server.
    private static let connectionCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .timedOut,
        .cannotFindHost,
        .cannotConnectToHost,
        .dnsLookupFailed,
        .dataNotAllowed,
        .internationalRoamingOff,
    ]

    private static func mapConnection(_ error: URLError) -> any Error {
        if error.code == .cancelled {
            return CancellationError()
        }
        return CountriesError(
            reason: connectionCodes.contains(error.code) ? .offline : .invalidResponse,
            detail: "\(error.localizedDescription) (\(error.code.rawValue))"
        )
    }

    // MARK: - Server

    private static func mapNetwork(_ error: NetworkError) -> any Error {
        switch error {
        case let .serverError(statusCode):
            return CountriesError(
                reason: statusCode == 401 ? .unauthorized : .server,
                detail: "HTTP \(statusCode)"
            )
        case let .unknownError(underlying), let .decodingError(underlying):
            return map(underlying)
        case .invalidURL, .noData, .encodingError:
            return CountriesError.unexpected(error)
        }
    }

    // MARK: - Decoding

    private static func detail(of error: DecodingError) -> String {
        switch error {
        case let .keyNotFound(_, context):
            return context.debugDescription
        case let .valueNotFound(_, context):
            return context.debugDescription
        case let .typeMismatch(_, context):
            return context.debugDescription
        case let .dataCorrupted(context):
            return context.debugDescription
        @unknown default:
            return String(describing: error)
        }
    }
}
