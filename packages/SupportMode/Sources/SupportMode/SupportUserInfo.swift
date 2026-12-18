import Foundation
import TelegramCore

public struct SupportUserInfoContent: Equatable {
    public let text: String
    public let entities: [MessageTextEntity]

    public init(text: String, entities: [MessageTextEntity]) {
        self.text = text
        self.entities = entities
    }
}

public enum SupportUserInfoSaveDecision: String, Equatable {
    case close
    case confirmDelete
    case tooLong
    case save
}

public struct SupportTitleStatus: Equatable {
    public let text: String
    public let claimRange: NSRange?
}

public func supportUserInfoContent(text: String, entities: [MessageTextEntity], originalEntities: [MessageTextEntity]) -> SupportUserInfoContent {
    let trimmed = supportTrimmedUserInfoText(text: text, entities: entities)
    let restored = trimmed.entities.map { entity -> MessageTextEntity in
        guard case let .FormattedDate(_, date) = entity.type else {
            return entity
        }
        for original in originalEntities {
            if case let .FormattedDate(_, originalDate) = original.type, originalDate == date {
                return MessageTextEntity(range: entity.range, type: original.type)
            }
        }
        return entity
    }
    return SupportUserInfoContent(text: trimmed.text, entities: restored.sorted(by: { lhs, rhs in
        if lhs.range.lowerBound != rhs.range.lowerBound {
            return lhs.range.lowerBound < rhs.range.lowerBound
        }
        if lhs.range.upperBound != rhs.range.upperBound {
            return lhs.range.upperBound < rhs.range.upperBound
        }
        return String(describing: lhs.type) < String(describing: rhs.type)
    }))
}

public func supportUserInfoSaveDecision(original: SupportUserInfoContent, current: SupportUserInfoContent) -> SupportUserInfoSaveDecision {
    if current == original {
        return .close
    }
    if current.text.isEmpty {
        return .confirmDelete
    }
    if current.text.utf16.count > supportUserInfoMaxLength {
        return .tooLong
    }
    return .save
}

public func supportUserInfoAvailable(peerId: EnginePeer.Id, accountPeerId: EnginePeer.Id, isSupportMode: Bool) -> Bool {
    return isSupportMode && peerId != accountPeerId && peerId.namespace == Namespaces.Peer.CloudUser
}

public func supportTitleShowsWarning(peerId: EnginePeer.Id, accountPeerId: EnginePeer.Id, hasUserInfo: Bool, isHistoryMode: Bool) -> Bool {
    return isHistoryMode && supportChatTitleShowsWarning(peerId: peerId, accountPeerId: accountPeerId, hasUserInfo: hasUserInfo)
}

public func supportTitleStatus(warning: String?, claim: String?) -> SupportTitleStatus? {
    switch (warning, claim) {
    case let (warning?, claim?):
        let prefix = warning + " · "
        return SupportTitleStatus(text: prefix + claim, claimRange: NSRange(location: prefix.utf16.count, length: claim.utf16.count))
    case let (warning?, nil):
        return SupportTitleStatus(text: warning, claimRange: nil)
    case let (nil, claim?):
        return SupportTitleStatus(text: claim, claimRange: NSRange(location: 0, length: claim.utf16.count))
    case (nil, nil):
        return nil
    }
}

public func supportUserInfoLabel(author: String, dateText: String, template: String) -> String {
    if author.isEmpty {
        return dateText
    }
    return template.replacingOccurrences(of: "{date}", with: dateText).replacingOccurrences(of: "{author}", with: author)
}
