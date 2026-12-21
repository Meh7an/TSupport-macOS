import AppKit
import SwiftSignalKit
import TelegramCore

public enum SupportKeyScope: Equatable {
    case supportChat
    case chat
    case mainWindow
}

public enum SupportKeyAction: String, CaseIterable {
    case previousChat
    case nextChat
    case previousOpenedChat
    case nextOpenedChat
    case previousUnreadChat
    case nextUnreadChat
    case muteChat
    case closeChat
    case showCurrentChat
    case openAbuseBot
    case reloadTemplates
    case sendAndStay

    public static let maxCombos = 2

    public var scope: SupportKeyScope {
        switch self {
        case .previousOpenedChat, .nextOpenedChat:
            return .supportChat
        case .muteChat, .closeChat, .sendAndStay:
            return .chat
        case .previousChat, .nextChat, .previousUnreadChat, .nextUnreadChat, .showCurrentChat, .openAbuseBot, .reloadTemplates:
            return .mainWindow
        }
    }

    public var walksChatList: Bool {
        return self == .previousChat || self == .nextChat
    }

    public var defaultCombos: [SupportKeyCombo] {
        let commandShift: SupportKeyCombo.Modifiers = [.command, .shift]
        let controlShift: SupportKeyCombo.Modifiers = [.control, .shift]
        let optionShift: SupportKeyCombo.Modifiers = [.alternate, .shift]
        switch self {
        case .previousChat:
            return [SupportKeyCombo(key: SupportKeyCombo.upKey, modifiers: [.alternate])]
        case .nextChat:
            return [SupportKeyCombo(key: SupportKeyCombo.downKey, modifiers: [.alternate])]
        case .previousOpenedChat:
            return [SupportKeyCombo(key: "X", modifiers: commandShift), SupportKeyCombo(key: "X", modifiers: controlShift)]
        case .nextOpenedChat:
            return [SupportKeyCombo(key: "C", modifiers: commandShift), SupportKeyCombo(key: "C", modifiers: controlShift)]
        case .previousUnreadChat:
            return [SupportKeyCombo(key: SupportKeyCombo.upKey, modifiers: optionShift)]
        case .nextUnreadChat:
            return [SupportKeyCombo(key: SupportKeyCombo.downKey, modifiers: optionShift)]
        case .muteChat:
            return [SupportKeyCombo(key: "M", modifiers: controlShift)]
        case .closeChat:
            return [SupportKeyCombo(key: SupportKeyCombo.escapeKey, modifiers: [])]
        case .showCurrentChat:
            return [SupportKeyCombo(key: "L", modifiers: controlShift)]
        case .openAbuseBot:
            return [SupportKeyCombo(key: "A", modifiers: commandShift), SupportKeyCombo(key: "A", modifiers: controlShift)]
        case .reloadTemplates:
            return [SupportKeyCombo(key: "F5", modifiers: []), SupportKeyCombo(key: "R", modifiers: controlShift)]
        case .sendAndStay:
            return [SupportKeyCombo(key: SupportKeyCombo.returnKey, modifiers: controlShift)]
        }
    }
}

public enum SupportKeyCode {
    public static let a: UInt16 = 0
    public static let c: UInt16 = 8
    public static let l: UInt16 = 37
    public static let m: UInt16 = 46
    public static let x: UInt16 = 7
    public static let returnKey: UInt16 = 36
    public static let keypadEnter: UInt16 = 76
    public static let tab: UInt16 = 48
    public static let escape: UInt16 = 53
    public static let f5: UInt16 = 96
    public static let upArrow: UInt16 = 126
    public static let downArrow: UInt16 = 125
}

