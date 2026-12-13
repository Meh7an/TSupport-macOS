import XCTest
import TelegramCore
import SupportMode

final class SupportChatListLoadingTests: XCTestCase {
    func testNoHoleHasNoRow() {
        XCTAssertNil(supportChatListLoadMoreRow(holeTimestamp: nil, listIsLoading: false, loadTill: 1000))
        XCTAssertNil(supportChatListLoadMoreRow(holeTimestamp: nil, listIsLoading: true, loadTill: nil))
    }

    func testHeldHoleShowsLoadMore() {
        XCTAssertEqual(supportChatListLoadMoreRow(holeTimestamp: 900, listIsLoading: false, loadTill: 1000), .loadMore(holeTimestamp: 900))
        XCTAssertEqual(supportChatListLoadMoreRow(holeTimestamp: 1000, listIsLoading: false, loadTill: 1000), .loadMore(holeTimestamp: 1000))
    }

    func testHeldHoleInAnEmptyListStillShowsLoadMore() {
        XCTAssertEqual(supportChatListLoadMoreRow(holeTimestamp: 900, listIsLoading: true, loadTill: 1000), .loadMore(holeTimestamp: 900))
    }

    func testUnheldHoleWithChatsShowsLoading() {
        XCTAssertEqual(supportChatListLoadMoreRow(holeTimestamp: 1100, listIsLoading: false, loadTill: 1000), .loading)
    }

    func testUnheldHoleWithoutChatsShowsOnlyTheSpinner() {
        let row = supportChatListLoadMoreRow(holeTimestamp: 1100, listIsLoading: true, loadTill: 1000)
        XCTAssertNil(row)
        XCTAssertTrue(supportChatListShowsSpinner(listIsLoading: true, row: row))
    }

    func testNoCutoffNeverHoldsAHole() {
        XCTAssertEqual(supportChatListLoadMoreRow(holeTimestamp: 900, listIsLoading: false, loadTill: 0), .loading)
    }

    func testUnknownCutoffShowsLoading() {
        XCTAssertEqual(supportChatListLoadMoreRow(holeTimestamp: 900, listIsLoading: false, loadTill: nil), .loading)
    }

    func testHeldRowHidesTheSpinner() {
        XCTAssertFalse(supportChatListShowsSpinner(listIsLoading: true, row: .loadMore(holeTimestamp: 900)))
        XCTAssertFalse(supportChatListShowsSpinner(listIsLoading: false, row: .loading))
        XCTAssertFalse(supportChatListShowsSpinner(listIsLoading: false, row: nil))
    }
}
