import SwiftSignalKit
import TelegramCore
import SupportMode

public func releaseSupportClaims(accounts: [Account]) -> Signal<Never, NoError> {
    return supportReleaseClaims(accounts: accounts)
}
