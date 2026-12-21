import XCTest
import AppKit
import SwiftSignalKit
import TelegramCore
import SupportMode

final class SupportKeyShortcutsTests: XCTestCase {
    private struct StockKey {
        let key: String
        let modifiers: SupportKeyCombo.Modifiers?
        let priority: Int
        let owner: String

        func catches(_ combo: SupportKeyCombo) -> Bool {
            guard self.key == combo.key else {
                return false
            }
            guard let modifiers = self.modifiers else {
                return true
            }
            return combo.modifiers.isSuperset(of: modifiers)
        }

        func equals(_ combo: SupportKeyCombo) -> Bool {
            return self.key == combo.key && (self.modifiers ?? []) == combo.modifiers
        }
    }

    private let supportPriority = 2

    private let stockHandlers: [StockKey] = {
        let command: SupportKeyCombo.Modifiers = [.command]
        let commandShift: SupportKeyCombo.Modifiers = [.command, .shift]
        let commandOption: SupportKeyCombo.Modifiers = [.command, .alternate]
        var result: [StockKey] = [
            StockKey(key: "L", modifiers: command, priority: 4, owner: "ApplicationContext lock"),
            StockKey(key: "M", modifiers: commandShift, priority: 4, owner: "ApplicationContext account switcher"),
            StockKey(key: "F", modifiers: commandShift, priority: 4, owner: "ApplicationContext global search"),
            StockKey(key: "Y", modifiers: command, priority: 4, owner: "ApplicationContext"),
            StockKey(key: SupportKeyCombo.tabKey, modifiers: [.control], priority: 4, owner: "ApplicationContext AltTab"),
            StockKey(key: SupportKeyCombo.tabKey, modifiers: [.control, .shift], priority: 4, owner: "ApplicationContext AltTab back"),
            StockKey(key: "/", modifiers: command, priority: 0, owner: "ApplicationContext shortcuts screen"),
            StockKey(key: "-", modifiers: commandOption, priority: 0, owner: "ApplicationContext pinned chat"),
            StockKey(key: SupportKeyCombo.upKey, modifiers: [.alternate], priority: 1, owner: "PeersListController previous row"),
            StockKey(key: SupportKeyCombo.downKey, modifiers: [.alternate], priority: 1, owner: "PeersListController next row"),
            StockKey(key: SupportKeyCombo.escapeKey, modifiers: nil, priority: 0, owner: "PeersListController escape"),
            StockKey(key: SupportKeyCombo.returnKey, modifiers: nil, priority: 0, owner: "PeersListController return"),
            StockKey(key: SupportKeyCombo.upKey, modifiers: nil, priority: 0, owner: "ChatController edit last"),
            StockKey(key: SupportKeyCombo.downKey, modifiers: nil, priority: 0, owner: "ChatController scroll down"),
            StockKey(key: SupportKeyCombo.upKey, modifiers: command, priority: 0, owner: "ChatController reply up"),
            StockKey(key: SupportKeyCombo.downKey, modifiers: command, priority: 0, owner: "ChatController reply down"),
            StockKey(key: SupportKeyCombo.tabKey, modifiers: nil, priority: 2, owner: "ChatController composer focus"),
            StockKey(key: "B", modifiers: command, priority: 1, owner: "ChatController bold"),
            StockKey(key: "F", modifiers: command, priority: 1, owner: "ChatController search"),
            StockKey(key: "I", modifiers: command, priority: 1, owner: "ChatController italic"),
            StockKey(key: "O", modifiers: command, priority: 1, owner: "ChatController attach"),
            StockKey(key: "R", modifiers: command, priority: 1, owner: "ChatController record"),
            StockKey(key: "U", modifiers: command, priority: 1, owner: "ChatController link"),
            StockKey(key: "\\", modifiers: command, priority: 1, owner: "ChatController clear formatting"),
            StockKey(key: "I", modifiers: commandShift, priority: 2, owner: "ChatController quote"),
            StockKey(key: "U", modifiers: commandShift, priority: 2, owner: "ChatController underline"),
            StockKey(key: "K", modifiers: commandShift, priority: 1, owner: "ChatController monospace"),
            StockKey(key: "P", modifiers: commandShift, priority: 1, owner: "ChatController spoiler"),
            StockKey(key: "X", modifiers: commandShift, priority: 1, owner: "ChatController strikethrough"),
            StockKey(key: "A", modifiers: command, priority: 1, owner: "ChatSelectText select all"),
            StockKey(key: "Z", modifiers: command, priority: 2, owner: "ChatInputView rich draft undo"),
            StockKey(key: "Z", modifiers: commandShift, priority: 2, owner: "ChatInputView rich draft redo"),
            StockKey(key: SupportKeyCombo.returnKey, modifiers: nil, priority: 2, owner: "ChatInputView rich draft send"),
            StockKey(key: "K", modifiers: command, priority: 2, owner: "ForumSidebarView"),
            StockKey(key: SupportKeyCombo.returnKey, modifiers: command, priority: 2, owner: "PeerInfoController"),
            StockKey(key: SupportKeyCombo.returnKey, modifiers: commandShift, priority: 2, owner: "ChatInputView silent send"),
            StockKey(key: SupportKeyCombo.tabKey, modifiers: nil, priority: 2, owner: "ChatController support templates"),
            StockKey(key: "Z", modifiers: command, priority: 2, owner: "AIAssistantChatContents undo"),
            StockKey(key: "Z", modifiers: commandShift, priority: 2, owner: "AIAssistantChatContents redo"),
        ]
        for digit in 0 ... 9 {
            result.append(StockKey(key: "\(digit)", modifiers: command, priority: 0, owner: "ApplicationContext folder"))
            result.append(StockKey(key: "\(digit)", modifiers: commandOption, priority: 0, owner: "ApplicationContext pinned chat"))
            result.append(StockKey(key: "\(digit)", modifiers: [.control], priority: 0, owner: "ApplicationContext account"))
        }
        return result
    }()

