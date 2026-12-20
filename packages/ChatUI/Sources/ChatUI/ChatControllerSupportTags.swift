import Cocoa
import Postbox
import SwiftSignalKit
import TelegramCore
import TelegramContext
import TelegramTheme
import ChatHistoryModel
import InputView
import SupportMode

extension ChatController {
    func startSupportTrailingTags() {
        let context = self.context
        guard let supportContext = context.account.supportContext else {
            return
        }
        let current = supportContext.currentTrailingTags ? SupportTrailingTagsSettings(collapsesMiddle: supportContext.currentCollapseMiddleTags) : nil
        updateState { state in
            var state = state
            state.supportTrailingTags = current
            return state
        }
        let settings = context.engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.ApplicationSpecificPreference(key: PreferencesKeys.supportSettings))
        |> map { entry -> SupportTrailingTagsSettings? in
            return supportTrailingTagsSettings(isSupportMode: true, settings: entry?.get(SupportSettings.self) ?? .default)
        }
        |> distinctUntilChanged
        |> deliverOnMainQueue
        presentationDisposable.add(settings.start(next: { [weak self] settings in
            self?.updateState { state in
                var state = state
                state.supportTrailingTags = settings
                return state
            }
        }))
        chatInteraction.toggleTrailingTags = { [weak self] messageId, expanded in
            self?.updateState { state in
                var state = state
                state.trailingTagsToggled[messageId] = expanded
                return state
            }
        }
    }
}

func supportTrailingTagsExpanded(entries: [MessageHistoryEntry], maxReadIndex: MessageIndex?, settings: SupportTrailingTagsSettings?, cachedData: CachedPeerData?, searchState: SearchMessagesResultState?, reachesStart: Bool, reachesEnd: Bool, toggled: [MessageId: Bool], accountPeerId: PeerId) -> [MessageId: Bool] {
    guard let settings else {
        return [:]
    }
    let messages = entries.map { entry -> SupportTaggedMessage in
        let message = entry.message
        let isTagged = supportMessageHasTrailingTags(text: message.text, entities: message.textEntitiesAttribute?.entities ?? [], hasMedia: !message.media.isEmpty, isIncoming: message.effectivelyIncoming(accountPeerId))
        return SupportTaggedMessage(id: message.id, index: MessageIndex(message), isTagged: isTagged)
    }
    let isSuspiciousPeer = (cachedData as? CachedUserData)?.isSuspiciousPeer == true
    let isSearching = searchState.map { !$0.query.isEmpty && !$0.messages.isEmpty } ?? false
    return supportTrailingTagsExpanded(messages: messages, maxReadIndex: maxReadIndex, settings: settings, isSuspiciousPeer: isSuspiciousPeer, isSearching: isSearching, reachesStart: reachesStart, reachesEnd: reachesEnd, toggled: toggled)
}

func supportEditInputState(for message: Message, context: any AccountContextProtocol) -> ChatTextInputState? {
    guard context.account.supportContext != nil, let edit = supportEditText(text: message.text, entities: message.textEntitiesAttribute?.entities ?? []) else {
        return nil
    }
    let stripped = message.withUpdatedText(edit.text).withUpdatedAttributes(ChatCompactSupportTags.strippedAttributes(message.attributes, entities: edit.entities))
    return ChatEditState(message: stripped).inputState
}

struct SupportCopyTagsMenu {
    let tags: String?
    let wholeText: NSAttributedString?
}

func supportCopyTagsMenuItems(message: Message, entry: ChatHistoryEntry, interaction: ChatInteraction, context: any AccountContextProtocol) -> SupportCopyTagsMenu? {
    guard let supportContext = context.account.supportContext, supportContext.currentTrailingTags, message.effectivelyIncoming(context.peerId),
          let tags = supportCopyTagsText(text: message.text, entities: message.textEntitiesAttribute?.entities ?? []) else {
        return nil
    }
    var wholeText: NSAttributedString?
    if entry.additionalData.trailingTagsExpanded != nil {
        wholeText = ChatCompactCaption.string(message, entry: entry, interaction: interaction, presentation: theme, incoming: true, bubbled: entry.renderType == .bubble)
    }
    return SupportCopyTagsMenu(tags: tags, wholeText: wholeText)
}
