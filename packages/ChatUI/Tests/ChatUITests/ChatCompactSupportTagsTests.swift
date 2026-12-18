import AppKit
import ChatHistoryModel
import ChatModeTypes
import LoomCore
import Postbox
import TelegramCore
import TelegramTheme
import XCTest
@testable import ChatUI

extension ChatHistoryMediaModeTests {
    private func taggedTextMessage(_ text: String, peer: TelegramUser) -> Message {
        let string = text as NSString
        let regex = try! NSRegularExpression(pattern: "#\\w+")
        let entities = regex.matches(in: text, range: NSRange(location: 0, length: string.length)).map { match in
            MessageTextEntity(range: match.range.lowerBound ..< match.range.upperBound, type: .Hashtag)
        }
        let base = bubbleMessage(id: 12, flags: [.Incoming], peer: peer, author: peer, media: [])
        return Message(stableId: base.stableId, stableVersion: 0, id: base.id, globallyUniqueId: nil, groupingKey: nil, groupInfo: nil, threadId: nil,
                       timestamp: base.timestamp, flags: base.flags, tags: [], globalTags: [], localTags: [], customTags: [], forwardInfo: nil, author: peer,
                       text: text, attributes: [TextEntitiesMessageAttribute(entities: entities)], media: [], peers: base.peers, associatedMessages: SimpleDictionary(),
                       associatedMessageIds: [], associatedMedia: [:], associatedThreadInfo: nil, associatedStories: [:])
    }

    private func taggedPhotoMessage(_ text: String, peer: TelegramUser) -> Message {
        let text = taggedTextMessage(text, peer: peer)
        let representation = TelegramMediaImageRepresentation(dimensions: PixelDimensions(width: 480, height: 320), resource: LocalFileMediaResource(fileId: 31),
                                                               progressiveSizes: [], immediateThumbnailData: nil)
        let image = TelegramMediaImage(imageId: MediaId(namespace: Namespaces.Media.LocalImage, id: 31), representations: [representation],
                                       immediateThumbnailData: nil, reference: nil, partialReference: nil, flags: [])
        return Message(stableId: text.stableId, stableVersion: 0, id: text.id, globallyUniqueId: nil, groupingKey: nil, groupInfo: nil, threadId: nil,
                       timestamp: text.timestamp, flags: text.flags, tags: [], globalTags: [], localTags: [], customTags: [], forwardInfo: nil, author: peer,
                       text: text.text, attributes: text.attributes, media: [image], peers: text.peers, associatedMessages: SimpleDictionary(),
                       associatedMessageIds: [], associatedMedia: [:], associatedThreadInfo: nil, associatedStories: [:])
    }

    private func supportTagsMediaItem(_ message: Message, expanded: Bool?, render: ChatItemRenderType, interaction: ChatInteraction, width: CGFloat = 460) throws -> ChatCompactMediaItem {
        let additional = MessageEntryAdditionalData(trailingTagsExpanded: expanded)
        let entry = ChatHistoryEntry.MessageEntry(message, message.index, true, render, .Full(rank: nil, rankType: .none, header: .normal), nil, .init(nil, additional))
        let row = try XCTUnwrap(prepareRows([entry], interaction: interaction, width: width).first)
        let item = try XCTUnwrap(row as? ChatCompactMediaItem, "\(render) returned \(type(of: row))")
        _ = item.makeSize(width, oldWidth: 0)
        return item
    }

    private func supportTagsItem(_ message: Message, expanded: Bool?, render: ChatItemRenderType, interaction: ChatInteraction, width: CGFloat = 460) throws -> ChatCompactTextItem {
        let additional = MessageEntryAdditionalData(trailingTagsExpanded: expanded)
        let entry = ChatHistoryEntry.MessageEntry(message, message.index, true, render, .Full(rank: nil, rankType: .none, header: .normal), nil, .init(nil, additional))
        let row = try XCTUnwrap(prepareRows([entry], interaction: interaction, width: width).first)
        let item = try XCTUnwrap(row as? ChatCompactTextItem, "\(render) returned \(type(of: row))")
        _ = item.makeSize(width)
        return item
    }

    func testSupportTagsLeaveTheMessageAloneWithoutAnExpandedState() throws {
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Customer")
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        let message = taggedTextMessage("Hello there\n#one #two #three", peer: peer)
        for render in [ChatItemRenderType.bubble, .list] {
            let item = try supportTagsItem(message, expanded: nil, render: render, interaction: interaction)
            XCTAssertNil(item.supportTags)
            XCTAssertEqual(item.text.string, "Hello there\n#one #two #three")
        }
    }