private let supportKeyNames: [(keyCode: UInt16, name: String)] = [
    (0, "A"), (11, "B"), (8, "C"), (2, "D"), (14, "E"), (3, "F"), (5, "G"), (4, "H"), (34, "I"), (38, "J"),
    (40, "K"), (37, "L"), (46, "M"), (45, "N"), (31, "O"), (35, "P"), (12, "Q"), (15, "R"), (1, "S"), (17, "T"),
    (32, "U"), (9, "V"), (13, "W"), (7, "X"), (16, "Y"), (6, "Z"),
    (29, "0"), (18, "1"), (19, "2"), (20, "3"), (21, "4"), (23, "5"), (22, "6"), (26, "7"), (28, "8"), (25, "9"),
    (82, "0"), (83, "1"), (84, "2"), (85, "3"), (86, "4"), (87, "5"), (88, "6"), (89, "7"), (91, "8"), (92, "9"),
    (36, SupportKeyCombo.returnKey), (76, SupportKeyCombo.returnKey), (48, SupportKeyCombo.tabKey),
    (53, SupportKeyCombo.escapeKey), (49, " "),
    (122, "F1"), (120, "F2"), (99, "F3"), (118, "F4"), (96, "F5"), (97, "F6"), (98, "F7"), (100, "F8"),
    (101, "F9"), (109, "F10"), (103, "F11"), (111, "F12"),
    (126, SupportKeyCombo.upKey), (125, SupportKeyCombo.downKey), (123, "Left"), (124, "Right"),
    (27, "-"), (24, "="), (33, "["), (30, "]"), (41, ";"), (39, "'"), (43, ","), (47, "."), (44, "/"), (42, "\\"),
    (50, "`"),
]

public func supportKeyName(keyCode: UInt16) -> String? {
    return supportKeyNames.first(where: { $0.keyCode == keyCode })?.name
}

public func supportKeyCodes(name: String) -> [UInt16] {
    return supportKeyNames.filter { $0.name == name }.map(\.keyCode)
}

public func supportKeyModifiers(_ flags: NSEvent.ModifierFlags) -> NSEvent.ModifierFlags {
    return flags.intersection([.shift, .control, .option, .command])
}

public func supportKeyComboModifiers(_ flags: NSEvent.ModifierFlags) -> SupportKeyCombo.Modifiers {
    var result: SupportKeyCombo.Modifiers = []
    if flags.contains(.shift) {
        result.insert(.shift)
    }
    if flags.contains(.control) {
        result.insert(.control)
    }
    if flags.contains(.option) {
        result.insert(.alternate)
    }
    if flags.contains(.command) {
        result.insert(.command)
    }
    return result
}

public func supportTypeToSearchText(characters: String?, modifiers: NSEvent.ModifierFlags) -> String? {
    guard let characters else {
        return nil
    }
    return supportSearchTypedText(characters, modifiers: supportKeyComboModifiers(modifiers), appending: false)
}

public func supportEventModifiers(_ modifiers: SupportKeyCombo.Modifiers) -> NSEvent.ModifierFlags {
    var result: NSEvent.ModifierFlags = []
    if modifiers.contains(.shift) {
        result.insert(.shift)
    }
    if modifiers.contains(.control) {
        result.insert(.control)
    }
    if modifiers.contains(.alternate) {
        result.insert(.option)
    }
    if modifiers.contains(.command) {
        result.insert(.command)
    }
    return result
}

public func supportKeyCombo(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) -> SupportKeyCombo? {
    guard let name = supportKeyName(keyCode: keyCode) else {
        return nil
    }
    return SupportKeyCombo(key: name, modifiers: supportKeyComboModifiers(modifiers))
}

public func supportKeyComboAvoidsTyping(_ combo: SupportKeyCombo) -> Bool {
    if combo.key == SupportKeyCombo.escapeKey || combo.isFunctionKey {
        return true
    }
    return !combo.modifiers.intersection([.control, .alternate, .command]).isEmpty
}

