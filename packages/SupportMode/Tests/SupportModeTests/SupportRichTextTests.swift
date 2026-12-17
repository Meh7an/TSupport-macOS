import XCTest
import SupportMode

final class SupportRichTextTests: XCTestCase {
    func testPremiumAccountIsUnlocked() {
        XCTAssertTrue(supportRichTextUnlocked(isPremium: true, isSupportMode: false))
    }

    func testSupportAccountWithoutPremiumIsUnlocked() {
        XCTAssertTrue(supportRichTextUnlocked(isPremium: false, isSupportMode: true))
    }

    func testSupportPremiumAccountIsUnlocked() {
        XCTAssertTrue(supportRichTextUnlocked(isPremium: true, isSupportMode: true))
    }

    func testNormalAccountWithoutPremiumIsLocked() {
        XCTAssertFalse(supportRichTextUnlocked(isPremium: false, isSupportMode: false))
    }
}