    func testSupportTagsStripTheBlockAndGrowTheRowBelowTheText() throws {
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Customer")
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        let message = taggedTextMessage("Hello there\n#one #two #three", peer: peer)
        let plain = taggedTextMessage("Hello there", peer: peer)
        for render in [ChatItemRenderType.bubble, .list] {
            let item = try supportTagsItem(message, expanded: true, render: render, interaction: interaction)
            let reference = try supportTagsItem(plain, expanded: nil, render: render, interaction: interaction)
            let tags = try XCTUnwrap(item.supportTags)
            XCTAssertEqual(item.text.string, "Hello there")
            XCTAssertEqual(tags.hashtags, ["#one", "#two", "#three"])
            XCTAssertEqual(tags.layout.pills.map { ChatCompactSupportTags.pillId($0.kind) }, ["t0", "t1", "t2"])
            let geometry = try XCTUnwrap(item.geometry)
            let referenceGeometry = try XCTUnwrap(reference.geometry)
            XCTAssertGreaterThanOrEqual(geometry.height, referenceGeometry.height + tags.size.height)
            XCTAssertGreaterThanOrEqual(geometry.bubbleFrame.width, tags.size.width + ChatCompactRowGeometry.innerInset)
        }
    }

    func testSupportTagsSitBelowAMediaCaption() throws {
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Customer")
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        let message = taggedPhotoMessage("Look at this\n#one #two #three", peer: peer)
        let plain = taggedPhotoMessage("Look at this", peer: peer)
        for render in [ChatItemRenderType.bubble, .list] {
            let item = try supportTagsMediaItem(message, expanded: true, render: render, interaction: interaction)
            let reference = try supportTagsMediaItem(plain, expanded: nil, render: render, interaction: interaction)
            let tags = try XCTUnwrap(item.supportTags, "\(render)")
            XCTAssertEqual(tags.hashtags, ["#one", "#two", "#three"])
            XCTAssertNil(reference.supportTags)
            let caption = try XCTUnwrap(item.geometry.caption)
            let frame = try XCTUnwrap(item.geometry.supportTags(tags.size))
            XCTAssertEqual(caption.height, try XCTUnwrap(reference.geometry.caption).height, accuracy: 0.5)
            XCTAssertEqual(frame.minX, caption.minX, accuracy: 0.5)
            XCTAssertEqual(frame.minY, caption.maxY, accuracy: 0.5)
            XCTAssertEqual(frame.size, tags.size)
            XCTAssertGreaterThanOrEqual(item.geometry.height, reference.geometry.height + tags.size.height - 0.5)
        }
    }

    func testSupportTagsLeaveACaptionOfOnlyHashtags() throws {
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Customer")
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        let item = try supportTagsMediaItem(taggedPhotoMessage("#one #two", peer: peer), expanded: true, render: .bubble, interaction: interaction)
        XCTAssertNil(item.supportTags)
        XCTAssertNotNil(item.geometry.caption)
    }

    func testCollapsedSupportTagsKeepOneRowWithAMoreToggle() throws {
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Customer")
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        let hashtags = (1...24).map { "#tag\($0)" }
        let message = taggedTextMessage("Hello\n" + hashtags.joined(separator: " "), peer: peer)
        let collapsed = try XCTUnwrap(supportTagsItem(message, expanded: false, render: .bubble, interaction: interaction).supportTags)
        let more = try XCTUnwrap(collapsed.layout.pills.last?.kind)
        XCTAssertEqual(ChatCompactSupportTags.pillId(more), "toggle")
        let hidden = try XCTUnwrap(Int(collapsed.title(more).dropFirst()))
        XCTAssertNotEqual(collapsed.label(more), collapsed.title(more))
        XCTAssertFalse(collapsed.label(more).isEmpty)
        XCTAssertEqual(collapsed.layout.pills.count - 1 + hidden, hashtags.count)
        XCTAssertEqual(collapsed.layout.size.height, collapsed.pillHeight)
        let expanded = try XCTUnwrap(supportTagsItem(message, expanded: true, render: .bubble, interaction: interaction).supportTags)
        let fewer = try XCTUnwrap(expanded.layout.pills.last?.kind)
        XCTAssertEqual(ChatCompactSupportTags.pillId(fewer), "toggle")
        XCTAssertNotEqual(expanded.label(fewer), collapsed.label(more))
        XCTAssertFalse(expanded.title(fewer).hasPrefix("+"))
        XCTAssertEqual(expanded.layout.pills.count - 1, hashtags.count)
        XCTAssertGreaterThan(expanded.layout.size.height, collapsed.layout.size.height)
    }

    func testSupportTagsPresentationListsThePillsInLayoutOrder() throws {
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Customer")
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        let message = taggedTextMessage("Hello there\n#one #two #three", peer: peer)
        let tags = try XCTUnwrap(supportTagsItem(message, expanded: true, render: .bubble, interaction: interaction).supportTags)
        guard case let .record(record) = tags.presentation(frame: CGRect(x: 10, y: 20, width: tags.size.width, height: tags.size.height)),
              case let .list(pills)? = record["pills"] else {
            return XCTFail("no pills")
        }
        XCTAssertEqual(pills.compactMap { pill -> String? in
            guard case let .record(fields) = pill else { return nil }
            return fields["id"]?.text
        }, ["t0", "t1", "t2"])
        XCTAssertEqual(record["x"], .double(10))
        XCTAssertEqual(record["y"], .double(20))
        XCTAssertEqual(tags.kind(id: "t1").map(ChatCompactSupportTags.pillId), "t1")
        XCTAssertEqual(tags.kind(id: "t1").map(tags.title), "#two")
        XCTAssertNil(tags.kind(id: "toggle"))
    }
}