public func supportKeyComboIsReserved(_ combo: SupportKeyCombo, for action: SupportKeyAction) -> Bool {
    let key = combo.key
    let modifiers = combo.modifiers
    let digits = (0 ... 9).map(String.init)
    let arrows = [SupportKeyCombo.upKey, SupportKeyCombo.downKey, "Left", "Right"]
    if key == SupportKeyCombo.tabKey {
        return true
    }
    if key == SupportKeyCombo.returnKey {
        return action != .sendAndStay || modifiers.isEmpty || modifiers == [.shift] || modifiers == [.alternate] || modifiers == [.command] || modifiers == [.command, .shift]
    }
    if key == SupportKeyCombo.escapeKey && modifiers.isEmpty {
        return action != .closeChat
    }
    if modifiers.contains(.command) && ["K", "L", "Y", "Z"].contains(key) {
        return true
    }
    if modifiers.isSuperset(of: [.command, .shift]) && ["F", "I", "M", "U"].contains(key) {
        return true
    }
    switch modifiers {
    case [.command]:
        return ["A", "B", "C", "F", "H", "I", "K", "M", "O", "Q", "R", "S", "T", "U", "V", "W", "X", "Z", ",", ";", "/", "\\", "`", ".", " "].contains(key) || digits.contains(key) || arrows.contains(key)
    case [.command, .shift]:
        return ["I", "K", "P", "U", "V", "Z", ";", "/", "3", "4", "5"].contains(key) || arrows.contains(key)
    case [.alternate, .shift]:
        return key == "Left" || key == "Right"
    case [.command, .alternate]:
        return ["H", "D", "-", " ", SupportKeyCombo.escapeKey].contains(key) || digits.contains(key)
    case [.command, .control]:
        return ["F", "Q", " "].contains(key)
    case [.command, .control, .shift]:
        return ["3", "4", "5"].contains(key)
    case [.control]:
        return key == " " || digits.contains(key) || arrows.contains(key)
    case [.control, .alternate]:
        return key == " "
    case [.alternate]:
        if action.walksChatList && (key == SupportKeyCombo.upKey || key == SupportKeyCombo.downKey) {
            return false
        }
        return arrows.contains(key)
    default:
        return false
    }
}

public enum SupportKeyAssignment: Equatable {
    case assignable
    case unchanged
    case needsModifier
    case reservedByApp
    case usedBy(SupportKeyAction)
}

public struct SupportKeyRegistration: Equatable {
    public let keyCode: UInt16
    public let modifiers: NSEvent.ModifierFlags

    public init(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    public var isFunctionKey: Bool {
        return supportKeyName(keyCode: self.keyCode).map { SupportKeyCombo(key: $0, modifiers: []).isFunctionKey } ?? false
    }
}

public enum SupportKeyResult: Equatable {
    case perform(SupportKeyAction)
    case swallow
    case pass
}

private func supportShortcutOverride(_ action: SupportKeyAction, combos: [SupportKeyCombo]) -> SupportShortcutOverride {
    var result = SupportShortcutOverride(action: .previousOpenedChat, combos: combos)
    result.action = action.rawValue
    return result
}

public struct SupportKeyShortcuts: Equatable {
    public let overrides: [SupportShortcutOverride]

    public static let defaults = SupportKeyShortcuts()

    public init(overrides: [SupportShortcutOverride] = []) {
        self.overrides = overrides
    }

    public func combos(_ action: SupportKeyAction) -> [SupportKeyCombo] {
        if let override = self.overrides.first(where: { $0.action == action.rawValue }) {
            return Array(override.combos.prefix(SupportKeyAction.maxCombos))
        }
        return action.defaultCombos
    }

    public var isDefault: Bool {
        return SupportKeyAction.allCases.allSatisfy { self.combos($0) == $0.defaultCombos }
    }

    public func setting(_ combos: [SupportKeyCombo], for action: SupportKeyAction) -> SupportKeyShortcuts {
        var result = self.overrides.filter { $0.action != action.rawValue }
        let combos = Array(combos.prefix(SupportKeyAction.maxCombos))
        if combos != action.defaultCombos {
            result.append(supportShortcutOverride(action, combos: combos))
        }
        return SupportKeyShortcuts(overrides: result)
    }

    public func assigning(_ combo: SupportKeyCombo, slot: Int, for action: SupportKeyAction) -> SupportKeyShortcuts {
        var combos = self.combos(action)
        if slot < combos.count {
            combos[slot] = combo
        } else {
            combos.append(combo)
        }
        return self.setting(combos, for: action)
    }

