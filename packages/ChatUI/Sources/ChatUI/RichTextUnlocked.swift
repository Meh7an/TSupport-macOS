import TelegramCore
import TelegramContext
import SupportMode

extension AccountContextProtocol {
    var isRichTextUnlocked: Bool {
        return supportRichTextUnlocked(isPremium: self.isPremium, isSupportMode: self.account.supportContext != nil)
    }
}
