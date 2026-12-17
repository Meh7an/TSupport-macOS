import XCTest
import AppKit
import TelegramCore
import SupportMode

final class SupportChatSwitchTests: XCTestCase {
    private func peerId(_ id: Int64) -> EnginePeer.Id {
        return EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(id))
    }

    func testListSourceFromChatListFilter() {
        XCTAssertEqual(SupportSwitchListSource(chatListFilter: .allChats), .chatList(filterId: nil))
        let data = ChatListFilterData(isShared: false, hasSharedLinks: false, categories: [], excludeMuted: false, excludeRead: false, excludeArchived: false, includePeers: ChatListFilterIncludePeers(), excludePeers: [], color: nil)
        let folder = ChatListFilter.filter(id: 7, title: ChatFolderTitle(text: "Queue", entities: [], enableAnimations: false), emoticon: nil, data: data)
        XCTAssertEqual(SupportSwitchListSource(chatListFilter: folder), .chatList(filterId: 7))
    }

    func testListSourceCoreArguments() {
        let list = SupportSwitchListSource.chatList(filterId: 3)
        XCTAssertEqual(list.chatListFilterId, 3)
        XCTAssertNil(list.searchResultPeerIds)

        let search = SupportSwitchListSource.search(peerIds: [self.peerId(1), self.peerId(2)])
        XCTAssertNil(search.chatListFilterId)
        XCTAssertEqual(search.searchResultPeerIds, [self.peerId(1), self.peerId(2)])
    }

    func testReturnKeySendsWithoutSwitchingOnShiftControl() {
        XCTAssertEqual(supportReturnKey(modifiers: [.shift, .control]), .sendWithoutSwitching)
        XCTAssertEqual(supportReturnKey(modifiers: [.shift, .control, .capsLock]), .sendWithoutSwitching)
        XCTAssertEqual(supportReturnKey(modifiers: [.shift, .control, .numericPad]), .sendWithoutSwitching)
    }

    func testReturnKeyLeavesOtherCombinationsAlone() {
        XCTAssertEqual(supportReturnKey(modifiers: []), .regular)
        XCTAssertEqual(supportReturnKey(modifiers: [.shift]), .regular)
        XCTAssertEqual(supportReturnKey(modifiers: [.command]), .regular)
        XCTAssertEqual(supportReturnKey(modifiers: [.control]), .regular)
        XCTAssertEqual(supportReturnKey(modifiers: [.shift, .command]), .regular)
        XCTAssertEqual(supportReturnKey(modifiers: [.shift, .option, .command]), .regular)
        XCTAssertEqual(supportReturnKey(modifiers: [.shift, .control, .command]), .regular)
    }

    func testEmptyReturnIsDoneOnlyInAnUnreadSupportChat() {
        XCTAssertEqual(supportEmptyReturn(isSupportChat: true, isUnread: true, isRepeat: false), .done)
        XCTAssertEqual(supportEmptyReturn(isSupportChat: true, isUnread: false, isRepeat: false), .scrollToEnd)
        XCTAssertEqual(supportEmptyReturn(isSupportChat: false, isUnread: true, isRepeat: false), .scrollToEnd)
        XCTAssertEqual(supportEmptyReturn(isSupportChat: true, isUnread: true, isRepeat: true), .scrollToEnd)
    }

    func testSendSwitchesOnlyForARequestedImmediateSend() {
        XCTAssertTrue(supportSendRequestsSwitch(isSupportChat: true, isRequested: true, isSilent: false, isScheduled: false))
        XCTAssertFalse(supportSendRequestsSwitch(isSupportChat: false, isRequested: true, isSilent: false, isScheduled: false))
        XCTAssertFalse(supportSendRequestsSwitch(isSupportChat: true, isRequested: false, isSilent: false, isScheduled: false))
        XCTAssertFalse(supportSendRequestsSwitch(isSupportChat: true, isRequested: true, isSilent: true, isScheduled: false))
        XCTAssertFalse(supportSendRequestsSwitch(isSupportChat: true, isRequested: true, isSilent: false, isScheduled: true))
    }

    func testSendWithoutSwitchingMenuItem() {
        XCTAssertTrue(supportShowsSendWithoutSwitching(isSupportChat: true, behavior: .next))
        XCTAssertTrue(supportShowsSendWithoutSwitching(isSupportChat: true, behavior: .previous))
        XCTAssertFalse(supportShowsSendWithoutSwitching(isSupportChat: true, behavior: .none))
        XCTAssertFalse(supportShowsSendWithoutSwitching(isSupportChat: false, behavior: .next))
    }

    func testDoneGuardIgnoresTheSwitchedChatForHalfASecond() {
        var guardState = SupportDoneGuard()
        XCTAssertTrue(guardState.acceptsDone(in: self.peerId(1), at: 10))

        guardState.didSwitch(to: self.peerId(2), at: 10)
        XCTAssertFalse(guardState.acceptsDone(in: self.peerId(2), at: 10.1))
        XCTAssertFalse(guardState.acceptsDone(in: self.peerId(2), at: 10.49))
        XCTAssertTrue(guardState.acceptsDone(in: self.peerId(2), at: 10.5))
        XCTAssertTrue(guardState.acceptsDone(in: self.peerId(1), at: 10.1))

        guardState.didSwitch(to: self.peerId(3), at: 11)
        XCTAssertTrue(guardState.acceptsDone(in: self.peerId(2), at: 11.1))
        XCTAssertFalse(guardState.acceptsDone(in: self.peerId(3), at: 11.1))
    }

    private func incoming(_ id: Int32) -> SupportDividerMessage {
        return SupportDividerMessage(id: id, isIncoming: true, isCloud: true)
    }

    private func outgoing(_ id: Int32) -> SupportDividerMessage {
        return SupportDividerMessage(id: id, isIncoming: false, isCloud: true)
    }

    func testDividerUsesTheStockRuleWithoutACloudReadState() {
        XCTAssertEqual(supportUnreadDivider(boundary: nil, messages: [self.incoming(1)]), .stock)
    }

    func testDividerGoesBeforeTheFirstIncomingMessageAfterTheBoundary() {
        let messages = [self.incoming(1), self.outgoing(2), self.outgoing(3), self.incoming(4), self.incoming(5)]
        XCTAssertEqual(supportUnreadDivider(boundary: 1, messages: messages), .before(3))
        XCTAssertEqual(supportUnreadDivider(boundary: 4, messages: messages), .before(4))
        XCTAssertEqual(supportUnreadDivider(boundary: 0, messages: messages), .before(0))
    }

    func testDividerIsHiddenWhenNothingNewArrived() {
        let messages = [self.incoming(1), self.outgoing(2)]
        XCTAssertEqual(supportUnreadDivider(boundary: 2, messages: messages), .none)
        XCTAssertEqual(supportUnreadDivider(boundary: 1, messages: messages), .none)
    }

    func testDividerIsHiddenForAChatThatKeepsNoReadState() {
        XCTAssertEqual(supportUnreadDivider(boundary: Int32.max, messages: [self.incoming(Int32.max - 1)]), .none)
    }

    func testDividerSkipsLocalMessages() {
        let messages = [SupportDividerMessage(id: 9, isIncoming: true, isCloud: false), self.incoming(5)]
        XCTAssertEqual(supportUnreadDivider(boundary: 3, messages: messages), .before(1))
    }

    func testSwitchBehaviorDefaultsToNext() {
        XCTAssertEqual(SupportSettings.default.switchBehavior, .next)
        XCTAssertEqual(SupportSwitchBehavior(rawValue: 0), SupportSwitchBehavior.none)
        XCTAssertEqual(SupportSwitchBehavior(rawValue: 2), .previous)
    }
}
