import AppKit
import SwiftSignalKit
import TelegramCore
import TelegramContext
import TelegramTheme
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

    func supportTitleWarning() -> Signal<Bool, NoError> {
        guard let supportContext = self.context.account.supportContext, let peerId = self.supportClaimPeerId else {
            return .single(false)
        }
        let accountPeerId = self.context.peerId
        return supportContext.userInfo(peerId: peerId)
        |> map { info -> Bool in
            return supportTitleShowsWarning(peerId: peerId, accountPeerId: accountPeerId, hasUserInfo: info != nil, isHistoryMode: true)
        }
        |> distinctUntilChanged
    }

    func supportTitleStatusLine() -> Signal<SupportTitleStatus?, NoError> {
        return combineLatest(self.supportClaimLine(), self.supportTitleWarning())
        |> map { claim, warning -> SupportTitleStatus? in
            return supportTitleStatus(warning: warning ? L.support.infoCheckWarning : nil, claim: claim)
        }
        |> distinctUntilChanged
    }
}

func supportTitleStatusString(_ status: SupportTitleStatus, font: NSFont) -> NSAttributedString {
    let result = NSMutableAttributedString(string: status.text, attributes: [.foregroundColor: theme.colors.grayText, .font: font])
    if let claimRange = status.claimRange {
        result.addAttribute(.foregroundColor, value: theme.colors.greenUI, range: claimRange)
    }
    return result
}
