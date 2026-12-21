import Cocoa
import ChatHistoryModel
import LoomCore
import LoomUI
import LocalAnimations
import Postbox
import TelegramCore
import TelegramTheme
import TGUIKit
import SupportMode

protocol ChatSupportTagsRow: AnyObject {
    var supportTags: ChatCompactSupportTags? { get }
    var supportTagGroups: [ChatCompactSupportTags] { get }
}

extension ChatSupportTagsRow {
    var supportTagGroups: [ChatCompactSupportTags] {
        supportTags.map { [$0] } ?? []
    }

    func supportTagPill(id: String) -> (tags: ChatCompactSupportTags, kind: SupportTagsPillKind)? {
        let groups = supportTagGroups
        if groups.count > 1 {
            let parts = id.split(separator: "/", maxSplits: 1).map(String.init)
            guard parts.count == 2, parts[0].hasPrefix("g"), let index = Int(parts[0].dropFirst()), groups.indices.contains(index),
                  let kind = groups[index].kind(id: parts[1]) else { return nil }
            return (groups[index], kind)
        }
        guard let tags = groups.first, let kind = tags.kind(id: id) else { return nil }
        return (tags, kind)
    }

    func supportTagsPresentation(frames: [CGRect]) -> (key: String, value: Value)? {
        let groups = supportTagGroups
        guard !groups.isEmpty, groups.count == frames.count else { return nil }
        if groups.count == 1 {
            return ("supportTags", groups[0].presentation(frame: frames[0]))
        }
        return ("supportTagGroups", .list(zip(groups, frames).enumerated().map { index, pair in
            pair.0.presentation(frame: pair.1, group: index)
        }))
    }
}

final class ChatCompactSupportTags {
    static let topInset: CGFloat = 7
    static let separatorOffset: CGFloat = 2

    struct Strip {
        let text: String
        let entities: [MessageTextEntity]
        let tags: ChatCompactSupportTags
    }

    let messageId: MessageId
    let hashtags: [String]
    let isExpanded: Bool
    let fontSize: CGFloat
    let pillHeight: CGFloat
    let suggestedWidth: CGFloat
    private let labelColor: NSColor
    private let pillColor: NSColor
    private let separatorColor: NSColor
    private let font: NSFont
    private let labelWidths: [CGFloat]
    private let selectText: NSColor
    private(set) var layout = SupportTagsLayout(pills: [], size: .zero)
    private(set) var contentWidth: CGFloat = 0
    private var selectionText: ChatSupportTagsSelectableText?

    var selection: ChatSupportTagsSelectableText {
        if let selectionText, selectionText.layoutSize == size { return selectionText }
        let text = ChatSupportTagsSelectableText(selection: supportTagsSelectionText(hashtags: hashtags, layout: layout, top: Self.topInset),
                                                 size: size, selectText: selectText)
        selectionText = text
        return text
    }

    var size: CGSize {
        CGSize(width: max(contentWidth, layout.size.width), height: Self.topInset + layout.size.height)
    }

    static func strip(entry: ChatHistoryEntry, message: Message, text: String, entities: [MessageTextEntity], isIncoming: Bool, presentation: TelegramPresentationTheme) -> Strip? {
        guard let isExpanded = entry.additionalData.trailingTagsExpanded, text == message.text,
              let content = supportTrailingTagsContent(text: text, entities: entities, isCaption: !message.media.isEmpty) else {
            return nil
        }
        let bubbled = entry.renderType == .bubble
        let tags = ChatCompactSupportTags(messageId: message.id, hashtags: content.hashtags, isExpanded: isExpanded, fontSize: presentation.fontSize,
                                          textColor: presentation.chat.textColor(isIncoming, bubbled), linkColor: presentation.chat.linkColor(isIncoming, bubbled),
                                          selectText: presentation.chat.selectText(isIncoming, bubbled))
        return Strip(text: content.text, entities: content.entities, tags: tags)
    }

    static func captionStrip(entry: ChatHistoryEntry, message: Message, isIncoming: Bool, presentation: TelegramPresentationTheme) -> Strip? {
        let replacement = ChatCompactTextEntry.replacementText(message, entry: entry)
        guard let strip = strip(entry: entry, message: message, text: replacement?.text ?? message.text,
                                entities: replacement?.entities ?? message.textEntitiesAttribute?.entities ?? [], isIncoming: isIncoming, presentation: presentation),
              !strip.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return strip
    }

    static func blockSize(caption: CGSize?, tags: ChatCompactSupportTags?) -> CGSize? {
        guard let caption, let tags else { return caption }
        return CGSize(width: max(caption.width, tags.size.width), height: caption.height + tags.size.height)
    }

    static func frame(below text: CGRect?, textHeight: CGFloat? = nil, tags: CGSize?) -> CGRect? {
        guard let text, let tags else { return nil }
        return CGRect(origin: CGPoint(x: text.minX, y: text.minY + (textHeight ?? text.height)), size: tags)
    }

