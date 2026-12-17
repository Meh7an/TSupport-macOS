import AppKit
import TelegramCore

public enum SupportSwitchListSource: Equatable {
    case chatList(filterId: Int32?)
    case search(peerIds: [EnginePeer.Id])

    public init(chatListFilter: ChatListFilter) {
        if case let .filter(id, _, _, _) = chatListFilter {
            self = .chatList(filterId: id)
        } else {
            self = .chatList(filterId: nil)
        }
    }

    public var chatListFilterId: Int32? {
        if case let .chatList(filterId) = self {
            return filterId
        }
        return nil
    }

    public var searchResultPeerIds: [EnginePeer.Id]? {
        if case let .search(peerIds) = self {
            return peerIds
        }
        return nil
    }
}

public enum SupportReturnKey: Equatable {
    case regular
    case sendWithoutSwitching
}

public func supportReturnKey(modifiers: NSEvent.ModifierFlags) -> SupportReturnKey {
    let flags = modifiers.intersection([.shift, .command, .control, .option])
    if flags == [.shift, .control] {
        return .sendWithoutSwitching
    }
    return .regular
}

public enum SupportEmptyReturn: Equatable {
    case done
    case scrollToEnd
}

public func supportEmptyReturn(isSupportChat: Bool, isUnread: Bool, isRepeat: Bool) -> SupportEmptyReturn {
    if isSupportChat, isUnread, !isRepeat {
        return .done
    }
    return .scrollToEnd
}

public func supportSendRequestsSwitch(isSupportChat: Bool, isRequested: Bool, isSilent: Bool, isScheduled: Bool) -> Bool {
    return isSupportChat && isRequested && !isSilent && !isScheduled
}

public func supportShowsSendWithoutSwitching(isSupportChat: Bool, behavior: SupportSwitchBehavior) -> Bool {
    return isSupportChat && behavior != .none
}

public struct SupportDoneGuard {
    public static let interval: Double = 0.5

    private var switchedPeerId: EnginePeer.Id?
    private var ignoredUntil: Double = 0

    public init() {
    }

    public mutating func didSwitch(to peerId: EnginePeer.Id, at time: Double) {
        self.switchedPeerId = peerId
        self.ignoredUntil = time + SupportDoneGuard.interval
    }

    public func acceptsDone(in peerId: EnginePeer.Id, at time: Double) -> Bool {
        return peerId != self.switchedPeerId || time >= self.ignoredUntil
    }
}

public struct SupportDividerMessage: Equatable {
    public let id: Int32
    public let isIncoming: Bool
    public let isCloud: Bool

    public init(id: Int32, isIncoming: Bool, isCloud: Bool) {
        self.id = id
        self.isIncoming = isIncoming
        self.isCloud = isCloud
    }
}

public enum SupportUnreadDivider: Equatable {
    case stock
    case none
    case before(Int)
}

public func supportUnreadDivider(boundary: Int32?, messages: [SupportDividerMessage]) -> SupportUnreadDivider {
    guard let boundary else {
        return .stock
    }
    guard let position = messages.firstIndex(where: { $0.isCloud && $0.isIncoming && $0.id > boundary }) else {
        return .none
    }
    return .before(position)
}
