import Foundation
import Localization

enum L {
    enum support {
        static var modeLostRestart: String { Localization.translate(key: "Support.Mode.LostRestart", hash: 0x5a95bff479d8832e) }
        static var modeLostText: String { Localization.translate(key: "Support.Mode.LostText", hash: 0xa99c675d0b92f75e) }
        static var modeLostTitle: String { Localization.translate(key: "Support.Mode.LostTitle", hash: 0x6f122d5d654537c7) }
        static var settingsSendSilently: String { Localization.translate(key: "Support.Settings.SendSilently", hash: 0x9a21cc02048f9e30) }
        static var settingsTitle: String { Localization.translate(key: "Support.Settings.Title", hash: 0xf399cc36318cebab) }
    }
}
