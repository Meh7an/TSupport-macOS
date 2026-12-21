import Cocoa
import TGUIKit
import KeyboardKey
import SwiftSignalKit
import Postbox
import TelegramCore
import TelegramContext
import TelegramUtils
import FeatureNavigation
import SupportMode

extension ChatListController {
    var showsSupportQueue: Bool {
        guard self.context.account.supportContext != nil else {
            return false
        }
        switch self.mode {
        case .plain, .folder, .filter:
            return true
        default:
            return false
        }
    }

    func installSupportKeyHandlers() {
        guard self.showsSupportQueue else {
            return
        }
        let owner = SupportKeyHandlerOwner(shortcuts: supportKeyShortcuts(supportContext: self.context.account.supportContext))
        self.supportKeyOwner = owner
        self.registerSupportKeys(owner)
        owner.observe(supportKeyShortcutsSignal(engine: self.context.engine), update: { [weak self] owner in
            guard let self, self.supportKeyOwner === owner else {
                return
            }
            self.context.window.removeAllHandlers(for: owner)
            self.registerSupportKeys(owner)
        })
    }

    func removeSupportKeyHandlers() {
        guard let owner = self.supportKeyOwner else {
            return
        }
        self.supportKeyOwner = nil
        owner.removeFunctionKeyMonitor()
        self.context.window.removeAllHandlers(for: owner)
    }

    private func registerSupportKeys(_ owner: SupportKeyHandlerOwner) {
        let registrations = owner.shortcuts.registrations(scopes: [.mainWindow, .supportChat])
        for registration in registrations {
            guard let key = KeyboardKey(rawValue: registration.keyCode) else {
                continue
            }
            self.context.window.set(handler: { [weak self] event -> KeyHandlerResult in
                return self?.supportKeyPressed(event) ?? .rejected
            }, with: owner, for: key, priority: .high, modifierFlags: registration.modifiers)
        }
        owner.setFunctionKeyMonitor(window: self.context.window, registrations: registrations, handler: { [weak self] event in
            return self?.supportKeyPressed(event) == .invoked
        })
    }

    private var supportHasNoChatOpen: Bool {
        let navigation = self.context.bindings.rootNavigation()
        return FeatureNavigationHooks.shared.emptyChatControllerType().map({ navigation.controller.isKind(of: $0) }) == true
    }

    private func supportKeyPressed(_ event: NSEvent) -> KeyHandlerResult {
        guard !hasModals(self.context.window) else {
            return .rejected
        }
        let scopes: [SupportKeyScope] = self.supportHasNoChatOpen ? [.mainWindow, .supportChat] : [.mainWindow]
        let shortcuts = self.supportKeyOwner?.shortcuts ?? .defaults
        switch shortcuts.result(keyCode: event.keyCode, modifiers: event.modifierFlags, isRepeat: event.isARepeat, scopes: scopes, composerHasSelection: false) {
        case let .perform(action):
            switch action {
            case .previousChat:
                self.supportMoveChatSelection(-1)
            case .nextChat:
                self.supportMoveChatSelection(1)
            case .previousUnreadChat:
                self.supportOpenUnreadChat(downward: false)
            case .nextUnreadChat:
                self.supportOpenUnreadChat(downward: true)
            case .showCurrentChat:
                self.supportShowCurrentChat()
            case .openAbuseBot:
                self.supportOpenAbuseBot()
            case .previousOpenedChat:
                self.supportOpenChatHistory(steps: -1)
            case .nextOpenedChat:
                self.supportOpenChatHistory(steps: 1)
            case .reloadTemplates:
                ChatListUIHooks.shared.supportReloadTemplates(self.context)
            case .muteChat, .closeChat, .sendAndStay:
                return .rejected
            }
            return .invoked
        case .swallow:
            return .invoked
        case .pass:
            return .rejected
        }
    }

    private func supportMoveChatSelection(_ delta: Int) {
        if let search = self.activeLoomSearch {
            search.moveLoomSearchSelection(delta, wraps: true)
        } else if self.genericView.searchView.state == .None {
            _ = self.moveListSelection?(delta, true)
        }
    }

