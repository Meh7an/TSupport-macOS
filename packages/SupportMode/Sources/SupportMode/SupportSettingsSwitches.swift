import Foundation
import TelegramCore

public enum SupportSettingsSwitch: String, CaseIterable {
    case sendAllSilently

    public var keyPath: WritableKeyPath<SupportSettings, Bool> {
        switch self {
        case .sendAllSilently:
            return \.sendAllSilently
        }
    }
}

public func supportSettingsSwitchValues(_ settings: SupportSettings) -> [SupportSettingsSwitch: Bool] {
    var values: [SupportSettingsSwitch: Bool] = [:]
    for item in SupportSettingsSwitch.allCases {
        values[item] = settings[keyPath: item.keyPath]
    }
    return values
}

public func supportSettingsSetting(_ item: SupportSettingsSwitch, to on: Bool, in settings: SupportSettings) -> SupportSettings {
    var settings = settings
    settings[keyPath: item.keyPath] = on
    return settings
}
