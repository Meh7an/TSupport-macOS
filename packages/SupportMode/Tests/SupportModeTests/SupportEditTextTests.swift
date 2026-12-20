import XCTest
import TelegramCore
import SupportMode

final class SupportEditTextTests: XCTestCase {
    func testATrailingTsfGroupAndTheNewlineBeforeItAreRemoved() {
        let text = "Hello there\n#tsf_done #tsf"
        let entities = [
            MessageTextEntity(range: 0 ..< 5, type: .Bold),
            MessageTextEntity(range: 6 ..< 26, type: .Italic),
            MessageTextEntity(range: 12 ..< 21, type: .Hashtag)
        ]
        let result = supportEditText(text: text, entities: entities)
        XCTAssertEqual(result?.text, "Hello there")
        XCTAssertEqual(result?.entities, [MessageTextEntity(range: 0 ..< 5, type: .Bold), MessageTextEntity(range: 6 ..< 11, type: .Italic)])
    }

    func testTextWithoutATsfTagIsLeftAlone() {
        XCTAssertNil(supportEditText(text: "Hello #one #two", entities: []))
        XCTAssertNil(supportEditText(text: "Hello #tsf.", entities: []))
    }

    func testATextOfOnlyTheGroupBecomesEmpty() {
        let result = supportEditText(text: "#tsf", entities: [MessageTextEntity(range: 0 ..< 4, type: .Hashtag)])
        XCTAssertEqual(result, SupportEditText(text: "", entities: []))
    }
}
