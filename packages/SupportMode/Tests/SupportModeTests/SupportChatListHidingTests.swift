import XCTest
import SwiftSignalKit
import TelegramCore
import SupportMode

final class SupportChatListHidingTests: XCTestCase {
    func testTheMainListArchiveAndFoldersHide() {
        XCTAssertTrue(supportChatListPlaceHidesOutgoingOnly(.main))
        XCTAssertTrue(supportChatListPlaceHidesOutgoingOnly(.archive))
        XCTAssertTrue(supportChatListPlaceHidesOutgoingOnly(.folder))
    }

    func testForumSavedMessagesAndCommunityListsDoNotHide() {
        XCTAssertFalse(supportChatListPlaceHidesOutgoingOnly(.forum))
        XCTAssertFalse(supportChatListPlaceHidesOutgoingOnly(.savedMessages))
        XCTAssertFalse(supportChatListPlaceHidesOutgoingOnly(.community))
    }

    func testAnAccountWithoutSupportModeNeverHides() {
        var values: [Bool] = []
        let disposable = supportChatListHidesOutgoingOnly(supportContext: nil, place: .main).start(next: { values.append($0) })
        disposable.dispose()
        XCTAssertEqual(values, [false])
    }
}
