import Cocoa
import TGUIKit
import Postbox
import SwiftSignalKit
import TelegramCore
import TelegramContext
import TelegramUtils
import ChatHistoryModel
import LocalAnimations
import SupportMode

private var supportDoneGuard = SupportDoneGuard()

extension ChatController {
    var isSupportSwitchChat: Bool {
        return self.context.account.supportContext != nil && self.supportClaimPeerId != nil
    }

    func startSupportSwitchState() -> Disposable {
        guard self.isSupportSwitchChat else {
            return EmptyDisposable
        }
        self.chatInteraction.supportSendWithoutSwitching = { [weak self] silent, atDate, messageEffect in
            guard let self else {
                return
            }
            self.supportSwitchSuppressed = true
            self.chatInteraction.sendMessage(silent, atDate, messageEffect)
            self.supportSwitchSuppressed = false
        }
        self.chatInteraction.supportDone = { [weak self] isRepeat in
            self?.supportDone(isRepeat: isRepeat)
        }
        let behavior = self.context.engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.ApplicationSpecificPreference(key: PreferencesKeys.supportSettings))
        |> map { entry -> SupportSwitchBehavior in
            return (entry?.get(SupportSettings.self) ?? .default).switchBehavior
        }
        |> distinctUntilChanged
        let preload = MetaDisposable()
        let state = combineLatest(queue: .mainQueue(), behavior, communityFilterCategories(account: self.context.account)).start(next: { [weak self] behavior, categories in
            guard let self else {
                return
            }
            self.chatInteraction.supportSwitchBehavior = behavior
            self.supportCommunityCategories = categories
            preload.set(self.supportSwitchPreload())
        })
        return ActionDisposable {
            state.dispose()
            preload.dispose()
        }
    }

    private func supportSwitchPreload() -> Disposable {
        guard let peerId = self.supportClaimPeerId else {
            return EmptyDisposable
        }
        let context = self.context
        let filter = ChatUIHooks.shared.supportChatListFilter?(context) ?? .allChats
        let categories = self.supportCommunityCategories
        let source = SupportSwitchListSource(chatListFilter: filter, searchResultPeerIds: context.account.supportContext?.searchResultPeerIds)
        return (context.engine.messages.supportSwitchTargetUpdates(peerId: peerId, chatListFilterId: source.chatListFilterId, searchResultPeerIds: {
            return SupportSwitchListSource(chatListFilter: filter, searchResultPeerIds: context.account.supportContext?.searchResultPeerIds).searchResultPeerIds
        }, getFilterPredicate: { data in
            return chatListFilterPredicate(for: filter.withUpdatedData(data), communityCategories: categories) ?? ChatListFilterPredicate(includePeerIds: [], excludePeerIds: [], pinnedPeerIds: [], messageCounterKind: nil, includeAdditionalPeerGroupIds: [], include: { _, _, _, _, _ in
                return false
            })
        })
        |> mapToSignal { target -> Signal<Never, NoError> in
            guard let target else {
                return .complete()
            }
            return preloadedChatHistoryViewForLocation(.Initial(count: 50, scrollPosition: nil), context: context, chatLocation: .peer(target), chatLocationContextHolder: Atomic(value: nil), tag: nil, additionalData: [])
            |> ignoreValues
        }).start()
    }

    func supportSwitchTargetBeforeSend(isRequested: Bool) -> Signal<EnginePeer?, NoError>? {
        guard isRequested, self.isSupportSwitchChat, let peerId = self.supportClaimPeerId else {
            return nil
        }
        let target = Promise<EnginePeer?>()
        target.set(self.supportSwitchSignal(peerId: peerId, request: { engine, filterId, searchResultPeerIds, predicate in
            return engine.messages.supportSwitchTarget(peerId: peerId, chatListFilterId: filterId, searchResultPeerIds: searchResultPeerIds, getFilterPredicate: predicate)
        }))
        return target.get() |> take(1)
    }

    func supportFinishSend(target: Signal<EnginePeer?, NoError>?, otherwise: @escaping () -> Void) {
        guard let target else {
            otherwise()
            return
        }
        _ = (target |> deliverOnMainQueue).start(next: { [weak self] peer in
            if let self, let peer, self.supportSwitch(to: peer) {
                return
            }
            otherwise()
        })
    }

    @discardableResult
    func supportSwitch(to peer: EnginePeer) -> Bool {
        guard !self.context.isExternal, let navigation = self.navigationController, navigation.controller === self, let switchToChat = ChatUIHooks.shared.supportSwitchToChat else {
            return false
        }
        if self.nextTransaction.isExutable {
            _ = self.nextTransaction.execute()
        }
        supportDoneGuard.didSwitch(to: peer.id, at: CACurrentMediaTime())
        switchToChat(navigation, self.context, peer.id)
        return true
    }

    private func supportDone(isRepeat: Bool) {
        guard let peerId = self.supportClaimPeerId else {
            self.chatInteraction.scrollToLatest(true)
            return
        }
        let context = self.context
        _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Messages.PeerReadCounters(id: peerId))
        |> deliverOnMainQueue).start(next: { [weak self] readCounters in
            guard let self else {
                return
            }
            switch supportEmptyReturn(isSupportChat: self.isSupportSwitchChat, isUnread: readCounters.isUnread, isRepeat: isRepeat) {
            case .scrollToEnd:
                self.chatInteraction.scrollToLatest(true)
            case .done:
                guard supportDoneGuard.acceptsDone(in: peerId, at: CACurrentMediaTime()) else {
                    return
                }
                self.supportMarkDone(peerId: peerId)
            }
        })
    }

    private func supportMarkDone(peerId: PeerId) {
        let window = self.context.window
        _ = (self.supportSwitchSignal(peerId: peerId, request: { engine, filterId, searchResultPeerIds, predicate in
            return engine.messages.supportMarkDone(peerId: peerId, chatListFilterId: filterId, searchResultPeerIds: searchResultPeerIds, getFilterPredicate: predicate)
        })
        |> deliverOnMainQueue).start(next: { [weak self] result in
            guard let self else {
                return
            }
            switch result {
            case let .switchTo(peer):
                if !self.supportSwitch(to: peer) {
                    self.chatInteraction.scrollToLatest(true)
                }
            case .noUnreadChatLeft:
                showModalText(for: window, text: L.support.switchingNoUnreadChats)
                self.chatInteraction.scrollToLatest(true)
            case .stay:
                self.chatInteraction.scrollToLatest(true)
            }
        })
    }

    private func supportSwitchSignal<T>(peerId: PeerId, request: (TelegramEngine, Int32?, [PeerId]?, @escaping (ChatListFilterData) -> ChatListFilterPredicate) -> Signal<T, NoError>) -> Signal<T, NoError> {
        let filter = ChatUIHooks.shared.supportChatListFilter?(self.context) ?? .allChats
        let source = SupportSwitchListSource(chatListFilter: filter, searchResultPeerIds: self.context.account.supportContext?.searchResultPeerIds)
        let categories = self.supportCommunityCategories
        return request(self.context.engine, source.chatListFilterId, source.searchResultPeerIds, { data in
            return chatListFilterPredicate(for: filter.withUpdatedData(data), communityCategories: categories) ?? ChatListFilterPredicate(includePeerIds: [], excludePeerIds: [], pinnedPeerIds: [], messageCounterKind: nil, includeAdditionalPeerGroupIds: [], include: { _, _, _, _, _ in
                return false
            })
        })
    }

    func supportSendWithoutSwitchingMenuItem() -> ContextMenuItem? {
        guard let send = self.chatInteraction.supportSendWithoutSwitching, supportShowsSendWithoutSwitching(isSupportChat: self.isSupportSwitchChat, behavior: self.chatInteraction.supportSwitchBehavior) else {
            return nil
        }
        return ContextMenuItem(L.support.switchingSendWithoutSwitching, handler: { [weak self] in
            send(false, nil, self?.chatInteraction.presentation.messageEffect)
        }, itemImage: MenuAnimation.menu_send_now.value)
    }
}

