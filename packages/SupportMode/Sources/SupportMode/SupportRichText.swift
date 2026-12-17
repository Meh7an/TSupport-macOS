import Foundation

public func supportRichTextUnlocked(isPremium: Bool, isSupportMode: Bool) -> Bool {
    return isPremium || isSupportMode
}
