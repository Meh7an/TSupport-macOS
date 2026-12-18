import Foundation
import TelegramCore

public enum SupportSettingsSwitch: String, CaseIterable {
    case sendAllSilently
    case fixChatsOrder
    case hideChatsWithoutIncomingMessages
    case automaticMediaDownload
    case hideProfilePhotos
    case inAppNotifications
    case templatesAutocomplete
    case trailingTags
    case collapseMiddleTags

    public var keyPath: WritableKeyPath<SupportSettings, Bool> {
        switch self {
        case .templatesAutocomplete:
            return \.templatesAutocomplete
        case .trailingTags:
            return \.trailingTags
        case .collapseMiddleTags:
            return \.collapseMiddleTags
        case .automaticMediaDownload:
            return \.automaticMediaDownload
        case .hideProfilePhotos:
            return \.hideProfilePhotos
        case .inAppNotifications:
            return \.inAppNotifications
        case .sendAllSilently:
            return \.sendAllSilently
        case .fixChatsOrder:
            return \.fixChatsOrder
        case .hideChatsWithoutIncomingMessages:
            return \.hideChatsWithoutIncomingMessages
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
