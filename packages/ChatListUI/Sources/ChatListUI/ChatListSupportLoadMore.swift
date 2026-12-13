import Cocoa
import SupportMode

final class ChatListSupportLoadMoreRow: ChatListRow {
    let row: SupportChatListLoadMoreRow
    let isFolder: Bool
    private let loadMore: (Int32) -> Void

    init(_ initialSize: NSSize, stableId: AnyHashable, row: SupportChatListLoadMoreRow, isFolder: Bool, loadMore: @escaping (Int32) -> Void) {
        self.row = row
        self.isFolder = isFolder
        self.loadMore = loadMore
        super.init(initialSize, stableId: stableId)
    }

    override var height: CGFloat {
        return isFolder ? 64 : 44
    }

    var holeTimestamp: Int32? {
        if case let .loadMore(holeTimestamp) = row {
            return holeTimestamp
        }
        return nil
    }

    func invoke() {
        if let holeTimestamp {
            loadMore(holeTimestamp)
        }
    }
}

func supportChatListPlace(_ mode: PeerListMode) -> SupportChatListPlace {
    switch mode {
    case .plain:
        return .main
    case let .folder(groupId):
        return groupId == .archive ? .archive : .folder
    case .filter:
        return .folder
    case .forum:
        return .forum
    case .savedMessagesChats:
        return .savedMessages
    case .community:
        return .community
    }
}
