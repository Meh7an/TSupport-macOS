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
        XCTAssertNil(SupportSettingsSwitch(rawValue: "unknown"))
    }

    func testSendSilentlyIsOffByDefault() {
        XCTAssertEqual(supportSettingsSwitchValues(.default), [.sendAllSilently: false])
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
