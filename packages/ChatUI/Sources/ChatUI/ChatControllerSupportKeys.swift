import Cocoa
import TGUIKit
import KeyboardKey
import SwiftSignalKit
import Postbox
import TelegramCore
import TelegramContext
import SupportMode

extension ChatController {
    func installSupportKeyHandlers() {
        guard self.context.account.supportContext != nil, case .history = self.mode, case .peer = self.chatLocation else {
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
        let registrations = owner.shortcuts.registrations(scopes: [.supportChat, .chat])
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

    func makeSupportReplyRecorder() -> SupportReplyRecorder? {
        guard let supportContext = self.context.account.supportContext, let peerId = self.supportClaimPeerId else {
            return nil
        }
        return SupportReplyRecorder(record: { [weak supportContext] in
            supportContext?.pushChatHistory(peerId: peerId)
        })
    }

    private func supportKeyPressed(_ event: NSEvent) -> KeyHandlerResult {
        guard let window = self.window, !hasModals(window) else {
            return .rejected
        }
        let scopes: [SupportKeyScope] = self.isSupportSwitchChat ? [.supportChat, .chat] : [.chat]
        let hasSelection = self.genericView.inputView.textView.selectedRange.length > 0
        let shortcuts = self.supportKeyOwner?.shortcuts ?? .defaults
        switch shortcuts.result(keyCode: event.keyCode, modifiers: event.modifierFlags, isRepeat: event.isARepeat, scopes: scopes, composerHasSelection: hasSelection) {
        case let .perform(action):
            return self.performSupportKey(action, event: event) ? .invoked : .rejected
        case .swallow:
            return .invoked
        case .pass:
            return .rejected
        }
    }

    private func performSupportKey(_ action: SupportKeyAction, event: NSEvent) -> Bool {
        switch action {
        case .previousOpenedChat:
            self.supportMoveThroughChatHistory(steps: -1)
        case .nextOpenedChat:
            self.supportMoveThroughChatHistory(steps: 1)
        case .muteChat:
            _ = self.context.engine.peers.togglePeerMuted(peerId: self.chatLocation.peerId, threadId: nil).start()
        case .sendAndStay:
            return self.genericView.inputView.supportSendAndStay(event)
        case .closeChat:
            self.supportCloseChat()
        case .previousChat, .nextChat, .previousUnreadChat, .nextUnreadChat, .showCurrentChat, .openAbuseBot, .reloadTemplates:
            return false
        }
        return true
    }

    func supportEscapeKeyResult(_ result: KeyHandlerResult) -> KeyHandlerResult {
        guard result == .rejected, let owner = self.supportKeyOwner, !owner.shortcuts.escapeClosesChat else {
            return result
        }
        return .invoked
    }

    private func supportCloseChat() {
        if let panel = self.supportTemplatesPanel, panel.view.superview != nil, panel.navKey("escape") {
            return
        }
        if self.chatEscapeKeyAction() == .rejected {
            self.navigationController?.back()
        }
    }

    private func supportMoveThroughChatHistory(steps: Int) {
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
        navigator.go(steps: steps, from: self.supportClaimPeerId, switchTo: { [weak self] peer in
            return self?.supportSwitch(to: peer) ?? false
        })
    }
}

final class SupportReplyRecorder {
    private let detector = Atomic<SupportReplyDetector>(value: SupportReplyDetector())
    private let record: () -> Void

    init(record: @escaping () -> Void) {
        self.record = record
    }

    func setEntries(_ entries: [MessageHistoryEntry]) {
        let pendingIds = entries.compactMap { entry -> Int32? in
            let message = entry.message
            guard message.id.namespace == Namespaces.Message.Local, message.flags.contains(.Unsent), !message.flags.contains(.Incoming) else {
                return nil
            }
            return message.id.id
        }
        var replied = false
        _ = self.detector.modify { current in
            var current = current
            replied = current.update(pendingOutgoingIds: pendingIds)
            return current
        }
        if replied {
            self.record()
        }
    }
}
