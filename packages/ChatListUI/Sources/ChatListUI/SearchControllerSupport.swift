import Cocoa
import SwiftSignalKit
import Postbox
import TelegramCore
import TelegramContext
import SupportMode

struct SupportSearchDecoration {
    let groupsByChat: Bool
    let readStates: [PeerId: EnginePeerReadCounters]
}

func supportSearchPaneOf(isQueueList: Bool, target: SearchControllerTarget, tags: SearchTags?) -> SupportSearchPane {
    guard case .common = target else {
        return .other
    }
    let tags = tags ?? SearchTags(messageTags: nil, peerTag: nil)
    return supportSearchPane(isQueueList: isQueueList, hasMessageTags: tags.messageTags != nil, hasPeerTag: tags.peerTag != nil, hasListType: tags.listType != nil, hasHashtagText: tags.text != nil, publicPosts: tags.publicPosts, myMessages: tags.myMessages)
}

func supportShowsActiveChats(pane: SupportSearchPane, target: SearchControllerTarget) -> Bool {
    guard pane == .chats, case let .common(groupId) = target else {
        return false
    }
    return groupId == .root
}

func supportSearchMessagePeer(_ message: Message) -> Peer? {
    if let group = message.peers[message.id.peerId] as? TelegramGroup, let migrationReference = group.migrationReference, let channel = message.peers[migrationReference.peerId] {
        return channel
    }
    return message.peers[message.id.peerId]
}

func supportSearchMessagePeerId(_ message: Message) -> PeerId {
    return supportSearchMessagePeer(message)?.id ?? message.id.peerId
}

func supportSearchDecoration(context: any AccountContextProtocol, messages: [Message], requests: Atomic<SupportSearchReadStateRequests>, fetches: DisposableSet) -> Signal<SupportSearchDecoration, NoError> {
    var peers: [EnginePeer] = []
    var seen = Set<PeerId>()
    for message in messages {
        if let peer = supportSearchMessagePeer(message), seen.insert(peer.id).inserted {
            peers.append(EnginePeer(peer))
        }
    }
    let peerIds = peers.map(\.id)

    var newPeerIds: [PeerId] = []
    _ = requests.modify { current in
        var current = current
        newPeerIds = current.take(peerIds)
        return current
    }
    if !newPeerIds.isEmpty {
        let fetch = Set(newPeerIds)
        fetches.add(context.engine.messages.supportFetchSearchReadStates(peers: peers.filter { fetch.contains($0.id) }).start())
    }

    let allSearchResults = context.engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.ApplicationSpecificPreference(key: PreferencesKeys.supportSettings))
    |> map { entry -> Bool in
        return (entry?.get(SupportSettings.self) ?? .default).allSearchResults
    }
    |> distinctUntilChanged

    guard !peerIds.isEmpty else {
        return allSearchResults |> map { allSearchResults in
            return SupportSearchDecoration(groupsByChat: !allSearchResults, readStates: [:])
        }
    }

    let readCounters = context.engine.data.subscribe(EngineDataMap(peerIds.map(TelegramEngine.EngineData.Item.Messages.PeerReadCounters.init(id:))))
    let notificationSettings = context.engine.data.subscribe(EngineDataMap(peerIds.map(TelegramEngine.EngineData.Item.Peer.NotificationSettings.init(id:))))
    let globalNotificationSettings = context.engine.data.subscribe(TelegramEngine.EngineData.Item.NotificationSettings.Global())

    return combineLatest(allSearchResults, readCounters, notificationSettings, globalNotificationSettings)
    |> map { allSearchResults, readCounters, notificationSettings, globalNotificationSettings -> SupportSearchDecoration in
        let timestamp = Int32(CFAbsoluteTimeGetCurrent() + NSTimeIntervalSince1970)
        var readStates: [PeerId: EnginePeerReadCounters] = [:]
        for peer in peers {
            guard var counters = readCounters[peer.id] else {
                continue
            }
            counters.isMuted = supportSearchRowIsMuted(peer: peer, muteState: notificationSettings[peer.id]?.muteState, privateChatsEnabled: globalNotificationSettings.privateChats.enabled, groupChatsEnabled: globalNotificationSettings.groupChats.enabled, channelsEnabled: globalNotificationSettings.channels.enabled, timestamp: timestamp)
            readStates[peer.id] = counters
        }
        return SupportSearchDecoration(groupsByChat: !allSearchResults, readStates: readStates)
    }
}

func supportSearchBadge(_ counters: EnginePeerReadCounters?) -> UnreadSearchBadge {
    guard let counters else {
        return .none
    }
    let count = counters.count
    guard count > 0 else {
        return .none
    }
    return counters.isMuted ? .muted(count) : .unmuted(count)
}

func supportActiveChatBadge(_ chat: SupportActiveChat, global: EngineGlobalNotificationSettings) -> UnreadSearchBadge {
    guard chat.peer.unreadCount > 0 else {
        return .none
    }
    let muteState = chat.peer.notificationSettings.map { EnginePeer.NotificationSettings($0).muteState }
    let isMuted = chat.peer.peer.chatMainPeer.map { peer in
        supportSearchRowIsMuted(peer: EnginePeer(peer), muteState: muteState, privateChatsEnabled: global.privateChats.enabled, groupChatsEnabled: global.groupChats.enabled, channelsEnabled: global.channels.enabled, timestamp: Int32(CFAbsoluteTimeGetCurrent() + NSTimeIntervalSince1970))
    } ?? false
    return isMuted ? .muted(chat.peer.unreadCount) : .unmuted(chat.peer.unreadCount)
}
