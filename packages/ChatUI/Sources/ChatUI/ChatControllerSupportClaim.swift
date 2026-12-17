import SwiftSignalKit
import TelegramCore
import TelegramContext
import ChatModeTypes
import SupportMode

extension ChatController: SupportClaimableChat {
    public var supportClaimPeerId: EnginePeer.Id? {
        guard case .history = self.mode, case let .peer(peerId) = self.chatLocation else {
            return nil
        }
        return peerId
    }

    func updateSupportClaim(isAppeared: Bool) {
        if isAppeared, self.supportOpenChat == nil, let peerId = self.supportClaimPeerId {
            self.supportOpenChat = SupportOpenChatClaim.make(account: self.context.account, window: self.context.window)
            self.supportOpenChat?.setPeerId(peerId)
        }
        self.supportOpenChat?.setAppeared(isAppeared)
    }

    func supportClaimLine() -> Signal<String?, NoError> {
        guard let supportContext = self.context.account.supportContext, let peerId = self.supportClaimPeerId else {
            return .single(nil)
        }
        return supportContext.occupations
        |> map { occupations -> String? in
            return supportClaimText(peerId: peerId, isMainThread: true, occupations: occupations)?.text(taken: L.support.claimsTaken, here: L.support.claimsHere)
        }
        |> distinctUntilChanged
    }
}