    private let menuKeys: [SupportKeyCombo] = [
        SupportKeyCombo(key: ",", modifiers: [.command]), SupportKeyCombo(key: "K", modifiers: [.command]),
        SupportKeyCombo(key: "W", modifiers: [.command]), SupportKeyCombo(key: "H", modifiers: [.command]),
        SupportKeyCombo(key: "H", modifiers: [.command, .alternate]), SupportKeyCombo(key: "Q", modifiers: [.command]),
        SupportKeyCombo(key: "Z", modifiers: [.command]), SupportKeyCombo(key: "Z", modifiers: [.command, .shift]),
        SupportKeyCombo(key: "F", modifiers: [.command, .shift]), SupportKeyCombo(key: "X", modifiers: [.command]),
        SupportKeyCombo(key: "C", modifiers: [.command]), SupportKeyCombo(key: "V", modifiers: [.command]),
        SupportKeyCombo(key: "V", modifiers: [.command, .shift]), SupportKeyCombo(key: "A", modifiers: [.command]),
        SupportKeyCombo(key: ";", modifiers: [.command, .shift]), SupportKeyCombo(key: ";", modifiers: [.command]),
        SupportKeyCombo(key: "F", modifiers: [.command, .control]), SupportKeyCombo(key: "M", modifiers: [.command]),
    ]

    private let allKeyNames: [String] = {
        var names: [String] = []
        for keyCode in UInt16(0) ... UInt16(130) {
            if let name = supportKeyName(keyCode: keyCode), !names.contains(name) {
                names.append(name)
            }
        }
        return names
    }()

    private let allModifiers: [SupportKeyCombo.Modifiers] = (0 ..< 16).map { SupportKeyCombo.Modifiers(rawValue: Int32($0)) }

    private func glyph(_ value: UInt32) -> String {
        return String(Character(UnicodeScalar(value)!))
    }

    private func combo(_ key: String, _ modifiers: SupportKeyCombo.Modifiers) -> SupportKeyCombo {
        return SupportKeyCombo(key: key, modifiers: modifiers)
    }

    private func peerId(_ id: Int64) -> EnginePeer.Id {
        return EnginePeer.Id(namespace: Namespaces.Peer.CloudUser, id: EnginePeer.Id.Id._internalFromInt64Value(id))
    }

    private func action(_ keyCode: UInt16, _ modifiers: NSEvent.ModifierFlags, _ scope: SupportKeyScope, shortcuts: SupportKeyShortcuts = .defaults, isRepeat: Bool = false, composerHasSelection: Bool = false) -> SupportKeyAction? {
        if case let .perform(action) = shortcuts.result(keyCode: keyCode, modifiers: modifiers, isRepeat: isRepeat, scopes: [scope], composerHasSelection: composerHasSelection) {
            return action
        }
        return nil
    }

    private func isTakenOver(_ stock: StockKey, combo: SupportKeyCombo, by action: SupportKeyAction) -> Bool {
        if action.walksChatList {
            return stock.owner == "PeersListController previous row" || stock.owner == "PeersListController next row"
        }
        if action == .closeChat {
            return stock.owner == "PeersListController escape" && combo == self.combo(SupportKeyCombo.escapeKey, [])
        }
        return false
    }

    func testEveryAcceptedCombinationBeatsTheStockHandlersAndIsNoMenuKey() {
        for action in SupportKeyAction.allCases {
            for key in self.allKeyNames {
                if action == .sendAndStay && key == SupportKeyCombo.returnKey {
                    continue
                }
                for modifiers in self.allModifiers {
                    let combo = self.combo(key, modifiers)
                    guard supportKeyComboAvoidsTyping(combo), !supportKeyComboIsReserved(combo, for: action) else {
                        continue
                    }
                    let display = combo.displayString(escape: "Esc", space: "Space")
                    for stock in self.stockHandlers where !self.isTakenOver(stock, combo: combo, by: action) {
                        if !supportKeyComboIsFormatKey(combo) {
                            XCTAssertFalse(stock.equals(combo), "\(display) for \(action) is \(stock.owner)")
                        }
                        if stock.catches(combo) {
                            XCTAssertLessThan(stock.priority, self.supportPriority, "\(display) for \(action) is caught by \(stock.owner)")
                        }
                    }
                    XCTAssertFalse(self.menuKeys.contains(combo), "\(display) for \(action) is a menu key")
                }
            }
        }
    }

    func testTheDefaultsPassTheirOwnChecksAndNeverRepeat() {
        let shortcuts = SupportKeyShortcuts.defaults
        var seen: [SupportKeyCombo] = []
        for action in SupportKeyAction.allCases {
            for combo in action.defaultCombos {
                XCTAssertEqual(shortcuts.assignment(of: combo, to: action), .unchanged)
                XCTAssertFalse(seen.contains(combo))
                seen.append(combo)
            }
            XCTAssertLessThanOrEqual(action.defaultCombos.count, SupportKeyAction.maxCombos)
        }
        XCTAssertTrue(shortcuts.isDefault)
        XCTAssertTrue(shortcuts.overrides.isEmpty)
    }

    func testTheDesktopKeysMapToTheirActions() {
        func action(_ keyCode: UInt16, _ modifiers: NSEvent.ModifierFlags, _ scope: SupportKeyScope) -> SupportKeyAction? {
            return self.action(keyCode, modifiers, scope)
        }
        XCTAssertEqual(action(SupportKeyCode.x, [.shift, .command], .supportChat), .previousOpenedChat)
        XCTAssertEqual(action(SupportKeyCode.x, [.shift, .control], .supportChat), .previousOpenedChat)
        XCTAssertEqual(action(SupportKeyCode.c, [.shift, .command], .supportChat), .nextOpenedChat)
        XCTAssertEqual(action(SupportKeyCode.c, [.shift, .control], .supportChat), .nextOpenedChat)
        XCTAssertEqual(action(SupportKeyCode.upArrow, [.shift, .option, .numericPad, .function], .mainWindow), .previousUnreadChat)
        XCTAssertEqual(action(SupportKeyCode.downArrow, [.shift, .option, .numericPad, .function], .mainWindow), .nextUnreadChat)
        XCTAssertEqual(action(SupportKeyCode.m, [.shift, .control], .chat), .muteChat)
        XCTAssertEqual(action(SupportKeyCode.l, [.shift, .control], .mainWindow), .showCurrentChat)
        XCTAssertEqual(action(SupportKeyCode.a, [.shift, .command], .mainWindow), .openAbuseBot)
        XCTAssertEqual(action(SupportKeyCode.a, [.shift, .control, .capsLock], .mainWindow), .openAbuseBot)
        XCTAssertEqual(action(SupportKeyCode.upArrow, [.option, .numericPad, .function], .mainWindow), .previousChat)
        XCTAssertEqual(action(SupportKeyCode.downArrow, [.option, .numericPad, .function], .mainWindow), .nextChat)
        XCTAssertEqual(action(SupportKeyCode.escape, [], .chat), .closeChat)
        XCTAssertEqual(action(15, [.shift, .control], .mainWindow), .reloadTemplates)
    }