    public func removing(slot: Int, from action: SupportKeyAction) -> SupportKeyShortcuts {
        var combos = self.combos(action)
        if slot < combos.count {
            combos.remove(at: slot)
        }
        return self.setting(combos, for: action)
    }

    public func moving(_ combo: SupportKeyCombo, from other: SupportKeyAction, toSlot slot: Int, of action: SupportKeyAction) -> SupportKeyShortcuts {
        return self.setting(self.combos(other).filter { $0 != combo }, for: other).assigning(combo, slot: slot, for: action)
    }

    public func action(for combo: SupportKeyCombo) -> SupportKeyAction? {
        return SupportKeyAction.allCases.first(where: { self.combos($0).contains(combo) })
    }

    public func assignment(of combo: SupportKeyCombo, to action: SupportKeyAction) -> SupportKeyAssignment {
        if !supportKeyComboAvoidsTyping(combo) {
            return .needsModifier
        }
        if supportKeyComboIsReserved(combo, for: action) {
            return .reservedByApp
        }
        if self.combos(action).contains(combo) {
            return .unchanged
        }
        if let other = self.action(for: combo) {
            return .usedBy(other)
        }
        return .assignable
    }

    public func result(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, isRepeat: Bool, scopes: [SupportKeyScope], composerHasSelection: Bool) -> SupportKeyResult {
        guard let combo = supportKeyCombo(keyCode: keyCode, modifiers: modifiers) else {
            return .pass
        }
        guard let action = SupportKeyAction.allCases.first(where: { scopes.contains($0.scope) && self.combos($0).contains(combo) }) else {
            if scopes.contains(.mainWindow) && self.unassignedChatListCombos.contains(combo) {
                return .swallow
            }
            return .pass
        }
        if composerHasSelection, supportKeyComboIsFormatKey(combo) {
            return .pass
        }
        if isRepeat && !action.walksChatList {
            return .swallow
        }
        return .perform(action)
    }

    public var unassignedChatListCombos: [SupportKeyCombo] {
        let stock = SupportKeyAction.previousChat.defaultCombos + SupportKeyAction.nextChat.defaultCombos
        return stock.filter { self.action(for: $0) == nil }
    }

    public var escapeClosesChat: Bool {
        return self.combos(.closeChat).contains(SupportKeyCombo(key: SupportKeyCombo.escapeKey, modifiers: []))
    }

    public func registrations(scopes: [SupportKeyScope]) -> [SupportKeyRegistration] {
        var combos: [SupportKeyCombo] = []
        for action in SupportKeyAction.allCases where scopes.contains(action.scope) {
            combos.append(contentsOf: self.combos(action))
        }
        if scopes.contains(.mainWindow) {
            combos.append(contentsOf: self.unassignedChatListCombos)
        }
        var result: [SupportKeyRegistration] = []
        for combo in combos where supportKeyComboIsRegistered(combo) {
            for keyCode in supportKeyCodes(name: combo.key) {
                let registration = SupportKeyRegistration(keyCode: keyCode, modifiers: supportEventModifiers(combo.modifiers))
                if !result.contains(registration) {
                    result.append(registration)
                }
            }
        }
        return result
    }

    public func display(_ action: SupportKeyAction, escape: String, space: String) -> String? {
        let combos = self.combos(action)
        if combos.isEmpty {
            return nil
        }
        return combos.map { $0.displayString(escape: escape, space: space) }.joined(separator: "  ")
    }

