import Foundation
import TelegramCore

public enum SupportSearchPane: Equatable {
    case chats
    case hashtagMyMessages
    case other
}

public func supportSearchPane(isQueueList: Bool, hasMessageTags: Bool, hasPeerTag: Bool, hasListType: Bool, hasHashtagText: Bool, publicPosts: Bool, myMessages: Bool) -> SupportSearchPane {
    guard isQueueList, !hasMessageTags, !hasPeerTag, !hasListType, !publicPosts else {
        return .other
    }
    if hasHashtagText {
        return myMessages ? .hashtagMyMessages : .other
    }
    return myMessages ? .other : .chats
}

public func supportSearchGroupsByChat(pane: SupportSearchPane, allSearchResults: Bool) -> Bool {
    return pane != .other && !allSearchResults
}

public func supportSearchClosesOnOpen(pane: SupportSearchPane, close: Bool) -> Bool {
    return pane == .other && close
}

public func supportSendClosesSearch(isSupportMode: Bool, searchResultPeerIds: [EnginePeer.Id]?) -> Bool {
    return !(isSupportMode && searchResultPeerIds != nil)
}

public func supportOneRowPerChat<Row>(_ rows: [Row], peerId: (Row) -> EnginePeer.Id, shownPeerIds: Set<EnginePeer.Id>) -> [Row] {
    var shown = shownPeerIds
    var result: [Row] = []
    for row in rows where shown.insert(peerId(row)).inserted {
        result.append(row)
    }
    return result
}

public enum SupportSearchRowKind: Equatable {
    case chat
    case globalChat
    case publicPost
    case message
}

public struct SupportSearchRow: Equatable {
    public let kind: SupportSearchRowKind
    public let peerId: EnginePeer.Id

    public init(kind: SupportSearchRowKind, peerId: EnginePeer.Id) {
        self.kind = kind
        self.peerId = peerId
    }
}

public func supportSearchResultPeerIds(_ rows: [SupportSearchRow]) -> [EnginePeer.Id] {
    let order: [SupportSearchRowKind] = [.chat, .globalChat, .message]
    var seen = Set<EnginePeer.Id>()
    var result: [EnginePeer.Id] = []
    for kind in order {
        for row in rows where row.kind == kind && seen.insert(row.peerId).inserted {
            result.append(row.peerId)
        }
    }
    return result
}

public func supportSearchRowToSelect(openPeerId: EnginePeer.Id?, selectedRow: Int?, rowPeerIds: [EnginePeer.Id?]) -> Int? {
    guard let openPeerId else {
        return nil
    }
    if let selectedRow, selectedRow >= 0, selectedRow < rowPeerIds.count, rowPeerIds[selectedRow] == openPeerId {
        return selectedRow
    }
    return rowPeerIds.firstIndex(where: { $0 == openPeerId })
}

public func supportSearchRowIsMuted(peer: EnginePeer, muteState: EnginePeer.NotificationSettings.MuteState?, privateChatsEnabled: Bool, groupChatsEnabled: Bool, channelsEnabled: Bool, timestamp: Int32) -> Bool {
    switch muteState {
    case let .muted(until):
        return until >= timestamp
    case .unmuted:
        return false
    case .default, .none:
        switch peer {
        case let .channel(channel):
            if case .broadcast = channel.info {
                return !channelsEnabled
            }
            return !groupChatsEnabled
        case .legacyGroup:
            return !groupChatsEnabled
        default:
            return !privateChatsEnabled
        }
    }
}

public struct SupportSearchReadStateRequests {
    private var requested = Set<EnginePeer.Id>()

    public init() {
    }

    public mutating func take(_ peerIds: [EnginePeer.Id]) -> [EnginePeer.Id] {
        var result: [EnginePeer.Id] = []
        for peerId in peerIds where self.requested.insert(peerId).inserted {
            result.append(peerId)
        }
        return result
    }
}
