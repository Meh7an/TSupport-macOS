// Legacy behaviour (ShortcutListController and SupportShortcutEditController, InputDataController on feature/support-mode), each asserted below:
// 1. A normal account has no SUPPORT or FIXED section; a support account lists the twelve actions with their keys, two keys apart, None without keys (support section).
// 2. Reset to Defaults is disabled while every action has its default keys; otherwise it asks first and resets only when confirmed (reset).
// 3. FIXED lists the stock keys read-only: open templates and done, with the strikethrough note; chat in list and close chat are support actions now (fixed section).
// 4. A support row reads its title, then its keys spoken, as a button (accessibility).
// 5. Clicking an action opens its modal with that action (open modal).
// 6. The modal shows First Key and Second Key with their keys or Not Set, titled by the action; analytics settings.shortcuts.support_action (modal slots).
// 7. Clicking a key starts recording that slot: its value says to press keys and the footer explains; Escape's reply cancels (recording).
// 8. A combination that needs a modifier or that the app uses is refused with a notice naming the keys (refusals).
// 9. A combination another action uses asks to move it and moves only when confirmed (move).
// 10. While a filled slot records, Remove removes it; an empty slot shows no Remove (remove).
// 11. Done stops recording and closes; disappearing stops recording (close).
import XCTest
@testable import LoomCore
import LoomCompiler
import LoomTelegram

final class SupportShortcutsFlowTests: XCTestCase {
    private var calls: [String] = []
    private var update: ((Value) -> Void)?

    private static func glyph(_ value: UInt32) -> String {
        return UnicodeScalar(value).map { String(Character($0)) } ?? ""
    }

    private static let control = glyph(0x2303)
    private static let option = glyph(0x2325)
    private static let shift = glyph(0x21E7)
    private static let command = glyph(0x2318)

    private static func combo(_ key: String, control: Bool = false, option: Bool = false, shift: Bool = false, command: Bool = false) -> Value {
        return .record(["key": .string(key), "control": .bool(control), "option": .bool(option), "shift": .bool(shift), "command": .bool(command)])
    }

    private static let defaultCombos: [(String, [Value])] = [
        ("previousChat", [combo("up", option: true)]),
        ("nextChat", [combo("down", option: true)]),
        ("previousOpenedChat", [combo("X", shift: true, command: true), combo("X", control: true, shift: true)]),
        ("nextOpenedChat", [combo("C", shift: true, command: true), combo("C", control: true, shift: true)]),
        ("previousUnreadChat", [combo("up", option: true, shift: true)]),
        ("nextUnreadChat", [combo("down", option: true, shift: true)]),
        ("muteChat", [combo("M", control: true, shift: true)]),
        ("closeChat", [combo("escape")]),
        ("showCurrentChat", [combo("L", control: true, shift: true)]),
        ("openAbuseBot", [combo("A", shift: true, command: true), combo("A", control: true, shift: true)]),
        ("reloadTemplates", [combo("F5"), combo("R", control: true, shift: true)]),
        ("sendAndStay", [combo("return", control: true, shift: true)]),
    ]

    private static func shortcuts(isDefault: Bool = true, overriding: [String: [Value]] = [:]) -> Value {
        return .record([
            "isDefault": .bool(isDefault),
            "actions": .list(defaultCombos.map { .record(["id": .string($0.0), "combos": .list(overriding[$0.0] ?? $0.1)]) }),
        ])
    }