func supportDividerReadIndex(boundary: Int32, entries: [MessageHistoryEntry]) -> MessageIndex? {
    let messages = entries.map { entry in
        return SupportDividerMessage(id: entry.message.id.id, isIncoming: entry.message.flags.contains(.Incoming), isCloud: entry.message.id.namespace == Namespaces.Message.Cloud)
    }
    guard case let .before(position) = supportUnreadDivider(boundary: boundary, messages: messages) else {
        return nil
    }
    if position > 0 {
        return entries[position - 1].index
    }
    let target = entries[position].index
    return MessageIndex(id: MessageId(peerId: target.id.peerId, namespace: target.id.namespace, id: target.id.id - 1), timestamp: target.timestamp)
}

final class SupportDividerUpdater {
    private struct State {
        var boundary: Int32??
        var entries: [MessageHistoryEntry]?
        var applied: MessageIndex??
    }

    private let maxReadIndex: ValuePromise<MessageIndex?>
    private let state = Atomic<State>(value: State(boundary: nil, entries: nil, applied: nil))

    init(maxReadIndex: ValuePromise<MessageIndex?>) {
        self.maxReadIndex = maxReadIndex
    }

    func setBoundary(_ boundary: Int32?) {
        self.update { $0.boundary = .some(boundary) }
    }

    func setEntries(_ entries: [MessageHistoryEntry]) {
        self.update { $0.entries = entries }
    }

    private func update(_ f: (inout State) -> Void) {
        var changed: MessageIndex??
        _ = self.state.modify { current in
            var current = current
            f(&current)
            guard case let .some(.some(boundary)) = current.boundary, let entries = current.entries else {
                return current
            }
            let index = supportDividerReadIndex(boundary: boundary, entries: entries)
            if current.applied != .some(index) {
                current.applied = .some(index)
                changed = .some(index)
            }
            return current
        }
        if case let .some(index) = changed {
            self.maxReadIndex.set(index)
        }
    }
}
