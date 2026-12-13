import Foundation
import SwiftSignalKit
import TelegramCore

public enum SupportChatListPlace {
    case main
    case archive
    case folder
    case forum
    case savedMessages
    case community
}

public func supportChatListPlaceHidesOutgoingOnly(_ place: SupportChatListPlace) -> Bool {
    switch place {
    case .main, .archive, .folder:
        return true
    case .forum, .savedMessages, .community:
        return false
    }
}

public func supportChatListHidesOutgoingOnly(supportContext: SupportContext?, place: SupportChatListPlace) -> Signal<Bool, NoError> {
    guard let supportContext, supportChatListPlaceHidesOutgoingOnly(place) else {
        return .single(false)
    }
    return supportContext.hidesChatsWithoutIncomingMessages |> distinctUntilChanged
}
