import Foundation
import TelegramCore

public enum SupportChatListLoadMoreRow: Equatable {
    case loadMore(holeTimestamp: Int32)
    case loading
}

public func supportChatListLoadMoreRow(holeTimestamp: Int32?, listIsLoading: Bool, loadTill: Int32?) -> SupportChatListLoadMoreRow? {
    guard let holeTimestamp else {
        return nil
    }
    if let loadTill, supportChatListHoleIsHeld(holeTimestamp: holeTimestamp, loadTill: loadTill) {
        return .loadMore(holeTimestamp: holeTimestamp)
    }
    return listIsLoading ? nil : .loading
}

public func supportChatListShowsSpinner(listIsLoading: Bool, row: SupportChatListLoadMoreRow?) -> Bool {
    if case .loadMore = row {
        return false
    }
    return listIsLoading
}
