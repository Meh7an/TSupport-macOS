import SwiftSignalKit
import TelegramCore

public let supportClaimReleaseTimeout: Double = 2.0

public func supportReleaseClaims(_ releases: [Signal<Never, NoError>], timeout: Double = supportClaimReleaseTimeout, queue: Queue = .mainQueue()) -> Signal<Never, NoError> {
    if releases.isEmpty {
        return .complete()
    }
    let finished = releases.map { release -> Signal<Void, NoError> in
        return release
        |> map { _ -> Void in
            return Void()
        }
        |> then(.single(Void()))
    }
    return combineLatest(finished)
    |> take(1)
    |> ignoreValues
    |> SwiftSignalKit.timeout(timeout, queue: queue, alternate: Signal<Never, NoError>.complete())
}

public func supportReleaseClaims(accounts: [Account]) -> Signal<Never, NoError> {
    return supportReleaseClaims(accounts.compactMap { $0.supportContext?.releaseClaim() })
}
