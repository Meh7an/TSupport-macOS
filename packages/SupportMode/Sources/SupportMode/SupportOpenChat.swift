import AppKit
import SwiftSignalKit
import TelegramCore

public protocol SupportClaimableChat: AnyObject {
    var supportClaimPeerId: EnginePeer.Id? { get }
}

public final class SupportOpenChatTracker {
    private let open: (EnginePeer.Id) -> Disposable
    private let token = MetaDisposable()
    private var peerId: EnginePeer.Id?
    private var isAppeared = false
    private var isOnScreen = true
    public private(set) var claimedPeerId: EnginePeer.Id?

    public init(open: @escaping (EnginePeer.Id) -> Disposable) {
        self.open = open
    }

    deinit {
        self.token.dispose()
    }

    public func setPeerId(_ peerId: EnginePeer.Id?) {
        self.peerId = peerId
        self.update()
    }

    public func setAppeared(_ isAppeared: Bool) {
        self.isAppeared = isAppeared
        self.update()
    }

    public func setOnScreen(_ isOnScreen: Bool) {
        self.isOnScreen = isOnScreen
        self.update()
    }

    public func windowBecameKey() {
        guard let claimedPeerId = self.claimedPeerId else {
            return
        }
        self.token.set(self.open(claimedPeerId))
    }

    private func update() {
        let target = self.isAppeared && self.isOnScreen ? self.peerId : nil
        if target == self.claimedPeerId {
            return
        }
        self.claimedPeerId = target
        self.token.set(target.map(self.open))
    }
}

public func supportWindowIsOnScreen(isVisible: Bool, isMiniaturized: Bool, appIsHidden: Bool) -> Bool {
    return !isMiniaturized && (isVisible || appIsHidden)
}

public final class SupportOpenChatClaim {
    private let tracker: SupportOpenChatTracker
    private weak var window: NSWindow?
    private var observers: [NSObjectProtocol] = []

    public init(window: NSWindow, open: @escaping (EnginePeer.Id) -> Disposable) {
        self.tracker = SupportOpenChatTracker(open: open)
        self.window = window

        let center = NotificationCenter.default
        let windowNames: [Notification.Name] = [
            NSWindow.didChangeOcclusionStateNotification,
            NSWindow.didMiniaturizeNotification,
            NSWindow.didDeminiaturizeNotification,
        ]
        for name in windowNames {
            self.observers.append(center.addObserver(forName: name, object: window, queue: .main, using: { [weak self] _ in
                self?.updateOnScreen()
            }))
        }
        for name in [NSApplication.didHideNotification, NSApplication.didUnhideNotification] {
            self.observers.append(center.addObserver(forName: name, object: NSApp, queue: .main, using: { [weak self] _ in
                self?.updateOnScreen()
            }))
        }
        self.observers.append(center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: window, queue: .main, using: { [weak self] _ in
            self?.tracker.windowBecameKey()
        }))
        self.updateOnScreen()
    }

    public static func make(account: Account, window: NSWindow) -> SupportOpenChatClaim? {
        guard let supportContext = account.supportContext else {
            return nil
        }
        return SupportOpenChatClaim(window: window, open: { peerId in
            return supportContext.openChat(peerId: peerId)
        })
    }

    deinit {
        for observer in self.observers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    public var claimedPeerId: EnginePeer.Id? {
        return self.tracker.claimedPeerId
    }

    public func setPeerId(_ peerId: EnginePeer.Id?) {
        self.tracker.setPeerId(peerId)
    }

    public func setAppeared(_ isAppeared: Bool) {
        self.updateOnScreen()
        self.tracker.setAppeared(isAppeared)
    }

    private func updateOnScreen() {
        guard let window = self.window else {
            self.tracker.setOnScreen(false)
            return
        }
        self.tracker.setOnScreen(supportWindowIsOnScreen(isVisible: window.isVisible, isMiniaturized: window.isMiniaturized, appIsHidden: NSApp?.isHidden ?? false))
    }
}

public enum SupportClaimText: Equatable {
    case taken
    case here(name: String)

    public func text(taken: String, here: String) -> String {
        switch self {
        case .taken:
            return taken
        case let .here(name):
            return here.replacingOccurrences(of: "{name}", with: name)
        }
    }
}

public func supportClaimText(name: String) -> SupportClaimText {
    if name.isEmpty || name.hasPrefix("[rand^") {
        return .taken
    }
    return .here(name: name)
}

public func supportClaimText(peerId: EnginePeer.Id?, isMainThread: Bool, occupations: [EnginePeer.Id: SupportOccupation]) -> SupportClaimText? {
    guard isMainThread, let peerId, let occupation = occupations[peerId] else {
        return nil
    }
    return supportClaimText(name: occupation.name)
}

public func supportClaimNames(_ occupations: [EnginePeer.Id: SupportOccupation]) -> [String: String] {
    return supportClaimNames(names: occupations.mapValues { $0.name })
}

public func supportClaimNames(names: [EnginePeer.Id: String]) -> [String: String] {
    var result: [String: String] = [:]
    for (peerId, name) in names {
        result[String(peerId.toInt64())] = name
    }
    return result
}
