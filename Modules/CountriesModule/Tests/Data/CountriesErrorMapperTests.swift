import CountriesDomain
import Foundation
import Networking
import Testing
@testable import CountriesData

struct CountriesErrorMapperTests {
    @Test(arguments: [
        URLError.Code.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost,
        .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff,
    ])
    func connectionErrorsAreOffline(code: URLError.Code) {
        let error = CountriesErrorMapper.map(URLError(code)) as? CountriesError
        #expect(error?.reason == .offline)
    }

    @Test func theDetailOfAConnectionErrorEndsWithItsCode() {
        let error = CountriesErrorMapper.map(URLError(.notConnectedToInternet)) as? CountriesError
        #expect(error?.detail.hasSuffix("(-1009)") == true)
    }

    @Test func otherURLErrorsAreInvalidResponses() {
        let error = CountriesErrorMapper.map(URLError(.badServerResponse)) as? CountriesError
        #expect(error?.reason == .invalidResponse)
    }

    @Test(arguments: [
        (401, CountriesError.Reason.unauthorized),
        (403, .server),
        (404, .server),
        (429, .server),
        (500, .server),
        (503, .server),
    ])
    func statusCodesAreMapped(statusCode: Int, reason: CountriesError.Reason) {
        let error = CountriesErrorMapper.map(NetworkError.serverError(statusCode: statusCode)) as? CountriesError
        #expect(error == CountriesError(reason: reason, detail: "HTTP \(statusCode)"))
    }

    @Test func aWrappedErrorIsMappedAsWhatItWraps() {
        let error = CountriesErrorMapper.map(NetworkError.unknownError(URLError(.timedOut))) as? CountriesError
        #expect(error?.reason == .offline)
    }

    @Test func aDecodingErrorIsAnInvalidResponse() {
        let decodingError = DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "broken"))
        let error = CountriesErrorMapper.map(decodingError) as? CountriesError
        #expect(error?.reason == .invalidResponse)
    }

    @Test func cancellationsStayCancellations() {
        #expect(CountriesErrorMapper.map(CancellationError()) is CancellationError)
        #expect(CountriesErrorMapper.map(URLError(.cancelled)) is CancellationError)
    }

    @Test func anErrorThatIsAlreadyMappedIsKept() {
        let original = CountriesError(reason: .server, detail: "HTTP 500")
        #expect(CountriesErrorMapper.map(original) as? CountriesError == original)
    }
}
