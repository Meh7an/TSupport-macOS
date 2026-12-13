import Foundation
import SwiftSignalKit
import TelegramCore

public func supportModeLostSignal(isSupportUser: Bool, ownPhone: Signal<String?, NoError>, isPrimary: Signal<Bool, NoError>) -> Signal<Void, NoError> {
    return ownPhone
    |> filter { phone in
        return phone != nil
    }
    |> take(1)
    |> filter { phone in
        return supportModeWasLost(phone: phone, isSupportUser: isSupportUser)
    }
    |> mapToSignal { _ -> Signal<Void, NoError> in
        return isPrimary
        |> filter { $0 }
        |> take(1)
        |> map { _ -> Void in
            return Void()
        }
    }
}

public final class SupportModeLostOffer {
    public static let shared = SupportModeLostOffer()

    private let offered = Atomic<Bool>(value: false)

    public init() {
    }

    public func claim() -> Bool {
        return !self.offered.swap(true)
    }
}
