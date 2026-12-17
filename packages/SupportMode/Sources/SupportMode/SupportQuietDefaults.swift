import Foundation
import TelegramCore

public func supportHidesProfilePhotos(isSupportMode: Bool, hideProfilePhotos: Bool) -> Bool {
    return isSupportMode && hideProfilePhotos
}

public func supportHidesProfilePhotos(supportContext: SupportContext?) -> Bool {
    guard let supportContext else {
        return false
    }
    return supportHidesProfilePhotos(isSupportMode: true, hideProfilePhotos: supportContext.currentHideProfilePhotos)
}

public func supportCommonGroupBanUser(isSupportMode: Bool, peerIds: Set<EnginePeer.Id>, canBanMembers: Bool, isMonoforum: Bool) -> EnginePeer.Id? {
    guard isSupportMode, canBanMembers, !isMonoforum, peerIds.count == 1, let peerId = peerIds.first, peerId.namespace == Namespaces.Peer.CloudUser else {
        return nil
    }
    return peerId
}
