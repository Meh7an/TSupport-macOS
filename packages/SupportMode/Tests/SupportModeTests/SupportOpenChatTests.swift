import XCTest
import SwiftSignalKit
import TelegramCore
import SupportMode

private final class OpenChatStack {
    private var nextToken = 0
    private(set) var entries: [(token: Int, peerId: EnginePeer.Id)] = []
    private(set) var opens: [EnginePeer.Id] = []

    var openPeerId: EnginePeer.Id? {
        return self.entries.last?.peerId
    }

    func open(_ peerId: EnginePeer.Id) -> Disposable {
        self.nextToken += 1
        let token = self.nextToken
        self.entries.append((token, peerId))
        self.opens.append(peerId)
        return ActionDisposable { [weak self] in
            self?.entries.removeAll(where: { $0.token == token })
        }
    }
}

final class SupportOpenChatTests: XCTestCase {
    private func peerId(_ id: Int64) -> EnginePeer.Id {
        return EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(id))
    }

    func testClaimsOnlyWhileAppearedAndOnScreen() {
        let stack = OpenChatStack()
        let tracker = SupportOpenChatTracker(open: stack.open)
        tracker.setPeerId(self.peerId(1))
        XCTAssertNil(stack.openPeerId)

        tracker.setAppeared(true)
        XCTAssertEqual(stack.openPeerId, self.peerId(1))
        XCTAssertEqual(tracker.claimedPeerId, self.peerId(1))

        tracker.setOnScreen(false)
        XCTAssertNil(stack.openPeerId)
        XCTAssertNil(tracker.claimedPeerId)

        tracker.setOnScreen(true)
        XCTAssertEqual(stack.openPeerId, self.peerId(1))

        tracker.setAppeared(false)
        XCTAssertNil(stack.openPeerId)
    }

    func testNoPeerNeverClaims() {
        let stack = OpenChatStack()
        let tracker = SupportOpenChatTracker(open: stack.open)
        tracker.setAppeared(true)
        tracker.setOnScreen(true)
        XCTAssertNil(stack.openPeerId)
        XCTAssertTrue(stack.opens.isEmpty)
    }

    func testRepeatedInputsOpenOnce() {
        let stack = OpenChatStack()
        let tracker = SupportOpenChatTracker(open: stack.open)
        tracker.setPeerId(self.peerId(1))
        tracker.setAppeared(true)
        tracker.setAppeared(true)
        tracker.setOnScreen(true)
        tracker.setPeerId(self.peerId(1))
        XCTAssertEqual(stack.opens, [self.peerId(1)])
        XCTAssertEqual(stack.entries.count, 1)
    }

    func testBecomingKeyMovesTheChatToTheTop() {
        let stack = OpenChatStack()
        let first = SupportOpenChatTracker(open: stack.open)
        let second = SupportOpenChatTracker(open: stack.open)
        first.setPeerId(self.peerId(1))
        first.setAppeared(true)
        second.setPeerId(self.peerId(2))
        second.setAppeared(true)
        XCTAssertEqual(stack.openPeerId, self.peerId(2))

        first.windowBecameKey()
        XCTAssertEqual(stack.openPeerId, self.peerId(1))
        XCTAssertEqual(stack.entries.count, 2)

        first.setAppeared(false)
        XCTAssertEqual(stack.openPeerId, self.peerId(2))
    }

    func testBecomingKeyWithoutClaimDoesNothing() {
        let stack = OpenChatStack()
        let tracker = SupportOpenChatTracker(open: stack.open)
        tracker.setPeerId(self.peerId(1))
        tracker.windowBecameKey()
        XCTAssertTrue(stack.opens.isEmpty)
    }

    func testReleasingTheTrackerClosesTheChat() {
        let stack = OpenChatStack()
        var tracker: SupportOpenChatTracker? = SupportOpenChatTracker(open: stack.open)
        tracker?.setPeerId(self.peerId(1))
        tracker?.setAppeared(true)
        XCTAssertEqual(stack.openPeerId, self.peerId(1))
        tracker = nil
        XCTAssertNil(stack.openPeerId)
    }

    func testWindowOnScreenRule() {
        XCTAssertTrue(supportWindowIsOnScreen(isVisible: true, isMiniaturized: false, appIsHidden: false))
        XCTAssertTrue(supportWindowIsOnScreen(isVisible: false, isMiniaturized: false, appIsHidden: true))
        XCTAssertFalse(supportWindowIsOnScreen(isVisible: false, isMiniaturized: false, appIsHidden: false))
        XCTAssertFalse(supportWindowIsOnScreen(isVisible: true, isMiniaturized: true, appIsHidden: false))
        XCTAssertFalse(supportWindowIsOnScreen(isVisible: false, isMiniaturized: true, appIsHidden: true))
    }

    func testClaimTextMatchesTheRandomNameRule() {
        XCTAssertEqual(supportClaimText(name: ""), .taken)
        XCTAssertEqual(supportClaimText(name: "[rand^123456]"), .taken)
        XCTAssertEqual(supportClaimText(name: "Anna"), .here(name: "Anna"))
        XCTAssertEqual(supportClaimText(name: "Anna [rand^1]"), .here(name: "Anna [rand^1]"))
    }

    func testClaimTextFillsTheName() {
        XCTAssertEqual(SupportClaimText.taken.text(taken: "T", here: "H {name} here"), "T")
        XCTAssertEqual(SupportClaimText.here(name: "Anna").text(taken: "T", here: "H {name} here"), "H Anna here")
    }

    func testClaimTextNeedsAMainThreadOccupation() {
        XCTAssertNil(supportClaimText(peerId: self.peerId(1), isMainThread: true, occupations: [:]))
        XCTAssertNil(supportClaimText(peerId: nil, isMainThread: true, occupations: [:]))
    }

    func testClaimNamesAreKeyedByThePeerIdText() {
        let names = supportClaimNames(names: [self.peerId(5): "Anna", self.peerId(7): ""])
        XCTAssertEqual(names[String(self.peerId(5).toInt64())], "Anna")
        XCTAssertEqual(names[String(self.peerId(7).toInt64())], "")
        XCTAssertEqual(names.count, 2)
    }
}