    func testModifiersMustMatchExactly() {
        func action(_ keyCode: UInt16, _ modifiers: NSEvent.ModifierFlags, _ scope: SupportKeyScope) -> SupportKeyAction? {
            return self.action(keyCode, modifiers, scope)
        }
        XCTAssertEqual(action(SupportKeyCode.downArrow, [.option], .mainWindow), .nextChat)
        XCTAssertNil(action(SupportKeyCode.downArrow, [.option, .command], .mainWindow))
        XCTAssertNil(action(SupportKeyCode.escape, [.shift], .chat))
        XCTAssertNil(action(SupportKeyCode.downArrow, [.shift, .option, .command], .mainWindow))
        XCTAssertNil(action(SupportKeyCode.downArrow, [.shift, .option, .control], .mainWindow))
        XCTAssertNil(action(SupportKeyCode.m, [.shift, .command], .chat))
        XCTAssertNil(action(SupportKeyCode.l, [.shift, .command], .mainWindow))
        XCTAssertNil(action(SupportKeyCode.x, [.command], .supportChat))
        XCTAssertNil(action(SupportKeyCode.x, [.shift, .control, .command], .supportChat))
    }

    func testEachKeyWorksOnlyInItsScope() {
        let shortcuts = SupportKeyShortcuts.defaults
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.x, modifiers: [.shift, .command], isRepeat: false, scopes: [.chat], composerHasSelection: false), .pass)
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.m, modifiers: [.shift, .control], isRepeat: false, scopes: [.mainWindow], composerHasSelection: false), .pass)
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.a, modifiers: [.shift, .command], isRepeat: false, scopes: [.supportChat], composerHasSelection: false), .pass)
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.x, modifiers: [.shift, .control], isRepeat: false, scopes: [.mainWindow, .supportChat], composerHasSelection: false), .perform(.previousOpenedChat))
    }

    func testHeldKeysAreSwallowedSoTheyNeitherRepeatNorFallThrough() {
        let shortcuts = SupportKeyShortcuts.defaults
        for action in SupportKeyAction.allCases where !action.walksChatList {
            for combo in action.defaultCombos {
                let keyCode = supportKeyCodes(name: combo.key)[0]
                XCTAssertEqual(shortcuts.result(keyCode: keyCode, modifiers: supportEventModifiers(combo.modifiers), isRepeat: true, scopes: [action.scope], composerHasSelection: false), .swallow)
            }
        }
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.downArrow, modifiers: [.option, .control], isRepeat: true, scopes: [.mainWindow], composerHasSelection: false), .pass)
    }

    func testHeldChatListKeysKeepWalkingTheList() {
        let shortcuts = SupportKeyShortcuts.defaults
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.downArrow, modifiers: [.option], isRepeat: true, scopes: [.mainWindow], composerHasSelection: false), .perform(.nextChat))
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.upArrow, modifiers: [.option], isRepeat: true, scopes: [.mainWindow], composerHasSelection: false), .perform(.previousChat))
    }

    func testChatListKeysTakenFromTheListAreSwallowedInTheMainWindow() {
        let up = self.combo(SupportKeyCombo.upKey, [.alternate])
        let moved = SupportKeyShortcuts.defaults.setting([self.combo("K", [.control, .shift])], for: .previousChat)
        XCTAssertEqual(moved.unassignedChatListCombos, [up])
        XCTAssertEqual(moved.result(keyCode: SupportKeyCode.upArrow, modifiers: [.option], isRepeat: false, scopes: [.mainWindow], composerHasSelection: false), .swallow)
        XCTAssertEqual(moved.result(keyCode: SupportKeyCode.upArrow, modifiers: [.option], isRepeat: false, scopes: [.chat], composerHasSelection: false), .pass)
        XCTAssertEqual(moved.result(keyCode: 40, modifiers: [.shift, .control], isRepeat: false, scopes: [.mainWindow], composerHasSelection: false), .perform(.previousChat))
        XCTAssertTrue(moved.registrations(scopes: [.mainWindow]).contains(SupportKeyRegistration(keyCode: SupportKeyCode.upArrow, modifiers: [.option])))
        XCTAssertFalse(moved.registrations(scopes: [.chat]).contains(SupportKeyRegistration(keyCode: SupportKeyCode.upArrow, modifiers: [.option])))
        let swapped = moved.assigning(up, slot: 1, for: .nextChat)
        XCTAssertEqual(swapped.unassignedChatListCombos, [])
        XCTAssertEqual(swapped.result(keyCode: SupportKeyCode.upArrow, modifiers: [.option], isRepeat: false, scopes: [.mainWindow], composerHasSelection: false), .perform(.nextChat))
        XCTAssertEqual(SupportKeyShortcuts.defaults.unassignedChatListCombos, [])
    }

    func testEscapeClosesTheChatOnlyWhileCloseChatHasIt() {
        let defaults = SupportKeyShortcuts.defaults
        XCTAssertTrue(defaults.escapeClosesChat)
        let changed = defaults.setting([self.combo("W", [.control, .shift])], for: .closeChat)
        XCTAssertFalse(changed.escapeClosesChat)
        XCTAssertEqual(changed.result(keyCode: 13, modifiers: [.shift, .control], isRepeat: false, scopes: [.chat], composerHasSelection: false), .perform(.closeChat))
        XCTAssertFalse(changed.registrations(scopes: [.chat]).contains(where: { $0.keyCode == SupportKeyCode.escape }))
        XCTAssertTrue(changed.registrations(scopes: [.chat]).contains(SupportKeyRegistration(keyCode: 13, modifiers: [.shift, .control])))
        XCTAssertFalse(defaults.registrations(scopes: [.supportChat, .chat]).contains(where: { $0.keyCode == SupportKeyCode.escape }))
        let both = defaults.assigning(self.combo(SupportKeyCombo.escapeKey, [.control]), slot: 1, for: .closeChat)
        XCTAssertTrue(both.escapeClosesChat)
        XCTAssertTrue(both.registrations(scopes: [.chat]).contains(SupportKeyRegistration(keyCode: SupportKeyCode.escape, modifiers: [.control])))
    }

    func testCommandShiftXFormatsASelectionAndControlShiftXStillGoesBack() {
        let shortcuts = SupportKeyShortcuts.defaults
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.x, modifiers: [.shift, .command], isRepeat: false, scopes: [.supportChat], composerHasSelection: true), .pass)
        XCTAssertEqual(shortcuts.result(keyCode: SupportKeyCode.x, modifiers: [.shift, .command], isRepeat: true, scopes: [.supportChat], composerHasSelection: true), .pass)
        XCTAssertEqual(self.action(SupportKeyCode.x, [.shift, .control], .supportChat, composerHasSelection: true), .previousOpenedChat)
        XCTAssertEqual(self.action(SupportKeyCode.c, [.shift, .command], .supportChat, composerHasSelection: true), .nextOpenedChat)
    }

    func testCommandShiftXYieldsToASelectionWhateverItIsAssignedTo() {
        let shortcuts = SupportKeyShortcuts.defaults.moving(self.combo("X", [.command, .shift]), from: .previousOpenedChat, toSlot: 1, of: .muteChat)
        XCTAssertEqual(self.action(SupportKeyCode.x, [.shift, .command], .chat, shortcuts: shortcuts), .muteChat)
        XCTAssertNil(self.action(SupportKeyCode.x, [.shift, .command], .chat, shortcuts: shortcuts, composerHasSelection: true))
        XCTAssertNil(self.action(SupportKeyCode.x, [.shift, .command], .supportChat, shortcuts: shortcuts))
    }

    func testReloadTemplatesHasAMenuKeyEquivalentForItsFirstCombination() {
        let defaults = SupportKeyShortcuts.defaults
        XCTAssertEqual(defaults.result(keyCode: SupportKeyCode.f5, modifiers: [.function], isRepeat: false, scopes: [.mainWindow], composerHasSelection: false), .perform(.reloadTemplates))
        XCTAssertEqual(defaults.reloadTemplatesMenuKeyEquivalent?.key.unicodeScalars.map(\.value), [UInt32(NSF5FunctionKey)])
        XCTAssertEqual(defaults.reloadTemplatesMenuKeyEquivalent?.modifiers, [])
        XCTAssertEqual(defaults.result(keyCode: 15, modifiers: [.control, .shift], isRepeat: false, scopes: [.mainWindow], composerHasSelection: false), .perform(.reloadTemplates))
        XCTAssertEqual(defaults.result(keyCode: 15, modifiers: [.control, .shift], isRepeat: false, scopes: [.chat], composerHasSelection: false), .pass)
        let changed = defaults.setting([self.combo("R", [.control, .shift]), self.combo("F9", [])], for: .reloadTemplates)
        XCTAssertEqual(changed.reloadTemplatesMenuKeyEquivalent?.key, "r")
        XCTAssertEqual(changed.reloadTemplatesMenuKeyEquivalent?.modifiers, [.control, .shift])
        XCTAssertEqual(changed.result(keyCode: 101, modifiers: [.function], isRepeat: false, scopes: [.mainWindow], composerHasSelection: false), .perform(.reloadTemplates))
        XCTAssertNil(defaults.setting([], for: .reloadTemplates).reloadTemplatesMenuKeyEquivalent)
        XCTAssertEqual(supportMenuKeyEquivalent(self.combo("F12", []))?.key.unicodeScalars.map(\.value), [UInt32(NSF12FunctionKey)])
        XCTAssertEqual(supportMenuKeyEquivalent(self.combo(SupportKeyCombo.upKey, [.control]))?.key.unicodeScalars.map(\.value), [UInt32(NSUpArrowFunctionKey)])
        XCTAssertEqual(supportMenuKeyEquivalent(self.combo(SupportKeyCombo.escapeKey, [.command]))?.key.unicodeScalars.map(\.value), [27])
    }

    func testDisplayUsesTheAppleModifierOrderAndTwoSpaces() {
        let control = self.glyph(0x2303)
        let option = self.glyph(0x2325)
        let shift = self.glyph(0x21E7)
        let command = self.glyph(0x2318)
        let shortcuts = SupportKeyShortcuts.defaults
        func display(_ action: SupportKeyAction) -> String? {
            return shortcuts.display(action, escape: "Esc", space: "Space")
        }
        XCTAssertEqual(display(.previousOpenedChat), shift + command + "X  " + control + shift + "X")
        XCTAssertEqual(display(.nextOpenedChat), shift + command + "C  " + control + shift + "C")
        XCTAssertEqual(display(.previousUnreadChat), option + shift + self.glyph(0x2191))
        XCTAssertEqual(display(.nextUnreadChat), option + shift + self.glyph(0x2193))
        XCTAssertEqual(display(.muteChat), control + shift + "M")
        XCTAssertEqual(display(.showCurrentChat), control + shift + "L")
        XCTAssertEqual(display(.openAbuseBot), shift + command + "A  " + control + shift + "A")
        XCTAssertEqual(display(.reloadTemplates), "F5  " + control + shift + "R")
        XCTAssertEqual(display(.previousChat), option + self.glyph(0x2191))
        XCTAssertEqual(display(.nextChat), option + self.glyph(0x2193))
        XCTAssertEqual(display(.closeChat), "Esc")
        XCTAssertEqual(display(.sendAndStay), control + shift + self.glyph(0x21A9))
        XCTAssertNil(shortcuts.setting([], for: .muteChat).display(.muteChat, escape: "Esc", space: "Space"))
        XCTAssertEqual(shortcuts.setting([self.combo(SupportKeyCombo.escapeKey, [.control]), self.combo(" ", [.control, .alternate, .shift])], for: .muteChat).display(.muteChat, escape: "Esc", space: "Space"), control + "Esc  " + control + option + shift + "Space")
    }

    func testOverridesKeepOnlyChangedActionsInTheIOSShape() throws {
        let changed = SupportKeyShortcuts.defaults.setting([self.combo("M", [.control, .alternate])], for: .muteChat)
        XCTAssertFalse(changed.isDefault)
        XCTAssertEqual(changed.overrides.count, 1)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let json = String(data: try encoder.encode(changed.overrides), encoding: .utf8)
        XCTAssertEqual(json, "[{\"action\":\"muteChat\",\"combos\":[{\"k\":\"M\",\"m\":6}]}]")
        let restored = changed.setting(SupportKeyAction.muteChat.defaultCombos, for: .muteChat)
        XCTAssertTrue(restored.isDefault)
        XCTAssertTrue(restored.overrides.isEmpty)
        let none = SupportKeyShortcuts.defaults.setting([], for: .previousUnreadChat)
        XCTAssertEqual(none.combos(.previousUnreadChat), [])
        XCTAssertEqual(none.overrides.first?.action, "previousUnreadChat")
    }

    func testUnknownActionsAreIgnoredAndResetRestoresTheDefaults() {
        var foreign = SupportShortcutOverride(action: .previousChat, combos: [self.combo("P", [.control])])
        foreign.action = "pinChat"
        let shortcuts = SupportKeyShortcuts(overrides: [foreign])
        XCTAssertTrue(shortcuts.isDefault)
        XCTAssertNil(shortcuts.action(for: self.combo("P", [.control])))
        let changed = shortcuts.removing(slot: 0, from: .muteChat)
        XCTAssertEqual(changed.overrides.count, 2)
        XCTAssertFalse(changed.isDefault)
        XCTAssertTrue(SupportKeyShortcuts.defaults.isDefault)
        XCTAssertEqual(SupportKeyShortcuts.defaults.combos(.muteChat), SupportKeyAction.muteChat.defaultCombos)
    }

    func testSlotsAssignReplaceAppendAndMoveUp() {
        let shortcuts = SupportKeyShortcuts.defaults
        let replaced = shortcuts.assigning(self.combo("B", [.control, .shift]), slot: 1, for: .openAbuseBot)
        XCTAssertEqual(replaced.combos(.openAbuseBot), [self.combo("A", [.command, .shift]), self.combo("B", [.control, .shift])])
        let appended = shortcuts.assigning(self.combo("N", [.control, .shift]), slot: 1, for: .muteChat)
        XCTAssertEqual(appended.combos(.muteChat), [self.combo("M", [.control, .shift]), self.combo("N", [.control, .shift])])
        let removedFirst = appended.removing(slot: 0, from: .muteChat)
        XCTAssertEqual(removedFirst.combos(.muteChat), [self.combo("N", [.control, .shift])])
        let removedAll = removedFirst.removing(slot: 0, from: .muteChat)
        XCTAssertEqual(removedAll.combos(.muteChat), [])
        let filled = removedAll.assigning(self.combo("M", [.control, .shift]), slot: 1, for: .muteChat)
        XCTAssertEqual(filled.combos(.muteChat), [self.combo("M", [.control, .shift])])
        XCTAssertTrue(filled.isDefault)
    }

    func testTheTypingGuardNeedsControlOptionOrCommand() {
        let shortcuts = SupportKeyShortcuts.defaults
        XCTAssertEqual(shortcuts.assignment(of: self.combo("G", []), to: .muteChat), .needsModifier)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("G", [.shift]), to: .muteChat), .needsModifier)
        XCTAssertEqual(shortcuts.assignment(of: self.combo(" ", [.shift]), to: .muteChat), .needsModifier)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("G", [.alternate]), to: .muteChat), .assignable)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("G", [.control]), to: .muteChat), .assignable)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("G", [.command, .alternate]), to: .muteChat), .assignable)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("F6", []), to: .muteChat), .assignable)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("F6", [.shift]), to: .muteChat), .assignable)
        XCTAssertEqual(shortcuts.assignment(of: self.combo(SupportKeyCombo.escapeKey, [.shift]), to: .muteChat), .assignable)
    }

    func testKeysTheAppOrMacOSUsesAreRefused() {
        let shortcuts = SupportKeyShortcuts.defaults
        let reserved: [SupportKeyCombo] = [
            self.combo("M", [.command, .shift]), self.combo("M", [.command, .control, .shift]), self.combo("L", [.command, .shift]),
            self.combo("L", [.command, .alternate]), self.combo("F", [.command, .shift]), self.combo("B", [.command]),
            self.combo("K", [.command, .shift]), self.combo("I", [.command, .control, .shift]), self.combo("Z", [.command, .alternate]),
            self.combo(SupportKeyCombo.tabKey, [.control]), self.combo(SupportKeyCombo.tabKey, [.command, .alternate]),
            self.combo(SupportKeyCombo.escapeKey, []), self.combo(SupportKeyCombo.upKey, [.alternate]),
            self.combo(SupportKeyCombo.upKey, [.command]), self.combo("Left", [.alternate, .shift]), self.combo("3", [.control]),
            self.combo("3", [.command]), self.combo("3", [.command, .alternate]), self.combo(" ", [.command]),
            self.combo("Right", [.control]), self.combo("4", [.command, .shift]), self.combo("F", [.command, .control]),
        ]
        for combo in reserved {
            XCTAssertEqual(shortcuts.assignment(of: combo, to: .showCurrentChat), .reservedByApp, combo.displayString(escape: "Esc", space: "Space"))
        }
        XCTAssertEqual(shortcuts.assignment(of: self.combo(SupportKeyCombo.returnKey, [.control, .alternate]), to: .muteChat), .reservedByApp)
        XCTAssertEqual(shortcuts.assignment(of: self.combo(SupportKeyCombo.returnKey, [.control, .alternate]), to: .sendAndStay), .assignable)
        XCTAssertEqual(shortcuts.assignment(of: self.combo(SupportKeyCombo.returnKey, [.command]), to: .sendAndStay), .reservedByApp)
        XCTAssertEqual(shortcuts.assignment(of: self.combo(SupportKeyCombo.returnKey, [.alternate]), to: .sendAndStay), .reservedByApp)
        XCTAssertEqual(shortcuts.assignment(of: self.combo(SupportKeyCombo.returnKey, [.command, .shift]), to: .sendAndStay), .reservedByApp)
    }

    func testOnlyTheChatListAndCloseActionsTakeTheirStockKeys() {
        let shortcuts = SupportKeyShortcuts.defaults
        let up = self.combo(SupportKeyCombo.upKey, [.alternate])
        let down = self.combo(SupportKeyCombo.downKey, [.alternate])
        let escape = self.combo(SupportKeyCombo.escapeKey, [])
        XCTAssertEqual(shortcuts.assignment(of: up, to: .previousChat), .unchanged)
        XCTAssertEqual(shortcuts.assignment(of: down, to: .previousChat), .usedBy(.nextChat))
        XCTAssertEqual(shortcuts.assignment(of: escape, to: .closeChat), .unchanged)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("Left", [.alternate]), to: .previousChat), .reservedByApp)
        for action in SupportKeyAction.allCases where !action.walksChatList {
            XCTAssertEqual(shortcuts.assignment(of: up, to: action), .reservedByApp, action.rawValue)
        }
        for action in SupportKeyAction.allCases where action != .closeChat {
            XCTAssertEqual(shortcuts.assignment(of: escape, to: action), .reservedByApp, action.rawValue)
        }
    }

    func testAComboUsedByAnotherActionOffersAMoveThatTakesItAway() {
        let shortcuts = SupportKeyShortcuts.defaults
        let mute = self.combo("M", [.control, .shift])
        XCTAssertEqual(shortcuts.assignment(of: mute, to: .showCurrentChat), .usedBy(.muteChat))
        XCTAssertEqual(shortcuts.assignment(of: self.combo("X", [.control, .shift]), to: .reloadTemplates), .usedBy(.previousOpenedChat))
        let moved = shortcuts.moving(mute, from: .muteChat, toSlot: 1, of: .showCurrentChat)
        XCTAssertEqual(moved.combos(.muteChat), [])
        XCTAssertEqual(moved.combos(.showCurrentChat), [self.combo("L", [.control, .shift]), mute])
        XCTAssertEqual(moved.action(for: mute), .showCurrentChat)
        let swapped = shortcuts.moving(self.combo("A", [.command, .shift]), from: .openAbuseBot, toSlot: 0, of: .muteChat)
        XCTAssertEqual(swapped.combos(.openAbuseBot), [self.combo("A", [.control, .shift])])
        XCTAssertEqual(swapped.combos(.muteChat), [self.combo("A", [.command, .shift])])
    }

    func testRecordingAComboTheActionAlreadyHasDoesNothing() {
        let shortcuts = SupportKeyShortcuts.defaults
        XCTAssertEqual(shortcuts.assignment(of: self.combo("X", [.control, .shift]), to: .previousOpenedChat), .unchanged)
        XCTAssertEqual(shortcuts.assignment(of: self.combo("X", [.command, .shift]), to: .previousOpenedChat), .unchanged)
    }

    func testChangedKeysDispatchAndTheOldOnesStop() {
        let shortcuts = SupportKeyShortcuts.defaults.setting([self.combo("G", [.control, .alternate])], for: .muteChat)
        XCTAssertEqual(self.action(5, [.control, .option], .chat, shortcuts: shortcuts), .muteChat)
        XCTAssertNil(self.action(SupportKeyCode.m, [.shift, .control], .chat, shortcuts: shortcuts))
        let digits = SupportKeyShortcuts.defaults.setting([self.combo("1", [.control, .alternate])], for: .openAbuseBot)
        XCTAssertEqual(self.action(18, [.control, .option], .mainWindow, shortcuts: digits), .openAbuseBot)
        XCTAssertEqual(self.action(83, [.control, .option, .numericPad], .mainWindow, shortcuts: digits), .openAbuseBot)
    }

    func testKeysAreNamedByPhysicalKey() {
        XCTAssertEqual(supportKeyCombo(keyCode: 0, modifiers: [.command, .capsLock]), self.combo("A", [.command]))
        XCTAssertEqual(supportKeyCombo(keyCode: 83, modifiers: [.numericPad]), self.combo("1", []))
        XCTAssertEqual(supportKeyCombo(keyCode: SupportKeyCode.keypadEnter, modifiers: [.control]), self.combo(SupportKeyCombo.returnKey, [.control]))
        XCTAssertEqual(supportKeyCombo(keyCode: SupportKeyCode.f5, modifiers: [.function]), self.combo("F5", []))
        XCTAssertEqual(supportKeyCombo(keyCode: 123, modifiers: [.option, .function, .numericPad]), self.combo("Left", [.alternate]))
        XCTAssertEqual(supportKeyCombo(keyCode: 42, modifiers: [.control]), self.combo("\\", [.control]))
        XCTAssertNil(supportKeyCombo(keyCode: 117, modifiers: [.control]))
        XCTAssertNil(supportKeyCombo(keyCode: 56, modifiers: [.shift]))
        XCTAssertTrue(self.combo("F11", []).isFunctionKey)
    }

    func testRegistrationsCoverTheirScopesWithoutReturn() {
        let shortcuts = SupportKeyShortcuts.defaults.setting([self.combo("1", [.control, .alternate])], for: .muteChat)
        let chat = shortcuts.registrations(scopes: [.supportChat, .chat])
        XCTAssertTrue(chat.contains(SupportKeyRegistration(keyCode: SupportKeyCode.x, modifiers: [.shift, .command])))
        XCTAssertTrue(chat.contains(SupportKeyRegistration(keyCode: SupportKeyCode.c, modifiers: [.shift, .control])))
        XCTAssertTrue(chat.contains(SupportKeyRegistration(keyCode: 18, modifiers: [.control, .option])))
        XCTAssertTrue(chat.contains(SupportKeyRegistration(keyCode: 83, modifiers: [.control, .option])))
        XCTAssertFalse(chat.contains(where: { $0.keyCode == SupportKeyCode.m }))
        XCTAssertFalse(chat.contains(where: { $0.keyCode == SupportKeyCode.returnKey || $0.keyCode == SupportKeyCode.keypadEnter }))
        XCTAssertFalse(chat.contains(where: { $0.keyCode == SupportKeyCode.f5 }))
        let list = SupportKeyShortcuts.defaults.registrations(scopes: [.mainWindow, .supportChat])
        XCTAssertTrue(list.contains(SupportKeyRegistration(keyCode: SupportKeyCode.f5, modifiers: [])))
        XCTAssertTrue(list.contains(SupportKeyRegistration(keyCode: SupportKeyCode.upArrow, modifiers: [.shift, .option])))
        XCTAssertTrue(list.contains(SupportKeyRegistration(keyCode: SupportKeyCode.l, modifiers: [.shift, .control])))
        XCTAssertFalse(list.contains(where: { $0.keyCode == SupportKeyCode.m }))
        let sendAndStay = SupportKeyShortcuts.defaults.setting([self.combo("S", [.control, .alternate])], for: .sendAndStay)
        XCTAssertTrue(sendAndStay.registrations(scopes: [.chat]).contains(SupportKeyRegistration(keyCode: 1, modifiers: [.control, .option])))
    }

    private final class History {
        var peerIds: [EnginePeer.Id]
        var position: Int

        init(peerIds: [EnginePeer.Id], position: Int) {
            self.peerIds = peerIds
            self.position = position
        }

        func target(_ steps: Int) -> EnginePeer.Id? {
            let position = self.position + steps
            return position >= 0 && position < self.peerIds.count ? self.peerIds[position] : nil
        }

        func steps(_ steps: Int, from peerId: EnginePeer.Id) -> Int {
            if self.target(0) == peerId {
                return steps
            }
            return steps < 0 ? 0 : 1
        }
    }

    private func navigator(_ history: History, peers: [EnginePeer.Id: EnginePeer]) -> SupportChatHistoryNavigator {
        return SupportChatHistoryNavigator(target: { history.target($0) }, move: { steps in
            if history.target(steps) != nil {
                history.position += steps
            }
        }, steps: { history.steps($0, from: $1) }, peer: { peerId in
            return .single(peers[peerId])
        })
    }

    private func user(_ id: Int64) -> EnginePeer {
        return EnginePeer(TelegramUser(id: self.peerId(id), accessHash: nil, firstName: "U", lastName: nil, username: nil, phone: nil, photo: [], botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: nil, usernames: [], storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil, profileBackgroundEmojiId: nil, subscriberCount: nil, verificationIconFileId: nil))
    }

    private func spin() {
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
    }

    func testBackMovesBeforeSwitchingSoTheNextChatFindsItselfCurrent() {
        let history = History(peerIds: [self.peerId(1), self.peerId(2), self.peerId(3)], position: 2)
        let navigator = self.navigator(history, peers: [self.peerId(2): self.user(2)])
        var opened: [EnginePeer.Id] = []
        var positionAtSwitch: Int?
        navigator.go(steps: -1, from: self.peerId(3), switchTo: { peer in
            opened.append(peer.id)
            positionAtSwitch = history.position
            return true
        })
        self.spin()
        XCTAssertEqual(opened, [self.peerId(2)])
        XCTAssertEqual(positionAtSwitch, 1)
        XCTAssertEqual(history.position, 1)
    }

    func testAFailedSwitchUndoesTheMove() {
        let history = History(peerIds: [self.peerId(1), self.peerId(2)], position: 0)
        let navigator = self.navigator(history, peers: [self.peerId(2): self.user(2)])
        navigator.go(steps: 1, from: self.peerId(1), switchTo: { _ in false })
        self.spin()
        XCTAssertEqual(history.position, 0)
    }

    func testNothingHappensAtEitherEnd() {
        let history = History(peerIds: [self.peerId(1), self.peerId(2)], position: 1)
        let navigator = self.navigator(history, peers: [self.peerId(1): self.user(1), self.peerId(2): self.user(2)])
        var switched = false
        navigator.go(steps: 1, from: self.peerId(2), switchTo: { _ in
            switched = true
            return true
        })
        self.spin()
        XCTAssertFalse(switched)
        XCTAssertEqual(history.position, 1)
    }

    func testAPeerThatCannotBeLoadedDoesNotMove() {
        let history = History(peerIds: [self.peerId(1), self.peerId(2)], position: 1)
        let navigator = self.navigator(history, peers: [:])
        var switched = false
        navigator.go(steps: -1, from: self.peerId(2), switchTo: { _ in
            switched = true
            return true
        })
        self.spin()
        XCTAssertFalse(switched)
        XCTAssertEqual(history.position, 1)
    }

    func testAHistoryThatChangedWhileLoadingIsLeftAlone() {
        let history = History(peerIds: [self.peerId(1), self.peerId(2), self.peerId(3)], position: 2)
        let pending = Promise<EnginePeer?>()
        let navigator = SupportChatHistoryNavigator(target: { history.target($0) }, move: { history.position += $0 }, peer: { _ in pending.get() })
        var switched = false
        navigator.go(steps: -1, from: self.peerId(3), switchTo: { _ in
            switched = true
            return true
        })
        history.position = 0
        pending.set(.single(self.user(2)))
        self.spin()
        XCTAssertFalse(switched)
        XCTAssertEqual(history.position, 0)
    }

    func testFromAChatOutsideTheHistoryBackOpensTheLatestRepliedChat() {
        let history = History(peerIds: [self.peerId(1), self.peerId(2)], position: 1)
        let navigator = self.navigator(history, peers: [self.peerId(2): self.user(2)])
        var opened: [EnginePeer.Id] = []
        navigator.go(steps: -1, from: self.peerId(9), switchTo: { peer in
            opened.append(peer.id)
            return true
        })
        self.spin()
        XCTAssertEqual(opened, [self.peerId(2)])
        XCTAssertEqual(history.position, 1)
    }

    func testFromAChatOutsideTheHistoryForwardOpensTheChatAfterTheCurrentOne() {
        let history = History(peerIds: [self.peerId(1), self.peerId(2), self.peerId(3)], position: 1)
        let navigator = self.navigator(history, peers: [self.peerId(3): self.user(3)])
        var opened: [EnginePeer.Id] = []
        navigator.go(steps: 1, from: self.peerId(9), switchTo: { peer in
            opened.append(peer.id)
            return true
        })
        self.spin()
        XCTAssertEqual(opened, [self.peerId(3)])
        XCTAssertEqual(history.position, 2)
    }

    func testWithNoChatOpenBackOpensTheCurrentEntryAndForwardTheNextOne() {
        XCTAssertEqual(supportChatHistoryStepsWithNoChatOpen(-1), 0)
        XCTAssertEqual(supportChatHistoryStepsWithNoChatOpen(1), 1)
        let history = History(peerIds: [self.peerId(1), self.peerId(2)], position: 0)
        let navigator = self.navigator(history, peers: [self.peerId(1): self.user(1), self.peerId(2): self.user(2)])
        var opened: [EnginePeer.Id] = []
        navigator.go(steps: -1, from: nil, switchTo: { peer in
            opened.append(peer.id)
            return true
        })
        self.spin()
        navigator.go(steps: 1, from: nil, switchTo: { peer in
            opened.append(peer.id)
            return true
        })
        self.spin()
        XCTAssertEqual(opened, [self.peerId(1), self.peerId(2)])
        XCTAssertEqual(history.position, 1)
    }

    func testAReplyIsANewPendingMessageAfterTheFirstView() {
        var detector = SupportReplyDetector()
        XCTAssertFalse(detector.update(pendingOutgoingIds: [5]))
        XCTAssertFalse(detector.update(pendingOutgoingIds: [5]))
        XCTAssertFalse(detector.update(pendingOutgoingIds: []))
        XCTAssertTrue(detector.update(pendingOutgoingIds: [6]))
        XCTAssertFalse(detector.update(pendingOutgoingIds: [6]))
        XCTAssertFalse(detector.update(pendingOutgoingIds: [5, 6]))
        XCTAssertTrue(detector.update(pendingOutgoingIds: [6, 7, 8]))
    }

    func testFunctionKeysAreRegisteredForTheMonitor() {
        let defaults = SupportKeyShortcuts.defaults.registrations(scopes: [.mainWindow, .supportChat])
        XCTAssertEqual(defaults.filter(\.isFunctionKey), [SupportKeyRegistration(keyCode: SupportKeyCode.f5, modifiers: [])])
        let changed = SupportKeyShortcuts.defaults.setting([self.combo("F6", [.shift])], for: .previousOpenedChat)
        let chat = changed.registrations(scopes: [.supportChat, .chat])
        XCTAssertEqual(chat.filter(\.isFunctionKey), [SupportKeyRegistration(keyCode: 97, modifiers: [.shift])])
        XCTAssertFalse(chat.contains(where: { $0.keyCode == SupportKeyCode.x }))
        XCTAssertEqual(changed.result(keyCode: 97, modifiers: [.shift, .function], isRepeat: false, scopes: [.supportChat], composerHasSelection: false), .perform(.previousOpenedChat))
        XCTAssertFalse(SupportKeyRegistration(keyCode: SupportKeyCode.x, modifiers: []).isFunctionKey)
    }

    func testComboFieldsNameSpecialKeysForTheDocuments() {
        let returnKey = SupportKeyComboFields(self.combo(SupportKeyCombo.returnKey, [.control, .shift]))
        XCTAssertEqual(returnKey.key, "return")
        XCTAssertTrue(returnKey.control)
        XCTAssertTrue(returnKey.shift)
        XCTAssertFalse(returnKey.option)
        XCTAssertFalse(returnKey.command)
        XCTAssertEqual(SupportKeyComboFields(self.combo(SupportKeyCombo.tabKey, [])).key, "tab")
        XCTAssertEqual(SupportKeyComboFields(self.combo(SupportKeyCombo.escapeKey, [])).key, "escape")
        XCTAssertEqual(SupportKeyComboFields(self.combo(SupportKeyCombo.upKey, [])).key, "up")
        XCTAssertEqual(SupportKeyComboFields(self.combo(SupportKeyCombo.downKey, [])).key, "down")
        XCTAssertEqual(SupportKeyComboFields(self.combo("Left", [])).key, "left")
        XCTAssertEqual(SupportKeyComboFields(self.combo("Right", [])).key, "right")
        XCTAssertEqual(SupportKeyComboFields(self.combo(" ", [])).key, "space")
        let letter = SupportKeyComboFields(self.combo("A", [.alternate, .command]))
        XCTAssertEqual(letter.key, "A")
        XCTAssertTrue(letter.option)
        XCTAssertTrue(letter.command)
        XCTAssertEqual(SupportKeyComboFields(self.combo("F5", [])).key, "F5")
    }

    func testTheRecorderCancelsOnEscapeAndSkipsRepeatsAndUnnamedKeys() {
        XCTAssertEqual(supportKeyRecording(keyCode: SupportKeyCode.escape, modifiers: [], isRepeat: false), .cancel)
        XCTAssertEqual(supportKeyRecording(keyCode: SupportKeyCode.escape, modifiers: [.capsLock], isRepeat: true), .cancel)
        XCTAssertEqual(supportKeyRecording(keyCode: SupportKeyCode.escape, modifiers: [.control], isRepeat: false), .combo(self.combo(SupportKeyCombo.escapeKey, [.control])))
        XCTAssertEqual(supportKeyRecording(keyCode: SupportKeyCode.m, modifiers: [.control, .shift], isRepeat: true), .ignore)
        XCTAssertEqual(supportKeyRecording(keyCode: 117, modifiers: [.control], isRepeat: false), .ignore)
        XCTAssertEqual(supportKeyRecording(keyCode: SupportKeyCode.m, modifiers: [.control, .option], isRepeat: false), .combo(self.combo("M", [.control, .alternate])))
        XCTAssertEqual(supportKeyRecording(keyCode: SupportKeyCode.f5, modifiers: [.function], isRepeat: false), .combo(self.combo("F5", [])))
    }

    func testTypingStartsASearchOnlyWithPrintableKeys() {
        XCTAssertEqual(supportTypeToSearchText(characters: "a", modifiers: []), "a")
        XCTAssertEqual(supportTypeToSearchText(characters: "A", modifiers: [.shift]), "A")
        XCTAssertEqual(supportTypeToSearchText(characters: "#", modifiers: [.shift]), "#")
        XCTAssertEqual(supportTypeToSearchText(characters: "\u{0634}", modifiers: []), "\u{0634}")
        XCTAssertEqual(supportTypeToSearchText(characters: "a", modifiers: [.capsLock, .numericPad]), "a")
        XCTAssertNil(supportTypeToSearchText(characters: "a", modifiers: [.command]))
        XCTAssertNil(supportTypeToSearchText(characters: "a", modifiers: [.control]))
        XCTAssertNil(supportTypeToSearchText(characters: "\u{00E5}", modifiers: [.option]))
        XCTAssertNil(supportTypeToSearchText(characters: " ", modifiers: []))
        XCTAssertNil(supportTypeToSearchText(characters: "\r", modifiers: []))
        XCTAssertNil(supportTypeToSearchText(characters: "\u{1b}", modifiers: []))
        XCTAssertNil(supportTypeToSearchText(characters: String(Character(UnicodeScalar(UInt16(NSUpArrowFunctionKey))!)), modifiers: []))
        XCTAssertNil(supportTypeToSearchText(characters: "ab", modifiers: []))
        XCTAssertNil(supportTypeToSearchText(characters: nil, modifiers: []))
    }
}
