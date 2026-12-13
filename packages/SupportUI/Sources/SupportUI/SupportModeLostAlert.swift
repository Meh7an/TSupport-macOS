import Foundation
import SwiftSignalKit
import TelegramCore
import TGUIKit
import BasicAlerts
import TelegramContext
import TelegramUtils
import SupportMode

public func watchForLostSupportMode(context: any AccountContextProtocol) -> Disposable {
    let accountId = context.account.id
    let ownPhone = context.engine.data.subscribe(TelegramEngine.EngineData.Item.Peer.Peer(id: context.peerId))
    |> map { peer -> String? in
        if case let .user(user) = peer {
            return user.phone
        }
        return nil
    }
    let isPrimary = context.sharedContext.activeAccounts
    |> map { accounts -> Bool in
        return accounts.primary?.id == accountId
    }
    let isSupportUser = context.account.supportContext != nil
    return (supportModeLostSignal(isSupportUser: isSupportUser, ownPhone: ownPhone, isPrimary: isPrimary)
    |> deliverOnMainQueue).start(next: { [weak context] in
        guard let context, SupportModeLostOffer.shared.claim() else {
            return
        }
        presentSupportModeLost(window: context.window)
    })
}

private func presentSupportModeLost(window: Window) {
    verifyAlert(for: window, header: L.support.modeLostTitle, information: L.support.modeLostText, ok: L.support.modeLostRestart, successHandler: { _ in
        restartApp()
    })
}
