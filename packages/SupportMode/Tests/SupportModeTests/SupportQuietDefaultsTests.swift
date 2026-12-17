import XCTest
import TelegramCore
import SupportMode

final class SupportQuietDefaultsTests: XCTestCase {
    private func userId(_ id: Int64) -> EnginePeer.Id {
        return EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(id))
    }

    private func channelId(_ id: Int64) -> EnginePeer.Id {
        return EnginePeer.Id(namespace: Namespaces.Peer.CloudChannel, id: EnginePeer.Id.Id._internalFromInt64Value(id))
    }

    func testProfilePhotosAreHiddenOnlyOnSupportWithTheSwitchOn() {
        XCTAssertTrue(supportHidesProfilePhotos(isSupportMode: true, hideProfilePhotos: true))
        XCTAssertFalse(supportHidesProfilePhotos(isSupportMode: true, hideProfilePhotos: false))
        XCTAssertFalse(supportHidesProfilePhotos(isSupportMode: false, hideProfilePhotos: true))
        XCTAssertFalse(supportHidesProfilePhotos(supportContext: nil))
    }

    func testCommonGroupBansApplyToOneUserOnSupportWithBanRights() {
        let user = userId(1)
        XCTAssertEqual(supportCommonGroupBanUser(isSupportMode: true, peerIds: [user], canBanMembers: true, isMonoforum: false), user)
        XCTAssertNil(supportCommonGroupBanUser(isSupportMode: false, peerIds: [user], canBanMembers: true, isMonoforum: false))
        XCTAssertNil(supportCommonGroupBanUser(isSupportMode: true, peerIds: [user], canBanMembers: false, isMonoforum: false))
        XCTAssertNil(supportCommonGroupBanUser(isSupportMode: true, peerIds: [user], canBanMembers: true, isMonoforum: true))
        XCTAssertNil(supportCommonGroupBanUser(isSupportMode: true, peerIds: [user, userId(2)], canBanMembers: true, isMonoforum: false))
        XCTAssertNil(supportCommonGroupBanUser(isSupportMode: true, peerIds: [], canBanMembers: true, isMonoforum: false))
    }

    func testCommonGroupBansSkipChannelsAndAnonymousSenders() {
        XCTAssertNil(supportCommonGroupBanUser(isSupportMode: true, peerIds: [channelId(1)], canBanMembers: true, isMonoforum: false))
    }
}
