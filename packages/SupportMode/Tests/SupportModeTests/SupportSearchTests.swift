import XCTest
import TelegramCore
import SupportMode

final class SupportSearchTests: XCTestCase {
    private func peerId(_ id: Int64) -> EnginePeer.Id {
        return EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(id))
    }

    private func user(_ id: Int64) -> EnginePeer {
        return EnginePeer(TelegramUser(id: self.peerId(id), accessHash: nil, firstName: "U", lastName: nil, username: nil, phone: nil, photo: [], botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: nil, usernames: [], storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil, profileBackgroundEmojiId: nil, subscriberCount: nil, verificationIconFileId: nil))
    }

    private func group(_ id: Int64) -> EnginePeer {
        let peerId = EnginePeer.Id(namespace: Namespaces.Peer.CloudGroup, id: EnginePeer.Id.Id._internalFromInt64Value(id))
        return EnginePeer(TelegramGroup(id: peerId, title: "G", photo: [], participantCount: 2, role: .member, membership: .Member, flags: [], defaultBannedRights: nil, migrationReference: nil, creationDate: 0, version: 0))
    }

    private func pane(isQueueList: Bool = true, hasMessageTags: Bool = false, hasPeerTag: Bool = false, hasListType: Bool = false, hasHashtagText: Bool = false, publicPosts: Bool = false, myMessages: Bool = false) -> SupportSearchPane {
        return supportSearchPane(isQueueList: isQueueList, hasMessageTags: hasMessageTags, hasPeerTag: hasPeerTag, hasListType: hasListType, hasHashtagText: hasHashtagText, publicPosts: publicPosts, myMessages: myMessages)
    }

    func testChatsPaneOfTheQueueListOnly() {
        XCTAssertEqual(self.pane(), .chats)
        XCTAssertEqual(self.pane(isQueueList: false), .other)
        XCTAssertEqual(self.pane(hasMessageTags: true), .other)
        XCTAssertEqual(self.pane(hasPeerTag: true), .other)
        XCTAssertEqual(self.pane(hasListType: true), .other)
    }

    func testHashtagMyMessagesOnly() {
        XCTAssertEqual(self.pane(hasHashtagText: true, myMessages: true), .hashtagMyMessages)
        XCTAssertEqual(self.pane(hasHashtagText: true), .other)
        XCTAssertEqual(self.pane(hasPeerTag: true, hasHashtagText: true), .other)
        XCTAssertEqual(self.pane(hasHashtagText: true, publicPosts: true), .other)
        XCTAssertEqual(self.pane(isQueueList: false, hasHashtagText: true, myMessages: true), .other)
    }

    func testGroupingFollowsTheSetting() {
        XCTAssertTrue(supportSearchGroupsByChat(pane: .chats, allSearchResults: false))
        XCTAssertTrue(supportSearchGroupsByChat(pane: .hashtagMyMessages, allSearchResults: false))
        XCTAssertFalse(supportSearchGroupsByChat(pane: .chats, allSearchResults: true))
        XCTAssertFalse(supportSearchGroupsByChat(pane: .other, allSearchResults: false))
    }

    func testQueuePanesKeepSearchOpen() {
        XCTAssertFalse(supportSearchClosesOnOpen(pane: .chats, close: true))
        XCTAssertFalse(supportSearchClosesOnOpen(pane: .hashtagMyMessages, close: true))
        XCTAssertTrue(supportSearchClosesOnOpen(pane: .other, close: true))
        XCTAssertFalse(supportSearchClosesOnOpen(pane: .other, close: false))
    }

    func testSendKeepsSearchOpenOnlyWhileResultsAreShown() {
        XCTAssertFalse(supportSendClosesSearch(isSupportMode: true, searchResultPeerIds: []))
        XCTAssertFalse(supportSendClosesSearch(isSupportMode: true, searchResultPeerIds: [self.peerId(1)]))
        XCTAssertTrue(supportSendClosesSearch(isSupportMode: true, searchResultPeerIds: nil))
        XCTAssertTrue(supportSendClosesSearch(isSupportMode: false, searchResultPeerIds: [self.peerId(1)]))
    }

    func testOneRowPerChatKeepsTheFirstRowOfEachChat() {
        let rows: [(Int, Int64)] = [(1, 10), (2, 11), (3, 10), (4, 12), (5, 11)]
        let result = supportOneRowPerChat(rows, peerId: { self.peerId($0.1) }, shownPeerIds: [])
        XCTAssertEqual(result.map(\.0), [1, 2, 4])
    }

    func testOneRowPerChatSkipsChatsShownAbove() {
        let rows: [(Int, Int64)] = [(1, 10), (2, 11), (3, 12)]
        let result = supportOneRowPerChat(rows, peerId: { self.peerId($0.1) }, shownPeerIds: [self.peerId(11)])
        XCTAssertEqual(result.map(\.0), [1, 3])
    }

    func testResultPeerIdsOrderChatsThenGlobalThenMessages() {
        let rows = [
            SupportSearchRow(kind: .message, peerId: self.peerId(5)),
            SupportSearchRow(kind: .globalChat, peerId: self.peerId(3)),
            SupportSearchRow(kind: .chat, peerId: self.peerId(1)),
            SupportSearchRow(kind: .publicPost, peerId: self.peerId(9)),
            SupportSearchRow(kind: .message, peerId: self.peerId(1)),
            SupportSearchRow(kind: .message, peerId: self.peerId(6)),
            SupportSearchRow(kind: .chat, peerId: self.peerId(2)),
            SupportSearchRow(kind: .message, peerId: self.peerId(5))
        ]
        XCTAssertEqual(supportSearchResultPeerIds(rows), [self.peerId(1), self.peerId(2), self.peerId(3), self.peerId(5), self.peerId(6)])
        XCTAssertEqual(supportSearchResultPeerIds([]), [])
    }

    func testRowToSelectPrefersTheSelectedRowOfTheOpenChat() {
        let rows: [EnginePeer.Id?] = [nil, self.peerId(1), self.peerId(2), self.peerId(1)]
        XCTAssertEqual(supportSearchRowToSelect(openPeerId: self.peerId(1), selectedRow: 3, rowPeerIds: rows), 3)
        XCTAssertEqual(supportSearchRowToSelect(openPeerId: self.peerId(1), selectedRow: 2, rowPeerIds: rows), 1)
        XCTAssertEqual(supportSearchRowToSelect(openPeerId: self.peerId(2), selectedRow: nil, rowPeerIds: rows), 2)
        XCTAssertNil(supportSearchRowToSelect(openPeerId: self.peerId(7), selectedRow: 1, rowPeerIds: rows))
        XCTAssertNil(supportSearchRowToSelect(openPeerId: nil, selectedRow: 1, rowPeerIds: rows))
        XCTAssertEqual(supportSearchRowToSelect(openPeerId: self.peerId(2), selectedRow: 9, rowPeerIds: rows), 2)
    }

    func testMuteUsesTheChatStateFirst() {
        let user = self.user(1)
        XCTAssertTrue(supportSearchRowIsMuted(peer: user, muteState: .muted(until: 200), privateChatsEnabled: true, groupChatsEnabled: true, channelsEnabled: true, timestamp: 100))
        XCTAssertFalse(supportSearchRowIsMuted(peer: user, muteState: .muted(until: 50), privateChatsEnabled: true, groupChatsEnabled: true, channelsEnabled: true, timestamp: 100))
        XCTAssertFalse(supportSearchRowIsMuted(peer: user, muteState: .unmuted, privateChatsEnabled: false, groupChatsEnabled: false, channelsEnabled: false, timestamp: 100))
    }

    func testDefaultMuteFollowsTheGlobalCategory() {
        XCTAssertTrue(supportSearchRowIsMuted(peer: self.user(1), muteState: .default, privateChatsEnabled: false, groupChatsEnabled: true, channelsEnabled: true, timestamp: 0))
        XCTAssertFalse(supportSearchRowIsMuted(peer: self.user(1), muteState: nil, privateChatsEnabled: true, groupChatsEnabled: false, channelsEnabled: false, timestamp: 0))
        XCTAssertTrue(supportSearchRowIsMuted(peer: self.group(2), muteState: .default, privateChatsEnabled: true, groupChatsEnabled: false, channelsEnabled: true, timestamp: 0))
        XCTAssertFalse(supportSearchRowIsMuted(peer: self.group(2), muteState: .default, privateChatsEnabled: false, groupChatsEnabled: true, channelsEnabled: false, timestamp: 0))
    }

    func testReadStatesAreRequestedOncePerChat() {
        var requests = SupportSearchReadStateRequests()
        XCTAssertEqual(requests.take([self.peerId(1), self.peerId(2), self.peerId(1)]), [self.peerId(1), self.peerId(2)])
        XCTAssertEqual(requests.take([self.peerId(2), self.peerId(3)]), [self.peerId(3)])
        XCTAssertEqual(requests.take([self.peerId(1)]), [])
    }

    func testListSourcePrefersOpenSearchResults() {
        XCTAssertEqual(SupportSwitchListSource(chatListFilter: .allChats, searchResultPeerIds: [self.peerId(1)]), .search(peerIds: [self.peerId(1)]))
        XCTAssertEqual(SupportSwitchListSource(chatListFilter: .allChats, searchResultPeerIds: []), .search(peerIds: []))
        XCTAssertEqual(SupportSwitchListSource(chatListFilter: .allChats, searchResultPeerIds: nil), .chatList(filterId: nil))
    }
}
