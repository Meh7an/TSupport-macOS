import TGUIKit
import TelegramCore
import TelegramContext
import SupportMode

extension PeerInfoController {
    private var supportClaimPeerId: EnginePeer.Id? {
        guard self.threadInfo == nil, let navigation = self.navigationController, let index = navigation.index(of: self), index > 0 else {
            return nil
        }
        let below = navigation.first { navigation.index(of: $0) == index - 1 }
        guard let chat = below as? SupportClaimableChat, chat.supportClaimPeerId == self.peerId else {
            return nil
        }
        return self.peerId
    }

    func updateSupportClaim(isAppeared: Bool) {
        if isAppeared {
            let peerId = self.supportClaimPeerId
            if self.supportOpenChat == nil, peerId != nil {
                self.supportOpenChat = SupportOpenChatClaim.make(account: self.context.account, window: self.context.window)
            }
            self.supportOpenChat?.setPeerId(peerId)
        }
        self.supportOpenChat?.setAppeared(isAppeared)
    }
}
