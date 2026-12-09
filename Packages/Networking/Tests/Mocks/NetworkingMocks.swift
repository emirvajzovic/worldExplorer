// Hand-authored spies for the Networking module's protocols.
//
// `NetworkProvider` and `NetworkInterceptor` are `Sendable` with `async`
// requirements, so their mocks are `actor`s: read the recorded call state with
// `await`, and configure stubbed responses through the `set…` methods (an
// actor's stored state can't be assigned from outside, only read). These are
// authored Swift 6-clean — no `@unchecked`, no Sourcery.

import Foundation
import Networking

// MARK: - NetworkProviderMock

public actor NetworkProviderMock: NetworkProvider {
    public init() {}

    // MARK: request<T> -> T

    public private(set) var requestDecodableCallsCount = 0
    public var requestDecodableCalled: Bool { requestDecodableCallsCount > 0 }
    public private(set) var requestDecodableReceivedRequest: NetworkRequest?
    public private(set) var requestDecodableReceivedInvocations: [NetworkRequest] = []
    private var requestDecodableReturnValue: (any Sendable)?
    private var requestDecodableError: (any Error)?

    /// Stub the value returned by `request(_:) -> T`. It is cast to the caller's
    /// `T` at call time; a type mismatch surfaces as ``NetworkError/noData``.
    public func setRequestDecodableReturnValue(_ value: (any Sendable)?) { requestDecodableReturnValue = value }
    /// Stub an error thrown by `request(_:) -> T`.
    public func setRequestDecodableError(_ error: (any Error)?) { requestDecodableError = error }

    public func request<T: Decodable & Sendable>(_ request: NetworkRequest) async throws -> T {
        requestDecodableCallsCount += 1
        requestDecodableReceivedRequest = request
        requestDecodableReceivedInvocations.append(request)
        if let requestDecodableError { throw requestDecodableError }
        guard let value = requestDecodableReturnValue as? T else {
            throw NetworkError.noData
        }
        return value
    }

    // MARK: request -> Void

    public private(set) var requestVoidCallsCount = 0
    public var requestVoidCalled: Bool { requestVoidCallsCount > 0 }
    public private(set) var requestVoidReceivedRequest: NetworkRequest?
    public private(set) var requestVoidReceivedInvocations: [NetworkRequest] = []
    private var requestVoidError: (any Error)?

    /// Stub an error thrown by `request(_:) -> Void`.
    public func setRequestVoidError(_ error: (any Error)?) { requestVoidError = error }

    public func request(_ request: NetworkRequest) async throws {
        requestVoidCallsCount += 1
        requestVoidReceivedRequest = request
        requestVoidReceivedInvocations.append(request)
        if let requestVoidError { throw requestVoidError }
    }

    // MARK: get

    public private(set) var getCallsCount = 0
    public var getCalled: Bool { getCallsCount > 0 }
    public private(set) var getReceivedArguments: (url: String, headers: [String: String]?, queryParameters: [String: String]?)?
    public private(set) var getReceivedInvocations: [(url: String, headers: [String: String]?, queryParameters: [String: String]?)] = []
    private var getReturnValue = Data()
    private var getError: (any Error)?

    /// Stub the data returned by `get(url:headers:queryParameters:)`.
    public func setGetReturnValue(_ value: Data) { getReturnValue = value }
    /// Stub an error thrown by `get(url:headers:queryParameters:)`.
    public func setGetError(_ error: (any Error)?) { getError = error }

    public func get(url: String,
                    headers: [String: String]?,
                    queryParameters: [String: String]?) async throws -> Data
    {
        getCallsCount += 1
        getReceivedArguments = (url: url, headers: headers, queryParameters: queryParameters)
        getReceivedInvocations.append((url: url, headers: headers, queryParameters: queryParameters))
        if let getError { throw getError }
        return getReturnValue
    }
}

// MARK: - NetworkInterceptorMock

public actor NetworkInterceptorMock: NetworkInterceptor {
    public init() {}

    // MARK: adapt

    public private(set) var adaptCallsCount = 0
    public var adaptCalled: Bool { adaptCallsCount > 0 }
    public private(set) var adaptReceivedRequest: URLRequest?
    public private(set) var adaptReceivedInvocations: [URLRequest] = []
    private var adaptReturnValue: URLRequest?
    private var adaptError: (any Error)?

    /// Stub the request returned by `adapt(_:)`. When unset, the input is echoed back.
    public func setAdaptReturnValue(_ value: URLRequest?) { adaptReturnValue = value }
    /// Stub an error thrown by `adapt(_:)`.
    public func setAdaptError(_ error: (any Error)?) { adaptError = error }

    public func adapt(_ request: URLRequest) async throws -> URLRequest {
        adaptCallsCount += 1
        adaptReceivedRequest = request
        adaptReceivedInvocations.append(request)
        if let adaptError { throw adaptError }
        return adaptReturnValue ?? request
    }

    // MARK: retry

    public private(set) var retryCallsCount = 0
    public var retryCalled: Bool { retryCallsCount > 0 }
    public private(set) var retryReceivedArguments: (request: URLRequest, response: HTTPURLResponse, data: Data)?
    public private(set) var retryReceivedInvocations: [(request: URLRequest, response: HTTPURLResponse, data: Data)] = []
    private var retryReturnValue: URLRequest?
    private var retryError: (any Error)?

    /// Stub the request returned by `retry(_:dueTo:data:)`. When unset, retry gives up (`nil`).
    public func setRetryReturnValue(_ value: URLRequest?) { retryReturnValue = value }
    /// Stub an error thrown by `retry(_:dueTo:data:)`.
    public func setRetryError(_ error: (any Error)?) { retryError = error }

    public func retry(_ request: URLRequest, dueTo response: HTTPURLResponse, data: Data) async throws -> URLRequest? {
        retryCallsCount += 1
        retryReceivedArguments = (request: request, response: response, data: data)
        retryReceivedInvocations.append((request: request, response: response, data: data))
        if let retryError { throw retryError }
        return retryReturnValue
    }
}
