import XCTest
import TelegramCore
import SupportMode

final class SupportSettingsSwitchesTests: XCTestCase {
    func testSwitchKeysAreUnique() {
        let keys = SupportSettingsSwitch.allCases.map(\.rawValue)
        XCTAssertEqual(Set(keys).count, keys.count)
    }

    func testSwitchKeyFindsItsSwitch() {
        XCTAssertEqual(SupportSettingsSwitch(rawValue: "sendAllSilently"), .sendAllSilently)
        XCTAssertEqual(SupportSettingsSwitch(rawValue: "fixChatsOrder"), .fixChatsOrder)
        XCTAssertEqual(SupportSettingsSwitch(rawValue: "hideChatsWithoutIncomingMessages"), .hideChatsWithoutIncomingMessages)
        XCTAssertNil(SupportSettingsSwitch(rawValue: "unknown"))
    }

    func testDefaultsKeepTheOrderAndShowEveryChat() {
        XCTAssertEqual(supportSettingsSwitchValues(.default), [.sendAllSilently: false, .fixChatsOrder: true, .hideChatsWithoutIncomingMessages: false, .automaticMediaDownload: false, .hideProfilePhotos: false, .inAppNotifications: false, .templatesAutocomplete: true, .trailingTags: true, .collapseMiddleTags: true])
    }

    func testTagSwitchesAreOnByDefaultAndChangeOnlyTheirKeys() {
        XCTAssertEqual(SupportSettingsSwitch(rawValue: "trailingTags"), .trailingTags)
        XCTAssertEqual(SupportSettingsSwitch(rawValue: "collapseMiddleTags"), .collapseMiddleTags)
        var expectedShow = SupportSettings.default
        expectedShow.trailingTags = false
        XCTAssertEqual(supportSettingsSetting(.trailingTags, to: false, in: .default), expectedShow)
        var expectedCollapse = SupportSettings.default
        expectedCollapse.collapseMiddleTags = false
        XCTAssertEqual(supportSettingsSetting(.collapseMiddleTags, to: false, in: .default), expectedCollapse)
    }

    func testTemplatesAutocompleteIsOnByDefaultAndChangesOnlyItsKey() {
        XCTAssertEqual(SupportSettingsSwitch(rawValue: "templatesAutocomplete"), .templatesAutocomplete)
        var expected = SupportSettings.default
        expected.templatesAutocomplete = false
        XCTAssertEqual(supportSettingsSetting(.templatesAutocomplete, to: false, in: .default), expected)
    }

    func testQuietSwitchesAreOffByDefaultAndChangeOnlyTheirKeys() {
        var expectedDownload = SupportSettings.default
        expectedDownload.automaticMediaDownload = true
        XCTAssertEqual(supportSettingsSetting(.automaticMediaDownload, to: true, in: .default), expectedDownload)

        var expectedPhotos = SupportSettings.default
        expectedPhotos.hideProfilePhotos = true
        XCTAssertEqual(supportSettingsSetting(.hideProfilePhotos, to: true, in: .default), expectedPhotos)

        var expectedNotifications = SupportSettings.default
        expectedNotifications.inAppNotifications = true
        XCTAssertEqual(supportSettingsSetting(.inAppNotifications, to: true, in: .default), expectedNotifications)
    }

    func testEachSwitchReadsItsStoredKey() {
        var settings = SupportSettings.default
        settings.fixChatsOrder = false
        settings.hideChatsWithoutIncomingMessages = true
        let values = supportSettingsSwitchValues(settings)
        XCTAssertEqual(values[.fixChatsOrder], false)
        XCTAssertEqual(values[.hideChatsWithoutIncomingMessages], true)
        XCTAssertEqual(values[.sendAllSilently], false)
    }

    func testSettingAChatListSwitchChangesOnlyThatKey() {
        var expectedOrder = SupportSettings.default
        expectedOrder.fixChatsOrder = false
        XCTAssertEqual(supportSettingsSetting(.fixChatsOrder, to: false, in: .default), expectedOrder)
        var expectedHiding = SupportSettings.default
        expectedHiding.hideChatsWithoutIncomingMessages = true
        XCTAssertEqual(supportSettingsSetting(.hideChatsWithoutIncomingMessages, to: true, in: .default), expectedHiding)
    }

    func testSendSilentlyReadsTheStoredKey() {
        var settings = SupportSettings.default
        settings.sendAllSilently = true
        XCTAssertEqual(supportSettingsSwitchValues(settings)[.sendAllSilently], true)
    }

    func testSettingSendSilentlyChangesOnlyThatKey() {
        let changed = supportSettingsSetting(.sendAllSilently, to: true, in: .default)
        var expected = SupportSettings.default
        expected.sendAllSilently = true
        XCTAssertEqual(changed, expected)
        XCTAssertEqual(supportSettingsSetting(.sendAllSilently, to: false, in: changed), .default)
    }

    func testSettingTheSameValueKeepsTheSettings() {
        XCTAssertEqual(supportSettingsSetting(.sendAllSilently, to: false, in: .default), .default)
    }
}