    private func source(_ path: String) throws -> String {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private func makeRuntime(_ path: String, shortcuts: Value?, state: [String: Value] = [:]) throws -> (Document, LoomRuntime) {
        let libraries = LoomTelegramLibraries.registry()
        libraries.implementSource("supportShortcuts.list") { [unowned self] _, _, update in
            self.update = update
            update(shortcuts ?? .null)
            return {}
        }
        libraries.implementAction("supportShortcuts.reset") { [unowned self] _, _ in self.calls.append("reset") }
        libraries.implementAction("supportShortcuts.record") { [unowned self] args, _ in self.calls.append("record:" + args[0].text + ":" + args[1].text) }
        libraries.implementAction("supportShortcuts.stopRecording") { [unowned self] _, _ in self.calls.append("stop") }
        libraries.implementAction("supportShortcuts.move") { [unowned self] args, _ in self.calls.append("move:" + args[0].text + ":" + args[1].text) }
        libraries.implementAction("supportShortcuts.remove") { [unowned self] args, _ in self.calls.append("remove:" + args[0].text + ":" + args[1].text) }
        libraries.implementAction("ui.confirm") { [unowned self] args, _ in self.calls.append("confirm:" + args[0].text + ":" + args[2].text) }
        libraries.implementAction("ui.info") { [unowned self] args, _ in self.calls.append("info:" + args[0].text) }
        libraries.implementAction("ui.done") { [unowned self] _, _ in self.calls.append("done") }
        libraries.implementAction("ui.open") { [unowned self] args, _ in
            guard args.count > 2, case let .record(state) = args[1] else { return }
            self.calls.append("open:" + args[0].text + ":" + (state["action"]?.text ?? "") + ":" + args[2].text)
        }
        let document = try Document(data: LoomCompiler.compile(try source(path), prelude: LoomPrelude.telegram, libraries: libraries, trust: .app).encoded())
        let runtime = LoomRuntime(document: document, libraries: libraries, trust: .app)
        for (key, value) in state {
            runtime.set(key, value)
        }
        runtime.activateSources()
        _ = runtime.flush()
        return (document, runtime)
    }

    private func settings(_ shortcuts: Value?) throws -> LoomRuntime {
        return try makeRuntime("SettingsUI/Sources/SettingsUI/Loom/settings.shortcuts.loom", shortcuts: shortcuts).1
    }

    private func modal(_ action: String, _ shortcuts: Value = shortcuts()) throws -> LoomRuntime {
        let (document, runtime) = try makeRuntime("SupportUI/Sources/SupportUI/Loom/support.shortcut.loom", shortcuts: shortcuts, state: ["action": .string(action)])
        XCTAssertEqual(document.title, "Support.Shortcuts.EditTitle")
        XCTAssertEqual(document.meta["analytics"], .string("settings.shortcuts.support_action"))
        XCTAssertEqual(document.meta["presentation"], .string("modal"))
        return runtime
    }

    private func find(_ runtime: LoomRuntime, _ id: String) -> Element? {
        var found: Element?
        func visit(_ element: Element) {
            if found == nil {
                if element.style.id == id {
                    found = element
                } else {
                    element.children.forEach(visit)
                }
            }
        }
        visit(runtime.root)
        return found
    }

    private func texts(_ element: Element) -> [String] {
        var result: [String] = []
        func visit(_ element: Element) {
            if element.kind == .text {
                result.append(element.style.text)
            }
            element.children.forEach(visit)
        }
        visit(element)
        return result
    }

    private func tap(_ runtime: LoomRuntime, _ id: String) throws {
        let element = try XCTUnwrap(find(runtime, id), id)
        runtime.perform(action: try XCTUnwrap(element.style.onTap), on: element)
        _ = runtime.flush()
    }

    private func recorded(_ runtime: LoomRuntime, _ result: String, other: String = "", key: String = "", control: Bool = false, option: Bool = false, shift: Bool = false, command: Bool = false) {
        XCTAssertTrue(runtime.handle("recorded", [.string(result), .string(other), .string(key), .bool(control), .bool(option), .bool(shift), .bool(command)]))
        _ = runtime.flush()
    }

    func testNormalAccountHasNoSupportSection() throws {
        let runtime = try settings(nil)
        XCTAssertNil(find(runtime, "support.muteChat"))
        XCTAssertNil(find(runtime, "support_reset"))
        XCTAssertNil(find(runtime, "support_chat_in_list"))
        XCTAssertNotNil(find(runtime, "chat_open_info"))
    }

    func testSupportSectionListsTheTwelveActionsWithTheirKeys() throws {
        let runtime = try settings(Self.shortcuts(isDefault: false, overriding: ["muteChat": []]))
        let all = texts(runtime.root)
        XCTAssertTrue(all.contains("Support.Shortcuts.Header"))
        for (id, _) in Self.defaultCombos {
            XCTAssertNotNil(find(runtime, "support." + id), id)
        }
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.previousOpenedChat"))), ["Support.Shortcuts.PreviousOpenedChat", Self.shift + Self.command + "X  " + Self.control + Self.shift + "X"])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.previousUnreadChat"))), ["Support.Shortcuts.PreviousUnreadChat", Self.option + Self.shift + Self.glyph(0x2191)])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.reloadTemplates"))), ["Support.Shortcuts.ReloadTemplates", "F5  " + Self.control + Self.shift + "R"])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.previousChat"))), ["Support.Shortcuts.PreviousChat", Self.option + Self.glyph(0x2191)])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.nextChat"))), ["Support.Shortcuts.NextChat", Self.option + Self.glyph(0x2193)])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.closeChat"))), ["Support.Shortcuts.CloseChat", "Support.Shortcuts.KeyEscape"])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.sendAndStay"))), ["Support.Switching.SendWithoutSwitching", Self.control + Self.shift + Self.glyph(0x21A9)])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support.muteChat"))), ["Support.Shortcuts.MuteChat", "Support.Shortcuts.None"])
    }

    func testResetIsDisabledAtTheDefaultsAndAsksFirst() throws {
        let runtime = try settings(Self.shortcuts())
        XCTAssertTrue(runtime.handle("open", [.string("support_reset")]))
        XCTAssertEqual(calls, [])
        update?(Self.shortcuts(isDefault: false, overriding: ["muteChat": []]))
        _ = runtime.flush()
        try tap(runtime, "support_reset")
        XCTAssertEqual(calls, ["confirm:supportResetConfirmed:Support.Shortcuts.ResetText"])
        XCTAssertTrue(runtime.handle("supportResetConfirmed"))
        XCTAssertEqual(calls, ["confirm:supportResetConfirmed:Support.Shortcuts.ResetText", "reset"])
    }

    func testFixedSectionListsTheStockKeys() throws {
        let runtime = try settings(Self.shortcuts())
        XCTAssertNil(find(runtime, "support_chat_in_list"))
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support_open_templates"))), ["Support.Shortcuts.OpenTemplates", Self.glyph(0x21E5)])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "support_done_next"))), ["Support.Shortcuts.DoneNext", Self.glyph(0x21A9)])
        XCTAssertNil(find(runtime, "support_close_chat"))
        XCTAssertTrue(texts(runtime.root).contains("Support.Shortcuts.FixedInfo"))
        try tap(runtime, "support_done_next")
        XCTAssertEqual(calls, [])
    }

    func testSupportRowsReadTheirKeysAsButtons() throws {
        let runtime = try settings(Self.shortcuts())
        let row = try XCTUnwrap(find(runtime, "support.muteChat"))
        XCTAssertEqual(row.style.accessibilityLabel, "Support.Shortcuts.MuteChat")
        XCTAssertEqual(row.style.accessibilityRole, "button")
        XCTAssertEqual(row.style.accessibilityValue, .string("VoiceOver.Support.Shortcuts.Control VoiceOver.Support.Shortcuts.Shift M"))
        let twoKeys = try XCTUnwrap(find(runtime, "support.openAbuseBot"))
        XCTAssertEqual(twoKeys.style.accessibilityValue, .string("VoiceOver.Support.Shortcuts.Or"))
    }

    func testClickingAnActionOpensItsModal() throws {
        let runtime = try settings(Self.shortcuts())
        try tap(runtime, "support.muteChat")
        XCTAssertEqual(calls, ["open:support.shortcut:muteChat:modal"])
    }

    func testModalShowsBothSlots() throws {
        let runtime = try modal("muteChat")
        XCTAssertTrue(texts(runtime.root).contains("Support.Shortcuts.MuteChat"))
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "slot.0"))), ["Support.Shortcuts.FirstKey", Self.control + Self.shift + "M"])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "slot.1"))), ["Support.Shortcuts.SecondKey", "Support.Shortcuts.NotSet"])
        XCTAssertTrue(texts(runtime.root).contains("Support.Shortcuts.SlotsInfo"))
        XCTAssertNil(find(runtime, "remove"))
    }

    func testClickingAKeyRecordsThatSlotAndEscapeCancels() throws {
        let runtime = try modal("muteChat")
        try tap(runtime, "slot.1")
        XCTAssertEqual(calls, ["record:muteChat:1"])
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "slot.1"))), ["Support.Shortcuts.SecondKey", "Support.Shortcuts.Recording"])
        XCTAssertTrue(texts(runtime.root).contains("Support.Shortcuts.PressKeys"))
        recorded(runtime, "cancelled")
        XCTAssertEqual(texts(try XCTUnwrap(find(runtime, "slot.1"))), ["Support.Shortcuts.SecondKey", "Support.Shortcuts.NotSet"])
        XCTAssertEqual(calls, ["record:muteChat:1"])
    }

    func testRefusedCombinationsShowANotice() throws {
        let runtime = try modal("muteChat")
        try tap(runtime, "slot.1")
        recorded(runtime, "needsModifier", key: "G")
        try tap(runtime, "slot.1")
        recorded(runtime, "reserved", key: "M", shift: true, command: true)
        recorded(runtime, "saved", key: "M", control: true, option: true)
        XCTAssertEqual(calls, ["record:muteChat:1", "info:Support.Shortcuts.NeedsModifier", "record:muteChat:1", "info:Support.Shortcuts.ReservedByApp"])
    }

    func testAComboUsedElsewhereMovesOnlyWhenConfirmed() throws {
        let runtime = try modal("showCurrentChat")
        try tap(runtime, "slot.1")
        recorded(runtime, "usedBy", other: "muteChat", key: "M", control: true, shift: true)
        XCTAssertEqual(calls, ["record:showCurrentChat:1", "confirm:moveConfirmed:Support.Shortcuts.MoveText"])
        XCTAssertTrue(runtime.handle("moveConfirmed"))
        XCTAssertTrue(runtime.handle("moveConfirmed"))
        XCTAssertEqual(calls, ["record:showCurrentChat:1", "confirm:moveConfirmed:Support.Shortcuts.MoveText", "move:showCurrentChat:1"])
    }

    func testRemoveShowsWhileAFilledSlotRecords() throws {
        let runtime = try modal("openAbuseBot")
        try tap(runtime, "slot.1")
        try tap(runtime, "remove")
        XCTAssertEqual(calls, ["record:openAbuseBot:1", "stop", "remove:openAbuseBot:1"])
        XCTAssertNil(find(runtime, "remove"))
    }

    func testDoneAndDisappearStopRecording() throws {
        let runtime = try modal("muteChat")
        try tap(runtime, "slot.0")
        XCTAssertTrue(runtime.handle("disappear"))
        XCTAssertTrue(runtime.handle("primary"))
        XCTAssertEqual(calls, ["record:muteChat:0", "stop", "stop", "done"])
    }
}
