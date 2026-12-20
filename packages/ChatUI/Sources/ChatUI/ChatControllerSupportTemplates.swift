import Cocoa
import TGUIKit
import KeyboardKey
import Postbox
import TelegramCore
import TelegramContext
import ChatPermissions
import ChatHistoryModel
import InputView
import InputDataUI
import LoomCore
import RichTextEditorViews
import SupportMode

final class SupportTemplatesHandlerOwner: NSObject {
}

func supportConfirmContactTemplate(context: any AccountContextProtocol, template: SupportContactTemplate, canSendWithoutSwitching: Bool, completion: @escaping (SupportContactTemplateAction?) -> Void) {
    var isResolved = false
    let resolve: (SupportContactTemplateAction?) -> Void = { action in
        guard !isResolved else {
            return
        }
        isResolved = true
        completion(action)
    }
    let state: [String: Value] = [
        "text": .string(template.text),
        "firstName": .string(template.firstName),
        "lastName": .string(template.lastName),
        "phone": .string(template.phone),
        "canSendWithoutSwitching": .bool(canSendWithoutSwitching),
    ]
    guard let modal = LoomScreens.modal("support.contact_template", context: context, state: state, onResult: { value in
        resolve(value.asString.flatMap(SupportContactTemplateAction.init(rawValue:)))
    }, onClose: {
        resolve(nil)
    }) else {
        resolve(nil)
        return
    }
    showModal(with: modal, for: context.window)
}

func supportContactEnqueueMessage(_ contact: TelegramMediaContact, threadId: Int64?, atDate: Date?, repeatPeriod: Int32?) -> EnqueueMessage {
    var attributes: [MessageAttribute] = []
    if let atDate {
        attributes.append(OutgoingScheduleInfoMessageAttribute(scheduleTime: Int32(min(atDate.timeIntervalSince1970, Double(scheduleWhenOnlineTimestamp))), repeatPeriod: repeatPeriod))
    }
    return .message(text: "", attributes: attributes, inlineStickers: [:], mediaReference: AnyMediaReference.standalone(media: contact), threadId: threadId, replyToMessageId: nil, replyToStoryId: nil, localGroupingKey: nil, correlationId: nil, bubbleUpEmojiOrStickersets: [])
}

extension ChatPresentationInterfaceState {
    var supportAbilityToSendContact: Bool {
        guard self.state == .normal else {
            return false
        }
        if let suggestPost = self.interfaceState.suggestPost, suggestPost.amount == nil {
            return false
        }
        if let slowMode = self.slowMode, slowMode.hasLocked || self.slowModeMultipleLocked {
            return false
        }
        return true
    }
}

func supportTemplatesContactHost(chatInteraction: ChatInteraction, isEditing: @escaping () -> Bool, send: @escaping (TelegramMediaContact, Bool) -> Void) -> SupportTemplatesContactHost {
    let context = chatInteraction.interactionContext
    return SupportTemplatesContactHost(isEditing: isEditing, canSendWithoutSwitching: { [weak chatInteraction] in
        guard let chatInteraction, chatInteraction.supportSendWithoutSwitching != nil else {
            return false
        }
        return supportShowsSendWithoutSwitching(isSupportChat: true, behavior: chatInteraction.supportSwitchBehavior)
    }, checkSend: { [weak chatInteraction] contact in
        guard let chatInteraction, let peer = chatInteraction.peer else {
            return false
        }
        let presentation = chatInteraction.presentation
        if let text = permissionText(from: peer, for: .banSendText, cachedData: presentation.cachedData) {
            showModalText(for: context.window, text: text)
            return false
        }
        return peer.canSendMessage(chatInteraction.mode.isThreadMode, media: contact, threadData: presentation.threadInfo, cachedData: presentation.cachedData)
    }, notice: { text in
        showModalText(for: context.window, text: text)
    }, confirm: { template, canSendWithoutSwitching, completion in
        supportConfirmContactTemplate(context: context, template: template, canSendWithoutSwitching: canSendWithoutSwitching, completion: completion)
    }, send: send)
}

@available(macOS 12, *)
func supportTemplatesEditorTarget(_ editor: RichTextEditorView, contact: SupportTemplatesContactHost?) -> SupportTemplatesInputTarget {
    return SupportTemplatesInputTarget(caretText: { [weak editor] in
        guard let caret = editor?.caretText() else {
            return nil
        }
        return (text: caret.text, selection: caret.selection)
    }, replace: { [weak editor] range, value in
        guard let editor, let caret = editor.caretText() else {
            return
        }
        editor.replaceCaretText(range ?? caret.selection, of: caret, with: value)
    }, focus: { [weak editor] in
        guard let editor else {
            return
        }
        _ = editor.window?.makeFirstResponder(editor.inputResponder)
    }, contact: contact)
}

