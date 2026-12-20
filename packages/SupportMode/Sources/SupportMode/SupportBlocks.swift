import Foundation
import TelegramCore

public func supportKeepsServerSuggestion(_ suggestion: ServerProvidedSuggestion) -> Bool {
    switch suggestion {
    case .validatePassword, .setupPassword, .setupLoginEmail, .setupLoginEmailBlocking:
        return true
    default:
        return false
    }
}

public func supportServerSuggestions(_ suggestions: [ServerProvidedSuggestion], isSupportMode: Bool) -> [ServerProvidedSuggestion] {
    guard isSupportMode else {
        return suggestions
    }
    return suggestions.filter(supportKeepsServerSuggestion)
}

public func supportRefusesTelegramLink(path: String) -> Bool {
    let parts = path.lowercased().split(separator: "/", omittingEmptySubsequences: false)
    let first = parts.first.map(String.init) ?? ""
    let second = parts.count > 1 ? String(parts[1]) : nil
    switch first {
    case "new":
        return second != "contact"
    case "contacts":
        return second != "new"
    case "calls", "post":
        return true
    default:
        return false
    }
}

public func supportAllowsInAppAlert(_ stored: Bool, isSupportMode: Bool, inAppNotifications: Bool) -> Bool {
    return stored && (!isSupportMode || inAppNotifications)
}

public func supportAllowsInAppAlert(_ stored: Bool, supportContext: SupportContext?) -> Bool {
    guard let supportContext else {
        return stored
    }
    return supportAllowsInAppAlert(stored, isSupportMode: true, inAppNotifications: supportContext.currentInAppNotifications)
}
