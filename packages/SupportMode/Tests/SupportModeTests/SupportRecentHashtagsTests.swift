import XCTest
import TelegramCore
import SupportMode

final class SupportRecentHashtagsTests: XCTestCase {
    private func scalars(_ values: [UInt32]) -> String {
        return String(String.UnicodeScalarView(values.compactMap(UnicodeScalar.init)))
    }

    func testABareHashShowsEveryRecentHashtag() {
        XCTAssertEqual(supportRecentHashtags(["#order", "#refund", "#otp"], matching: "#"), ["#order", "#refund", "#otp"])
    }

    func testABareHashIsNotCapped() {
        let hashtags = (0 ..< supportRecentHashtagsLimit).map { "#tag\($0)" }
        XCTAssertEqual(supportRecentHashtags(hashtags, matching: " # "), hashtags)
    }

    func testTypingNarrowsRecentHashtagsByPrefixIgnoringCase() {
        XCTAssertEqual(supportRecentHashtags(["#Order", "#refund", "#orders"], matching: "#or"), ["#Order", "#orders"])
    }

    func testTheTypedHashtagItselfIsNotSuggested() {
        XCTAssertEqual(supportRecentHashtags(["#order", "#orders"], matching: "#ORDER"), ["#orders"])
    }

    func testNarrowedRecentHashtagsAreCappedInSavedOrder() {
        let hashtags = (0 ..< 8).map { "#tag\($0)" }
        XCTAssertEqual(supportRecentHashtags(hashtags, matching: "#tag"), Array(hashtags.prefix(5)))
    }

    func testRecentHashtagsNeedAHashtagQuery() {
        XCTAssertEqual(supportRecentHashtags(["#order"], matching: "order"), [])
        XCTAssertEqual(supportRecentHashtags(["#order"], matching: "#or der"), [])
        XCTAssertEqual(supportRecentHashtags(["#order"], matching: ""), [])
    }

    func testSavedEntriesWithoutAHashAreNeverSuggested() {
        XCTAssertEqual(supportRecentHashtags(["order", "#order"], matching: "#"), ["#order"])
    }

    func testOnlyASingleHashtagIsSavedAsASearch() {
        XCTAssertEqual(supportSearchedHashtag(" #order "), "#order")
        XCTAssertEqual(supportSearchedHashtag("#Order\n"), "#Order")
        XCTAssertNil(supportSearchedHashtag("#"))
        XCTAssertNil(supportSearchedHashtag("order"))
        XCTAssertNil(supportSearchedHashtag("#order now"))
    }

    func testTheItemIdRoundTripsTheHashtag() {
        let cyrillic = "#" + self.scalars([0x417, 0x430, 0x43A, 0x430, 0x437])
        let chinese = "#" + self.scalars([0x8BA2, 0x5355]) + "_1"
        for hashtag in ["#order", cyrillic, chinese] {
            let itemId = supportRecentHashtagItemId(hashtag)
            XCTAssertNotNil(itemId)
            XCTAssertEqual(itemId.flatMap { supportRecentHashtag(itemId: $0) }, hashtag)
        }
    }

    func testCaseVariantsAreSeparateItems() {
        XCTAssertNotEqual(supportRecentHashtagItemId("#Order"), supportRecentHashtagItemId("#order"))
    }
}