extension ChatController {
    func startSupportTemplates() {
        guard self.isSupportSwitchChat, self.supportTemplatesInput == nil else {
            return
        }
        let input = SupportTemplatesInput(context: self.context)
        input.target = { [weak self] in
            return self?.supportTemplatesTarget()
        }
        input.display = { [weak self] content in
            self?.showSupportTemplates(content)
        }
        self.supportTemplatesInput = input
        self.genericView.inputView.supportTemplatesPressed = { [weak input] in
            input?.buttonPressed()
        }
        self.genericView.inputView.supportRichDraftChanged = { [weak input] in
            input?.textChanged()
        }
        let context = self.context
        self.chatInteraction.makeSupportTemplatesInput = {
            return SupportTemplatesInput(context: context)
        }
        self.chatInteraction.supportSendContact = { [weak self] contact, switches in
            self?.supportSendContactAlone(contact, switches: switches)
        }
        input.stateChanged = { [weak self] isAvailable, isOpen in
            guard let self else {
                return
            }
            self.genericView.inputView.setSupportTemplates(visible: isAvailable, active: isOpen, animated: self.isLoaded() && self.genericView.window != nil)
        }
    }

    func installSupportTemplatesTabHandler() {
        guard self.supportTemplatesInput != nil else {
            return
        }
        self.context.window.set(handler: { [weak self] event -> KeyHandlerResult in
            guard let self, let window = self.window, !hasModals(window), let input = self.supportTemplatesInput, self.supportComposerIsFocused else {
                return .rejected
            }
            return input.tab(backward: event.modifierFlags.contains(.shift)) ? .invoked : .rejected
        }, with: self, for: .Tab, priority: .high)
    }

    func supportTemplatesTextChanged() {
        self.supportTemplatesInput?.textChanged()
    }

    var isShowingSupportTemplates: Bool {
        return self.supportTemplatesPanel?.view.superview != nil
    }

