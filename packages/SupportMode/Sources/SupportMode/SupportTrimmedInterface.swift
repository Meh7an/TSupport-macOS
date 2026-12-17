import Foundation

public func supportPremiumIsBlocked(serverBlocked: Bool, isSupportMode: Bool) -> Bool {
    return serverBlocked || isSupportMode
}

public func supportShowsOptionalTab(userSetting: Bool, isSupportMode: Bool) -> Bool {
    return userSetting && !isSupportMode
}
