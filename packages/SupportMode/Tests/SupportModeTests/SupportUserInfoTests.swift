import XCTest
import TelegramCore
import SupportMode

final class SupportUserInfoTests: XCTestCase {
    private func peerId(_ id: Int64, namespace: EnginePeer.Id.Namespace = Namespaces.Peer.CloudUser) -> EnginePeer.Id {
        return EnginePeer.Id(namespace: namespace, id: EnginePeer.Id.Id._internalFromInt64Value(id))
    }

    private func content(_ text: String, _ entities: [MessageTextEntity] = [], original: [MessageTextEntity] = []) -> SupportUserInfoContent {
        return supportUserInfoContent(text: text, entities: entities, originalEntities: original)
    }

    private func scalars(_ values: [UInt32]) -> String {
        return String(String.UnicodeScalarView(values.compactMap(UnicodeScalar.init)))
    }

    func testContentTrimsAndShiftsEntities() {
        let result = self.content(" \n ab cd\n ", [MessageTextEntity(range: 3 ..< 5, type: .Bold), MessageTextEntity(range: 0 ..< 2, type: .Italic)])
        XCTAssertEqual(result.text, "ab cd")
        XCTAssertEqual(result.entities, [MessageTextEntity(range: 0 ..< 2, type: .Bold)])
    }

    func testContentSortsEntitiesByStartEndThenType() {
        let result = self.content("abcdef", [
            MessageTextEntity(range: 2 ..< 4, type: .Bold),
            MessageTextEntity(range: 0 ..< 4, type: .Italic),
            MessageTextEntity(range: 0 ..< 2, type: .Italic),
            MessageTextEntity(range: 0 ..< 2, type: .Bold)
        ])
        XCTAssertEqual(result.entities, [
            MessageTextEntity(range: 0 ..< 2, type: .Bold),
            MessageTextEntity(range: 0 ..< 2, type: .Italic),
            MessageTextEntity(range: 0 ..< 4, type: .Italic),
            MessageTextEntity(range: 2 ..< 4, type: .Bold)
        ])
    }

    func testDateEntityKeepsTheOriginalFormat() {
        let original = MessageTextEntity(range: 0 ..< 4, type: .FormattedDate(format: .relative, date: 100))
        let edited = MessageTextEntity(range: 0 ..< 4, type: .FormattedDate(format: .full(timeFormat: .short, dateFormat: .short, dayOfWeek: false), date: 100))
        let other = MessageTextEntity(range: 5 ..< 9, type: .FormattedDate(format: .full(timeFormat: .short, dateFormat: .short, dayOfWeek: false), date: 200))
        let result = self.content("date date", [edited, other], original: [original])
        XCTAssertEqual(result.entities, [original, other])
    }

    func testUnchangedCloses() {
        let original = self.content("note", [MessageTextEntity(range: 0 ..< 4, type: .Bold)])
        let current = self.content("note \n", [MessageTextEntity(range: 0 ..< 4, type: .Bold)])
        XCTAssertEqual(supportUserInfoSaveDecision(original: original, current: current), .close)
    }

    func testEmptyingAsksToDelete() {
        XCTAssertEqual(supportUserInfoSaveDecision(original: self.content("note"), current: self.content(" \n ")), .confirmDelete)
    }

    func testEmptyWithoutANoteCloses() {
        XCTAssertEqual(supportUserInfoSaveDecision(original: self.content(""), current: self.content("  ")), .close)
    }

    func testEntityChangeSaves() {
        let original = self.content("note")
        let current = self.content("note", [MessageTextEntity(range: 0 ..< 4, type: .Italic)])
        XCTAssertEqual(supportUserInfoSaveDecision(original: original, current: current), .save)
    }

    func testLimitCountsUtf16() {
        let atLimit = String(repeating: "a", count: supportUserInfoMaxLength)
        XCTAssertEqual(supportUserInfoSaveDecision(original: self.content(""), current: self.content(atLimit)), .save)
        let overLimit = String(repeating: "a", count: supportUserInfoMaxLength - 1) + self.scalars([0x1F600])
        XCTAssertEqual(supportUserInfoSaveDecision(original: self.content(""), current: self.content(overLimit)), .tooLong)
        XCTAssertEqual(supportUserInfoMaxLength, 16384)
    }

    func testAvailableForOtherCloudUsersOnSupportAccounts() {
        let me = self.peerId(1)
        XCTAssertTrue(supportUserInfoAvailable(peerId: self.peerId(2), accountPeerId: me, isSupportMode: true))
        XCTAssertFalse(supportUserInfoAvailable(peerId: self.peerId(2), accountPeerId: me, isSupportMode: false))
        XCTAssertFalse(supportUserInfoAvailable(peerId: me, accountPeerId: me, isSupportMode: true))
        XCTAssertFalse(supportUserInfoAvailable(peerId: self.peerId(2, namespace: Namespaces.Peer.SecretChat), accountPeerId: me, isSupportMode: true))
        XCTAssertFalse(supportUserInfoAvailable(peerId: self.peerId(2, namespace: Namespaces.Peer.CloudGroup), accountPeerId: me, isSupportMode: true))
    }

    func testTitleWarningOnlyForANoteInTheHistoryOfAnotherUser() {
        let me = self.peerId(1)
        let user = self.peerId(2)
        XCTAssertTrue(supportTitleShowsWarning(peerId: user, accountPeerId: me, hasUserInfo: true, isHistoryMode: true))
        XCTAssertFalse(supportTitleShowsWarning(peerId: user, accountPeerId: me, hasUserInfo: false, isHistoryMode: true))
        XCTAssertFalse(supportTitleShowsWarning(peerId: user, accountPeerId: me, hasUserInfo: true, isHistoryMode: false))
        XCTAssertFalse(supportTitleShowsWarning(peerId: me, accountPeerId: me, hasUserInfo: true, isHistoryMode: true))
        XCTAssertFalse(supportTitleShowsWarning(peerId: self.peerId(2, namespace: Namespaces.Peer.SecretChat), accountPeerId: me, hasUserInfo: true, isHistoryMode: true))
        XCTAssertFalse(supportTitleShowsWarning(peerId: self.peerId(2, namespace: Namespaces.Peer.CloudChannel), accountPeerId: me, hasUserInfo: true, isHistoryMode: true))
    }

    func testTitleStatusPutsTheWarningFirst() {
        let warning = self.scalars([0x26A0, 0xFE0F]) + " check info"
        let both = supportTitleStatus(warning: warning, claim: "chat taken")
        XCTAssertEqual(both?.text, warning + " " + self.scalars([0xB7]) + " chat taken")
        XCTAssertEqual(both?.claimRange, NSRange(location: 16, length: 10))
        XCTAssertEqual(supportTitleStatus(warning: "w", claim: nil)?.text, "w")
        XCTAssertNil(supportTitleStatus(warning: "w", claim: nil)?.claimRange)
        XCTAssertEqual(supportTitleStatus(warning: nil, claim: "c")?.claimRange, NSRange(location: 0, length: 1))
        XCTAssertNil(supportTitleStatus(warning: nil, claim: nil))
    }

    func testLabel() {
        XCTAssertEqual(supportUserInfoLabel(author: "Agent", dateText: "1 Jan", template: "{author}, {date}"), "Agent, 1 Jan")
        XCTAssertEqual(supportUserInfoLabel(author: "", dateText: "1 Jan", template: "{author}, {date}"), "1 Jan")
    }
}
