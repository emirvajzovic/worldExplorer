import Testing
@testable import MVVM

private enum SearchEvent: ViewEvent {
    case didAppear
    case search(text: String)
}

private struct TapEvent: ViewEvent {}

struct ViewEventLoggingTests {

    @Test("A case with associated values logs only the case name, not the payload.")
    func whenEnumHasPayload_shouldHideAssociatedValues() {
        let event = SearchEvent.search(text: "sensitive query")

        #expect(event.logDescription == "search")
    }

    @Test("A case without associated values logs its case name.")
    func whenEnumHasNoPayload_shouldLogCaseName() {
        #expect(SearchEvent.didAppear.logDescription == "didAppear")
    }

    @Test("A non-enum event logs its type name.")
    func whenNotAnEnum_shouldLogTypeName() {
        #expect(TapEvent().logDescription == "TapEvent")
    }

    @Test("logSafeCaseName works for arbitrary values, not just ViewEvents.")
    func logSafeCaseName_shouldHandleAnyValue() {
        enum Direction { case up, down }

        #expect(logSafeCaseName(of: Direction.up) == "up")
        #expect(logSafeCaseName(of: 42) == "Int")
    }
}
