import Foundation
import TelegramCore
import TelegramContext
import InputDataUI

func openSupportUserInfoEditor(context: any AccountContextProtocol, peerId: EnginePeer.Id) {
    guard context.account.supportContext != nil else {
        return
    }
    LoomScreens.open("support.user_info", context: context, state: ["peerId": .string(String(peerId.toInt64()))], presentation: .modal)
}
