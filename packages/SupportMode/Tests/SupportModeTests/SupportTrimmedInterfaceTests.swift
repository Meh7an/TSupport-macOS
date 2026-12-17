import XCTest
import SupportMode

final class SupportTrimmedInterfaceTests: XCTestCase {
    func testPremiumIsBlockedOnSupportAndFollowsTheServerOtherwise() {
        XCTAssertFalse(supportPremiumIsBlocked(serverBlocked: false, isSupportMode: false))
        XCTAssertTrue(supportPremiumIsBlocked(serverBlocked: true, isSupportMode: false))
        XCTAssertTrue(supportPremiumIsBlocked(serverBlocked: false, isSupportMode: true))
        XCTAssertTrue(supportPremiumIsBlocked(serverBlocked: true, isSupportMode: true))
    }

    func testOptionalTabsFollowTheSettingOnlyOnNormalAccounts() {
        XCTAssertTrue(supportShowsOptionalTab(userSetting: true, isSupportMode: false))
        XCTAssertFalse(supportShowsOptionalTab(userSetting: false, isSupportMode: false))
        XCTAssertFalse(supportShowsOptionalTab(userSetting: true, isSupportMode: true))
        XCTAssertFalse(supportShowsOptionalTab(userSetting: false, isSupportMode: true))
    }
}