    static func strippedAttributes(_ attributes: [MessageAttribute], entities: [MessageTextEntity]) -> [MessageAttribute] {
        var replaced = false
        var result = attributes.map { attribute -> MessageAttribute in
            guard attribute is TextEntitiesMessageAttribute else { return attribute }
            replaced = true
            return TextEntitiesMessageAttribute(entities: entities)
        }
        if !replaced {
            result.append(TextEntitiesMessageAttribute(entities: entities))
        }
        return result
    }

    private init(messageId: MessageId, hashtags: [String], isExpanded: Bool, fontSize: CGFloat, textColor: NSColor, linkColor: NSColor, selectText: NSColor) {
        self.messageId = messageId
        self.selectText = selectText
        self.hashtags = hashtags
        self.isExpanded = isExpanded
        let size = floor(fontSize * 12 / 17)
        let font = NSFont.systemFont(ofSize: size)
        self.fontSize = size
        self.font = font
        self.labelColor = linkColor
        self.pillColor = linkColor.withAlphaComponent(0.12)
        self.separatorColor = textColor.withAlphaComponent(0.12)
        self.pillHeight = floor(NSLayoutManager().defaultLineHeight(for: font)) + 5
        let widths = hashtags.map { Self.measure($0, font: font) }
        self.labelWidths = widths
        self.suggestedWidth = supportTagsSuggestedWidth(labelWidths: widths, maxWidth: .greatestFiniteMagnitude)
    }

    private static func measure(_ text: String, font: NSFont) -> CGFloat {
        NSAttributedString(string: text, attributes: [.font: font]).size().width
    }

    func measure(width: CGFloat) {
        contentWidth = max(1, width)
        let measured = supportTagsLayout(labelWidths: labelWidths, toggleLabelWidth: { [font] toggle in
            Self.measure(toggle.title, font: font)
        }, contentWidth: contentWidth, pillHeight: pillHeight, isExpanded: isExpanded)
        if measured != layout {
            selectionText = nil
        }
        layout = measured
    }

    func title(_ kind: SupportTagsPillKind) -> String {
        switch kind {
        case let .tag(index):
            return hashtags[index]
        case let .toggle(toggle):
            return toggle.title
        }
    }

    func label(_ kind: SupportTagsPillKind) -> String {
        switch kind {
        case let .tag(index):
            return hashtags[index]
        case let .toggle(.more(count)):
            return L.support.tagsVoiceOverShowMore(count)
        case .toggle(.fewer):
            return L.support.tagsVoiceOverShowFewer
        }
    }

    static func pillId(_ kind: SupportTagsPillKind) -> String {
        switch kind {
        case let .tag(index):
            return "t\(index)"
        case .toggle:
            return "toggle"
        }
    }

    func kind(id: String) -> SupportTagsPillKind? {
        layout.pills.first(where: { Self.pillId($0.kind) == id })?.kind
    }

    func perform(_ kind: SupportTagsPillKind, action: String, interaction: ChatInteraction, event: NSEvent?, root: LoomView?) {
        switch kind {
        case let .tag(index):
            let hashtag = hashtags[index]
            if action == "menu" {
                guard let event, let root else { return }
                let menu = ContextMenu()
                menu.addItem(ContextMenuItem(L.context.copy, handler: {
                    copyToClipboard(hashtag)
                }, itemImage: MenuAnimation.menu_copy.value))
                AppMenu.show(menu: menu, event: event, for: root)
            } else {
                interaction.hashtag(hashtag)
            }
        case .toggle:
            if action != "menu" {
                interaction.toggleTrailingTags(messageId, !isExpanded)
            }
        }
    }

    func presentation(frame: CGRect, group: Int? = nil) -> Value {
        let prefix = group.map { "g\($0)/" } ?? ""
        let pills: [Value] = layout.pills.map { pill in
            var isToggle = false
            if case .toggle = pill.kind {
                isToggle = true
            }
            return .record(LoomRecord([
                "id": .string(prefix + Self.pillId(pill.kind)),
                "text": .string(title(pill.kind)),
                "label": .string(label(pill.kind)),
                "w": .double(pill.frame.width),
                "toggle": .bool(isToggle),
            ]))
        }
        return .record(LoomRecord([
            "x": .double(frame.minX), "y": .double(frame.minY), "w": .double(contentWidth), "h": .double(frame.height),
            "top": .double(Self.topInset), "line": .double(Self.separatorOffset), "lw": .double(size.width),
            "ph": .double(pillHeight), "fs": .double(fontSize), "sp": .double(supportTagsPillSpacing),
            "fg": .string(ChatLoomTextBubble.color(labelColor)), "bg": .string(ChatLoomTextBubble.color(pillColor)),
            "sep": .string(ChatLoomTextBubble.color(separatorColor)),
            "pills": .list(pills), "g": .string(prefix),
        ]))
    }
}
