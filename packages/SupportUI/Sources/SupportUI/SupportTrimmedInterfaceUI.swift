import Foundation
import SupportMode

public func supportShowsOptionalTab(_ userSetting: Bool, isSupportMode: Bool) -> Bool {
    return SupportMode.supportShowsOptionalTab(userSetting: userSetting, isSupportMode: isSupportMode)
}

public func supportBlocksPremium(serverBlocked: Bool, isSupportMode: Bool) -> Bool {
    return supportPremiumIsBlocked(serverBlocked: serverBlocked, isSupportMode: isSupportMode)
}

public func supportRefusesLink(path: String, isSupportMode: Bool) -> Bool {
    return isSupportMode && supportRefusesTelegramLink(path: path)
}