    private func supportOpenChatHistory(steps: Int) {
        guard let supportContext = self.context.account.supportContext else {
            return
        }
        let navigator: SupportChatHistoryNavigator
        if let current = self.supportHistoryNavigator {
            navigator = current
        } else {
            navigator = SupportChatHistoryNavigator(supportContext: supportContext, engine: self.context.engine)
            self.supportHistoryNavigator = navigator
        }
        navigator.go(steps: steps, from: nil, switchTo: { [weak self] peer in
            guard let self, self.supportHasNoChatOpen else {
                return false
            }
            self.open(with: .chatId(.chatList(peer.id), peer.id, -1))
            return true
        })
    }

    private var supportOpenPeerId: PeerId? {
        guard case let .peer(peerId)? = self.previousLocation.0 else {
            return nil
        }
        return peerId
    }

    private func supportOpenUnreadChat(downward: Bool) {
        guard let peerId = self.supportOpenPeerId else {
            return
        }
        let context = self.context
        let filter = self.filterValue.filter
        let searchResultPeerIds = context.account.supportContext?.searchResultPeerIds
        let source = SupportSwitchListSource(chatListFilter: filter, searchResultPeerIds: searchResultPeerIds)
        let target = communityFilterCategories(account: context.account)
        |> take(1)
        |> mapToSignal { categories -> Signal<EnginePeer?, NoError> in
            return context.engine.messages.supportUnreadChat(peerId: peerId, chatListFilterId: source.chatListFilterId, searchResultPeerIds: source.searchResultPeerIds, downward: downward, getFilterPredicate: { data in
                return chatListFilterPredicate(for: filter.withUpdatedData(data), communityCategories: categories) ?? ChatListFilterPredicate(includePeerIds: [], excludePeerIds: [], pinnedPeerIds: [], messageCounterKind: nil, includeAdditionalPeerGroupIds: [], include: { _, _, _, _, _ in
                    return false
                })
            })
        }
        _ = (target |> deliverOnMainQueue).start(next: { [weak self] peer in
            guard let self else {
                return
            }
            if let peer {
                self.open(with: .chatId(.chatList(peer.id), peer.id, -1), close: searchResultPeerIds == nil)
            } else {
                showModalText(for: context.window, text: L.support.switchingNoUnreadChats)
            }
        })
    }

    private func supportShowCurrentChat() {
        guard let peerId = self.supportOpenPeerId else {
            return
        }
        self.supportPendingRevealPeerId = nil
        if let searchController = self.supportSelectedSearchController(), searchController.supportRevealChat(peerId) {
            return
        }
        if self.supportRevealOpenChat(peerId) {
            return
        }
        _ = (self.context.engine.data.get(TelegramEngine.EngineData.Item.Messages.ChatListIndex(id: peerId))
        |> deliverOnMainQueue).start(next: { [weak self] index in
            guard let self, let index else {
                return
            }
            self.supportPendingRevealPeerId = peerId
            self.updateFilter {
                $0.withUpdatedRequest(.Index(index, nil), removeAnimation: true)
            }
        })
    }

    func supportRevealPendingChat() {
        guard let peerId = self.supportPendingRevealPeerId, self.supportRevealOpenChat(peerId) else {
            return
        }
        self.supportPendingRevealPeerId = nil
    }

    public func supportOpenAbuseBot() {
        guard self.context.account.supportContext != nil else {
            return
        }
        let resolve = self.context.engine.peers.resolvePeerByName(name: supportAbuseBotUsername, referrer: nil)
        |> mapToSignal { result -> Signal<EnginePeer?, NoError> in
            guard case let .result(peer) = result else {
                return .complete()
            }
            return .single(peer)
        }
        |> take(1)
        _ = showModalProgress(signal: resolve, for: self.context.window, timeout: 0.5).start(next: { [weak self] peer in
            guard let self, let peer else {
                return
            }
            self.open(with: .chatId(.chatList(peer.id), peer.id, -1))
        })
    }
}