    private var supportComposerIsFocused: Bool {
        guard let responder = self.window?.firstResponder else {
            return false
        }
        if #available(macOS 12, *), let editor = self.genericView.inputView.supportRichDraftPreview?.inlineRichEditor {
            return responder === editor.inputResponder && !editor.isCaretInTable
        }
        return responder === self.genericView.inputView.textView.inputView
    }

    private func supportTemplatesTarget() -> SupportTemplatesInputTarget {
        let chatInteraction = self.chatInteraction
        let contact = supportTemplatesContactHost(chatInteraction: chatInteraction, isEditing: { [weak chatInteraction] in
            return chatInteraction?.presentation.interfaceState.editState != nil
        }, send: { [weak self] contact, switches in
            self?.supportSendContact(contact, switches: switches)
        })
        if #available(macOS 12, *), let editor = self.genericView.inputView.supportRichDraftPreview?.inlineRichEditor {
            return supportTemplatesEditorTarget(editor, contact: contact)
        }
        let textView = self.genericView.inputView.textView
        return SupportTemplatesInputTarget(caretText: {
            let input = chatInteraction.presentation.effectiveInput
            return (text: input.inputText, selection: NSRange(location: input.selectionRange.lowerBound, length: input.selectionRange.count))
        }, replace: { range, value in
            let selection = chatInteraction.presentation.effectiveInput.selectionRange
            let replaced = range.map { $0.location ..< $0.location + $0.length } ?? selection
            textView.inputView.breakUndoCoalescing()
            _ = chatInteraction.appendText(value, selectedRange: replaced)
            textView.inputView.breakUndoCoalescing()
        }, focus: { [weak self] in
            guard let self else {
                return
            }
            _ = self.window?.makeFirstResponder(self.genericView.inputView.textView.inputView)
        }, contact: contact)
    }

    private func supportSendContact(_ contact: TelegramMediaContact, switches: Bool) {
        self.supportPendingContact = contact
        self.supportSwitchSuppressed = !switches
        self.chatInteraction.sendMessage(false, nil, self.chatInteraction.presentation.messageEffect)
        self.supportSwitchSuppressed = false
        self.supportPendingContact = nil
    }

    private func supportSendContactAlone(_ contact: TelegramMediaContact, switches: Bool) {
        let chatInteraction = self.chatInteraction
        confirmChatPaidMessages(chatInteraction, count: 1, analyticsContext: chatInteraction.captureAnalyticsContext(), invoke: { [weak self] in
            self?.supportEnqueueContactAlone(contact, switches: switches)
        })
    }

    private func supportEnqueueContactAlone(_ contact: TelegramMediaContact, switches: Bool) {
        let chatInteraction = self.chatInteraction
        let presentation = chatInteraction.presentation
        let reply = presentation.interfaceState.replyMessageId ?? richTextThreadReplySubject(chatInteraction: chatInteraction)
        let supportTarget = self.supportSwitchTargetBeforeSend(isRequested: switches)
        _ = Sender.enqueue(media: [contact], caption: ChatTextInputState(), context: self.context, peerId: chatInteraction.peerId, replyId: reply, threadId: chatInteraction.chatLocation.threadId, sendAsPeerId: presentation.currentSendAsPeerId, sendPaidMessageStars: presentation.sendPaidMessageStars).start(completed: { [weak self] in
            self?.supportFinishSend(target: supportTarget, otherwise: {})
        })
        chatInteraction.update { $0.updatedInterfaceState { $0.withUpdatedReplyMessageId(nil) } }
    }

    private func makeSupportTemplatesPanel() -> ChatSupportTemplatesPanel? {
        if let panel = self.supportTemplatesPanel {
            return panel
        }
        guard let panel = ChatSupportTemplatesPanel(context: self.context) else {
            return nil
        }
        panel.choose = { [weak self] index in
            self?.supportTemplatesInput?.choose(index: index)
        }
        panel.search = { [weak self] query in
            self?.supportTemplatesInput?.searchChanged(query)
        }
        panel.dismiss = { [weak self] in
            self?.supportTemplatesInput?.dismiss()
        }
        self.supportTemplatesPanel = panel
        return panel
    }

    private func showSupportTemplates(_ content: SupportTemplatesPanelContent?) {
        let genericView = self.genericView
        guard let content else {
            self.hideSupportTemplatesPanel()
            genericView.inputContextHelper.context(with: self.chatInteraction.presentation.inputQueryResult, for: genericView, relativeView: genericView.inputView.textFieldContainer, animated: true)
            return
        }
        guard let panel = self.makeSupportTemplatesPanel() else {
            return
        }
        genericView.inputContextHelper.context(with: nil, for: genericView, relativeView: genericView.inputView.textFieldContainer, animated: false)
        let width = genericView.supportTemplatesPanelFrame(height: 0).width
        let wasShown = panel.view.superview != nil
        let wasSearch = panel.mode == SupportTemplatesPanelContent.Mode.search.rawValue
        panel.update(mode: content.mode.rawValue, rows: content.rows, width: width)
        let frame = genericView.supportTemplatesPanelFrame(height: panel.height)
        if !wasShown {
            panel.view.frame = frame
            panel.view.layer?.opacity = 0
            genericView.addSubview(panel.view, positioned: .below, relativeTo: genericView.inputView)
            genericView.supportTemplatesPanelView = panel.view
            panel.view.change(opacity: 1, animated: true)
            self.installSupportTemplatesPanelHandlers()
        } else {
            panel.view.frame = frame
        }
        panel.view.loomContent?.frame = panel.view.bounds
        if content.mode == .search && (!wasShown || !wasSearch) {
            panel.focusSearch()
        }
    }

    private func hideSupportTemplatesPanel() {
        guard let panel = self.supportTemplatesPanel, panel.view.superview != nil else {
            return
        }
        self.context.window.removeAllHandlers(for: self.supportTemplatesHandlers)
        self.genericView.supportTemplatesPanelView = nil
        panel.view.removeFromSuperview()
    }

    private func installSupportTemplatesPanelHandlers() {
        let window = self.context.window
        let owner = self.supportTemplatesHandlers
        let keys: [(KeyboardKey, String)] = [(.DownArrow, "down"), (.UpArrow, "up"), (.Return, "return"), (.Escape, "escape"), (.Tab, "tab")]
        for (key, name) in keys {
            window.set(handler: { [weak self] event -> KeyHandlerResult in
                guard let self, let panel = self.supportTemplatesPanel, panel.view.superview != nil else {
                    return .rejected
                }
                if name == "tab" && event.modifierFlags.contains(.shift) {
                    return .rejected
                }
                if panel.navKey(name) {
                    return .invoked
                }
                return name == "up" || name == "down" ? .invokeNext : .rejected
            }, with: owner, for: key, priority: .modal)
        }
        window.set(mouseHandler: { [weak self] event -> KeyHandlerResult in
            guard let self, let panel = self.supportTemplatesPanel, panel.view.superview != nil, let input = self.supportTemplatesInput, input.isSearching else {
                return .rejected
            }
            let point = panel.view.convert(event.locationInWindow, from: nil)
            if !NSPointInRect(point, panel.view.bounds) {
                input.close(refocus: false)
            }
            return .rejected
        }, with: owner, for: .leftMouseDown, priority: .modal)
    }
}