    public var reloadTemplatesMenuKeyEquivalent: (key: String, modifiers: NSEvent.ModifierFlags)? {
        return self.combos(.reloadTemplates).first.flatMap(supportMenuKeyEquivalent)
    }
}

public func supportKeyComboIsRegistered(_ combo: SupportKeyCombo) -> Bool {
    if combo.key == SupportKeyCombo.returnKey {
        return false
    }
    return !(combo.key == SupportKeyCombo.escapeKey && combo.modifiers.isEmpty)
}

public func supportReturnKey(modifiers: NSEvent.ModifierFlags, shortcuts: SupportKeyShortcuts) -> SupportReturnKey {
    let combo = SupportKeyCombo(key: SupportKeyCombo.returnKey, modifiers: supportKeyComboModifiers(modifiers))
    if shortcuts.combos(.sendAndStay).contains(combo) {
        return .sendWithoutSwitching
    }
    return .regular
}

public func supportMenuKeyEquivalent(_ combo: SupportKeyCombo) -> (key: String, modifiers: NSEvent.ModifierFlags)? {
    let modifiers = supportEventModifiers(combo.modifiers)
    func function(_ value: Int) -> String {
        return UnicodeScalar(UInt32(value)).map { String(Character($0)) } ?? ""
    }
    switch combo.key {
    case SupportKeyCombo.upKey:
        return (function(NSUpArrowFunctionKey), modifiers)
    case SupportKeyCombo.downKey:
        return (function(NSDownArrowFunctionKey), modifiers)
    case "Left":
        return (function(NSLeftArrowFunctionKey), modifiers)
    case "Right":
        return (function(NSRightArrowFunctionKey), modifiers)
    case SupportKeyCombo.escapeKey:
        return (function(27), modifiers)
    default:
        break
    }
    if combo.isFunctionKey, let number = Int(combo.key.dropFirst()), number >= 1, number <= 12 {
        return (function(NSF1FunctionKey + number - 1), modifiers)
    }
    if supportKeyCodes(name: combo.key).isEmpty {
        return nil
    }
    return (combo.key.lowercased(), modifiers)
}

public struct SupportKeyComboFields: Equatable {
    public let key: String
    public let control: Bool
    public let option: Bool
    public let shift: Bool
    public let command: Bool

    public init(_ combo: SupportKeyCombo) {
        switch combo.key {
        case SupportKeyCombo.returnKey:
            self.key = "return"
        case SupportKeyCombo.tabKey:
            self.key = "tab"
        case SupportKeyCombo.escapeKey:
            self.key = "escape"
        case SupportKeyCombo.upKey:
            self.key = "up"
        case SupportKeyCombo.downKey:
            self.key = "down"
        case "Left":
            self.key = "left"
        case "Right":
            self.key = "right"
        case " ":
            self.key = "space"
        default:
            self.key = combo.key
        }
        self.control = combo.modifiers.contains(.control)
        self.option = combo.modifiers.contains(.alternate)
        self.shift = combo.modifiers.contains(.shift)
        self.command = combo.modifiers.contains(.command)
    }
}

public enum SupportKeyRecording: Equatable {
    case cancel
    case ignore
    case combo(SupportKeyCombo)
}

public func supportKeyRecording(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, isRepeat: Bool) -> SupportKeyRecording {
    if keyCode == SupportKeyCode.escape && supportKeyModifiers(modifiers).isEmpty {
        return .cancel
    }
    if isRepeat {
        return .ignore
    }
    guard let combo = supportKeyCombo(keyCode: keyCode, modifiers: modifiers) else {
        return .ignore
    }
    return .combo(combo)
}

public func supportKeyShortcuts(supportContext: SupportContext?) -> SupportKeyShortcuts {
    return SupportKeyShortcuts(overrides: supportContext?.currentShortcutOverrides ?? [])
}

public func supportKeyShortcutsSignal(engine: TelegramEngine) -> Signal<SupportKeyShortcuts, NoError> {
    return engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.ApplicationSpecificPreference(key: PreferencesKeys.supportSettings))
    |> map { entry -> SupportKeyShortcuts in
        return SupportKeyShortcuts(overrides: entry?.get(SupportSettings.self)?.shortcutOverrides ?? [])
    }
    |> distinctUntilChanged
}

public func updateSupportKeyShortcuts(engine: TelegramEngine, _ update: @escaping (SupportKeyShortcuts) -> SupportKeyShortcuts) -> Signal<Never, NoError> {
    return updateSupportSettingsInteractively(engine: engine, { settings in
        var settings = settings
        settings.shortcutOverrides = update(SupportKeyShortcuts(overrides: settings.shortcutOverrides)).overrides
        return settings
    })
}

