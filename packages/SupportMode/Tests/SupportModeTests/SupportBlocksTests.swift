import XCTest
import TelegramCore
import SupportMode

final class SupportBlocksTests: XCTestCase {
    func testOnlyPasswordAndLoginEmailSuggestionsStayOnSupport() {
        let kept: [ServerProvidedSuggestion] = [.validatePassword, .setupPassword, .setupLoginEmail, .setupLoginEmailBlocking]
        let dropped: [ServerProvidedSuggestion] = [
            .autoarchivePopular, .newcomerTicks, .validatePhoneNumber, .upgradePremium, .annualPremium, .restorePremium,
            .xmasPremiumGift, .setupBirthday, .todayBirthdays, .gracePremium, .starsSubscriptionLowBalance, .setupPhoto,
            .setupPasskey, .walletFirstIncomingTransfer,
        ]
        for suggestion in kept {
            XCTAssertTrue(supportKeepsServerSuggestion(suggestion))
        }
        for suggestion in dropped {
            XCTAssertFalse(supportKeepsServerSuggestion(suggestion))
        }
        XCTAssertEqual(supportServerSuggestions(dropped + kept, isSupportMode: true), kept)
    }

    func testSuggestionsStayOnNormalAccounts() {
        let all: [ServerProvidedSuggestion] = [.gracePremium, .setupPassword, .autoarchivePopular, .setupBirthday]
        XCTAssertEqual(supportServerSuggestions(all, isSupportMode: false), all)
    }

    func testNewGroupChannelAndComposeLinksAreRefused() {
        XCTAssertTrue(supportRefusesTelegramLink(path: "new/group"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "new/channel"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "new"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "NEW/Group"))
    }

    func testNewContactLinkStays() {
        XCTAssertFalse(supportRefusesTelegramLink(path: "new/contact"))
        XCTAssertFalse(supportRefusesTelegramLink(path: "New/CONTACT"))
    }

    func testContactsLinksAreRefusedExceptNewContact() {
        XCTAssertTrue(supportRefusesTelegramLink(path: "contacts"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "contacts/search"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "contacts/sort"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "contacts/invite"))
        XCTAssertFalse(supportRefusesTelegramLink(path: "contacts/new"))
        XCTAssertFalse(supportRefusesTelegramLink(path: "Contacts/NEW"))
    }

    func testCallsLinksAreRefused() {
        XCTAssertTrue(supportRefusesTelegramLink(path: "calls"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "calls/start-call"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "Calls/START-CALL"))
        XCTAssertFalse(supportRefusesTelegramLink(path: "call"))
    }

    func testStoryPostingLinksAreRefused() {
        XCTAssertTrue(supportRefusesTelegramLink(path: "post"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "post/video"))
        XCTAssertTrue(supportRefusesTelegramLink(path: "Post/LIVE"))
        XCTAssertFalse(supportRefusesTelegramLink(path: "posts"))
    }

    func testOtherLinksStay() {
        XCTAssertFalse(supportRefusesTelegramLink(path: "settings"))
        XCTAssertFalse(supportRefusesTelegramLink(path: "resolve"))
        XCTAssertFalse(supportRefusesTelegramLink(path: "addcontact"))
        XCTAssertFalse(supportRefusesTelegramLink(path: ""))
    }

    func testInAppAlertsFollowTheSupportSwitch() {
        XCTAssertTrue(supportAllowsInAppAlert(true, isSupportMode: false, inAppNotifications: false))
        XCTAssertFalse(supportAllowsInAppAlert(false, isSupportMode: false, inAppNotifications: true))
        XCTAssertTrue(supportAllowsInAppAlert(true, isSupportMode: true, inAppNotifications: true))
        XCTAssertFalse(supportAllowsInAppAlert(true, isSupportMode: true, inAppNotifications: false))
        XCTAssertFalse(supportAllowsInAppAlert(false, isSupportMode: true, inAppNotifications: true))
        XCTAssertTrue(supportAllowsInAppAlert(true, supportContext: nil))
        XCTAssertFalse(supportAllowsInAppAlert(false, supportContext: nil))
    }
}
