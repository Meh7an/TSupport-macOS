import XCTest
import TelegramCore
import SupportMode

final class SupportTrailingTagsTests: XCTestCase {
    private let peerId = EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(1))

    private func hashtags(in text: String) -> [MessageTextEntity] {
        let string = text as NSString
        let regex = try! NSRegularExpression(pattern: "#\\w+")
        return regex.matches(in: text, range: NSRange(location: 0, length: string.length)).map { match in
            return MessageTextEntity(range: match.range.lowerBound ..< match.range.upperBound, type: .Hashtag)
        }
    }

    private func message(_ id: Int32, tagged: Bool) -> SupportTaggedMessage {
        let messageId = EngineMessage.Id(peerId: self.peerId, namespace: Namespaces.Message.Cloud, id: id)
        return SupportTaggedMessage(id: messageId, index: EngineMessage.Index(id: messageId, timestamp: id), isTagged: tagged)
    }

    private func expanded(_ messages: [SupportTaggedMessage], maxRead: Int32? = nil, collapses: Bool = true, suspicious: Bool = false, searching: Bool = false, reachesStart: Bool = true, reachesEnd: Bool = true, toggled: [Int32: Bool] = [:]) -> [Int32: Bool] {
        let maxReadIndex = maxRead.flatMap { id in messages.first(where: { $0.id.id == id })?.index }
        var toggledIds: [EngineMessage.Id: Bool] = [:]
        for (id, value) in toggled {
            toggledIds[EngineMessage.Id(peerId: self.peerId, namespace: Namespaces.Message.Cloud, id: id)] = value
        }
        let result = supportTrailingTagsExpanded(messages: messages, maxReadIndex: maxReadIndex, settings: SupportTrailingTagsSettings(collapsesMiddle: collapses), isSuspiciousPeer: suspicious, isSearching: searching, reachesStart: reachesStart, reachesEnd: reachesEnd, toggled: toggledIds)
        var values: [Int32: Bool] = [:]
        for (id, value) in result {
            values[id.id] = value
        }
        return values
    }

    func testSettingsNeedASupportAccountAndTheShowSwitch() {
        var settings = SupportSettings.default
        XCTAssertEqual(supportTrailingTagsSettings(isSupportMode: true, settings: settings), SupportTrailingTagsSettings(collapsesMiddle: true))
        XCTAssertNil(supportTrailingTagsSettings(isSupportMode: false, settings: settings))
        settings.collapseMiddleTags = false
        XCTAssertEqual(supportTrailingTagsSettings(isSupportMode: true, settings: settings), SupportTrailingTagsSettings(collapsesMiddle: false))
        settings.trailingTags = false
        XCTAssertNil(supportTrailingTagsSettings(isSupportMode: true, settings: settings))
    }

    func testOnlyIncomingMessagesWithABlockHaveTags() {
        let text = "Hello\n#one #two #three"
        XCTAssertTrue(supportMessageHasTrailingTags(text: text, entities: self.hashtags(in: text), hasMedia: false, isIncoming: true))
        XCTAssertFalse(supportMessageHasTrailingTags(text: text, entities: self.hashtags(in: text), hasMedia: false, isIncoming: false))
        XCTAssertFalse(supportMessageHasTrailingTags(text: "Hello #one #two", entities: self.hashtags(in: "Hello #one #two"), hasMedia: false, isIncoming: true))
    }

    func testATextOfOnlyHashtagsHasNoTagsButACaptionDoes() {
        let text = "#one #two #three"
        XCTAssertFalse(supportMessageHasTrailingTags(text: text, entities: self.hashtags(in: text), hasMedia: false, isIncoming: true))
        XCTAssertTrue(supportMessageHasTrailingTags(text: text, entities: self.hashtags(in: text), hasMedia: true, isIncoming: true))
    }

    func testCollapsingExpandsTheFirstAndTheLastTaggedMessages() {
        let messages = [self.message(1, tagged: true), self.message(2, tagged: true), self.message(3, tagged: false), self.message(4, tagged: true)]
        XCTAssertEqual(self.expanded(messages), [1: true, 2: false, 4: true])
    }

    func testAWindowThatDoesNotReachTheEdgesExpandsNeither() {
        let messages = [self.message(1, tagged: true), self.message(2, tagged: true), self.message(3, tagged: true)]
        XCTAssertEqual(self.expanded(messages, reachesStart: false, reachesEnd: false), [1: false, 2: false, 3: false])
    }

    func testTheFirstTaggedMessageAfterTheLastReadOneIsExpanded() {
        let messages = [self.message(1, tagged: true), self.message(2, tagged: true), self.message(3, tagged: false), self.message(4, tagged: true), self.message(5, tagged: true), self.message(6, tagged: true)]
        XCTAssertEqual(self.expanded(messages, maxRead: 3, reachesStart: false, reachesEnd: false), [1: false, 2: false, 4: true, 5: false, 6: false])
    }

    func testEverythingReadExpandsNoUnreadMessage() {
        let messages = [self.message(1, tagged: true), self.message(2, tagged: true), self.message(3, tagged: true)]
        XCTAssertEqual(self.expanded(messages, maxRead: 3, reachesStart: false, reachesEnd: false), [1: false, 2: false, 3: false])
    }

    func testWithoutCollapsingEveryTaggedMessageIsExpanded() {
        let messages = [self.message(1, tagged: true), self.message(2, tagged: true), self.message(3, tagged: false)]
        XCTAssertEqual(self.expanded(messages, collapses: false, reachesStart: false, reachesEnd: false), [1: true, 2: true])
    }

    func testAToggleOverridesTheStartingState() {
        let messages = [self.message(1, tagged: true), self.message(2, tagged: true), self.message(3, tagged: true)]
        XCTAssertEqual(self.expanded(messages, toggled: [1: false, 2: true]), [1: false, 2: true, 3: true])
    }

    func testMessagesAreOrderedByIndexWhateverTheInputOrder() {
        let messages = [self.message(3, tagged: true), self.message(1, tagged: true), self.message(2, tagged: true)]
        XCTAssertEqual(self.expanded(messages), [1: true, 2: false, 3: true])
    }

    func testNoTagsInASuspiciousChatDuringSearchOrWhenOff() {
        let messages = [self.message(1, tagged: true)]
        XCTAssertEqual(self.expanded(messages, suspicious: true), [:])
        XCTAssertEqual(self.expanded(messages, searching: true), [:])
        XCTAssertEqual(supportTrailingTagsExpanded(messages: messages, maxReadIndex: nil, settings: nil, isSuspiciousPeer: false, isSearching: false, reachesStart: true, reachesEnd: true, toggled: [:]), [:])
    }

    func testContentKeepsTheTextBeforeTheBlockAndItsEntities() {
        let text = "Hi **there**\n\n#one #two\n#three"
        var entities = self.hashtags(in: text)
        entities.append(MessageTextEntity(range: 3 ..< 12, type: .Bold))
        entities.append(MessageTextEntity(range: 3 ..< 20, type: .Italic))
        let content = supportTrailingTagsContent(text: text, entities: entities, isCaption: false)
        XCTAssertEqual(content?.text, "Hi **there**")
        XCTAssertEqual(content?.entities, [MessageTextEntity(range: 3 ..< 12, type: .Bold)])
        XCTAssertEqual(content?.hashtags, ["#one", "#two", "#three"])
    }

    func testACaptionOfOnlyHashtagsLeavesNoText() {
        let text = "#one #two #three"
        let content = supportTrailingTagsContent(text: text, entities: self.hashtags(in: text), isCaption: true)
        XCTAssertEqual(content?.text, "")
        XCTAssertEqual(content?.hashtags, ["#one", "#two", "#three"])
        XCTAssertNil(supportTrailingTagsContent(text: text, entities: self.hashtags(in: text), isCaption: false))
    }

    func testNoBlockNoContent() {
        let text = "Hello #one #two"
        XCTAssertNil(supportTrailingTagsContent(text: text, entities: self.hashtags(in: text), isCaption: false))
    }

    func testAFormattedDateKeepsTheHashtagsInTheText() {
        let text = "Call at noon\n#one #two #three"
        let entities = self.hashtags(in: text) + [MessageTextEntity(range: 8 ..< 12, type: .FormattedDate(format: nil, date: 0))]
        XCTAssertFalse(supportMessageHasTrailingTags(text: text, entities: entities, hasMedia: false, isIncoming: true))
        XCTAssertNil(supportTrailingTagsContent(text: text, entities: entities, isCaption: false))
        XCTAssertNil(supportTrailingTagsContent(text: text, entities: entities, isCaption: true))
    }

    func testCopyTagsCopiesTheRawBlockWithItsWords() {
        let text = "Hello there\n\n#one | #two (#three)\n(word, #four #five) | #six\n"
        XCTAssertEqual(supportCopyTagsText(text: text, entities: self.hashtags(in: text)), "#one | #two (#three)\n(word, #four #five) | #six")
        XCTAssertNil(supportCopyTagsText(text: "Hello #one", entities: self.hashtags(in: "Hello #one")))
    }

    func testCopyTagsIsOfferedForATextOfOnlyHashtags() {
        let text = "#one #two #three"
        XCTAssertEqual(supportCopyTagsText(text: text, entities: self.hashtags(in: text)), text)
    }

    private func layout(_ widths: [CGFloat], width: CGFloat, expanded: Bool) -> SupportTagsLayout {
        return supportTagsLayout(labelWidths: widths, toggleLabelWidth: { _ in 10.0 }, contentWidth: width, pillHeight: 20.0, isExpanded: expanded)
    }

    func testACollapsedRowThatFitsHasNoToggle() {
        let result = self.layout([20.0, 20.0, 20.0], width: 200.0, expanded: false)
        XCTAssertEqual(result.pills.map(\.kind), [.tag(0), .tag(1), .tag(2)])
        XCTAssertEqual(result.pills.map(\.frame.minX), [0.0, 40.0, 80.0])
        XCTAssertEqual(result.size, CGSize(width: 116.0, height: 20.0))
    }

    func testACollapsedRowKeepsRoomForTheMoreTag() {
        let result = self.layout([20.0, 20.0, 20.0, 20.0], width: 110.0, expanded: false)
        XCTAssertEqual(result.pills.map(\.kind), [.tag(0), .tag(1), .toggle(.more(2))])
        XCTAssertEqual(result.size.height, 20.0)
    }

    func testACollapsedRowAlwaysShowsOneTag() {
        let result = self.layout([300.0, 20.0], width: 100.0, expanded: false)
        XCTAssertEqual(result.pills.map(\.kind), [.tag(0), .toggle(.more(1))])
        XCTAssertEqual(result.pills[0].frame.width, 100.0)
        XCTAssertEqual(result.pills[1].frame.minY, 24.0)
    }

    func testAnExpandedSingleRowHasNoToggle() {
        let result = self.layout([20.0, 20.0], width: 200.0, expanded: true)
        XCTAssertEqual(result.pills.map(\.kind), [.tag(0), .tag(1)])
    }

    func testAnExpandedWrapEndsWithTheFewerTag() {
        let result = self.layout([20.0, 20.0, 20.0, 20.0], width: 110.0, expanded: true)
        XCTAssertEqual(result.pills.map(\.kind), [.tag(0), .tag(1), .tag(2), .tag(3), .toggle(.fewer)])
        XCTAssertEqual(result.pills.map(\.frame.minY), [0.0, 0.0, 24.0, 24.0, 24.0])
        XCTAssertEqual(result.size.height, 44.0)
    }

    func testPillWidthPadsTheLabelAndStaysInsideTheContent() {
        XCTAssertEqual(supportTagsPillWidth(labelWidth: 20.2, contentWidth: 200.0), 37.0)
        XCTAssertEqual(supportTagsPillWidth(labelWidth: 300.0, contentWidth: 100.0), 100.0)
    }

    func testToggleTitles() {
        XCTAssertEqual(SupportTagsToggle.more(3).title, "+3")
        XCTAssertEqual(SupportTagsToggle.fewer.title, "\u{2212}")
    }

    func testSuggestedWidthCoversTheFirstThreeTags() {
        XCTAssertEqual(supportTagsSuggestedWidth(labelWidths: [20.0, 20.0, 20.0, 20.0], maxWidth: 500.0), 120.0)
        XCTAssertEqual(supportTagsSuggestedWidth(labelWidths: [20.0, 20.0, 20.0, 20.0], maxWidth: 100.0), 100.0)
    }
}