public final class SupportKeyHandlerOwner: NSObject {
    public private(set) var shortcuts: SupportKeyShortcuts
    private let disposable = MetaDisposable()
    private var functionKeyMonitor: Any?

    public init(shortcuts: SupportKeyShortcuts) {
        self.shortcuts = shortcuts
    }

    deinit {
        self.disposable.dispose()
        self.removeFunctionKeyMonitor()
    }

    public func observe(_ signal: Signal<SupportKeyShortcuts, NoError>, update: @escaping (SupportKeyHandlerOwner) -> Void) {
        self.disposable.set((signal |> deliverOnMainQueue).start(next: { [weak self] shortcuts in
            guard let self, shortcuts != self.shortcuts else {
                return
            }
            self.shortcuts = shortcuts
            update(self)
        }))
    }

    public func setFunctionKeyMonitor(window: NSWindow, registrations: [SupportKeyRegistration], handler: @escaping (NSEvent) -> Bool) {
        self.removeFunctionKeyMonitor()
        let keyCodes = Set(registrations.filter(\.isFunctionKey).map(\.keyCode))
        guard !keyCodes.isEmpty else {
            return
        }
        self.functionKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown, handler: { [weak window] event in
            guard let window, event.window === window, keyCodes.contains(event.keyCode) else {
                return event
            }
            return handler(event) ? nil : event
        })
    }

    public func removeFunctionKeyMonitor() {
        if let monitor = self.functionKeyMonitor {
            NSEvent.removeMonitor(monitor)
            self.functionKeyMonitor = nil
        }
    }
}

public final class SupportChatHistoryNavigator {
    private let target: (Int) -> EnginePeer.Id?
    private let move: (Int) -> Void
    private let steps: (Int, EnginePeer.Id) -> Int
    private let peer: (EnginePeer.Id) -> Signal<EnginePeer?, NoError>
    private let disposable = MetaDisposable()

    public init(target: @escaping (Int) -> EnginePeer.Id?, move: @escaping (Int) -> Void, steps: @escaping (Int, EnginePeer.Id) -> Int = { steps, _ in steps }, peer: @escaping (EnginePeer.Id) -> Signal<EnginePeer?, NoError>) {
        self.target = target
        self.move = move
        self.steps = steps
        self.peer = peer
    }

    public convenience init(supportContext: SupportContext, engine: TelegramEngine) {
        self.init(target: { [weak supportContext] steps in
            return supportContext?.chatHistoryTarget(steps: steps)
        }, move: { [weak supportContext] steps in
            supportContext?.moveChatHistory(steps: steps)
        }, steps: { [weak supportContext] steps, peerId in
            return supportContext?.chatHistorySteps(steps, from: peerId) ?? steps
        }, peer: { peerId in
            return engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: peerId))
        })
    }

    deinit {
        self.disposable.dispose()
    }

    public func go(steps: Int, from openPeerId: EnginePeer.Id?, switchTo: @escaping (EnginePeer) -> Bool) {
        let steps = openPeerId.map { self.steps(steps, $0) } ?? supportChatHistoryStepsWithNoChatOpen(steps)
        guard let peerId = self.target(steps) else {
            return
        }
        self.disposable.set((self.peer(peerId) |> deliverOnMainQueue).start(next: { [weak self] peer in
            guard let self, let peer, self.target(steps) == peerId else {
                return
            }
            self.move(steps)
            if !switchTo(peer) {
                self.move(-steps)
            }
        }))
    }
}

public func supportChatHistoryStepsWithNoChatOpen(_ steps: Int) -> Int {
    return steps < 0 ? 0 : 1
}

public struct SupportReplyDetector {
    private var seenPendingIds: Set<Int32>?

    public init() {
    }

    public mutating func update(pendingOutgoingIds: [Int32]) -> Bool {
        guard let seen = self.seenPendingIds else {
            self.seenPendingIds = Set(pendingOutgoingIds)
            return false
        }
        let replied = pendingOutgoingIds.contains(where: { !seen.contains($0) })
        self.seenPendingIds = seen.union(pendingOutgoingIds)
        return replied
    }
}
