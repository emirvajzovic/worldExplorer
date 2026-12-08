import StyleGuide
import Testing

@Suite
struct StyleCardRowPositionTests {
    @Test
    func theOneRowOfACardHasAllItsCorners() {
        let position = StyleCardRowPosition(index: 0, count: 1)
        #expect(position == .only)
        #expect(position.isFirst)
        #expect(position.isLast)
    }

    @Test
    func theRowsOfACardAreFirstMiddleAndLast() {
        let positions = (0 ..< 4).map { StyleCardRowPosition(index: $0, count: 4) }
        #expect(positions == [.first, .middle, .middle, .last])
    }

    @Test
    func onlyTheFirstRowIsFirstAndOnlyTheLastIsLast() {
        #expect(StyleCardRowPosition.first.isFirst)
        #expect(!StyleCardRowPosition.first.isLast)
        #expect(!StyleCardRowPosition.middle.isFirst)
        #expect(!StyleCardRowPosition.middle.isLast)
        #expect(!StyleCardRowPosition.last.isFirst)
        #expect(StyleCardRowPosition.last.isLast)
    }
}
