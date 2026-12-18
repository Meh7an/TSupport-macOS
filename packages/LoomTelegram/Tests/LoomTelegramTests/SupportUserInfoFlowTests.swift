// Legacy behaviour (SupportUserInfoEditController, InputDataModalController on feature/support-mode), each asserted below:
// 1. The editor is a modal titled Edit support info with a Save button; analytics peer_info.support_info (modal).
// 2. Opening reloads the note first; until it arrives there is no field and Save is disabled (loading).
// 3. A failed reload says the note could not be loaded and closes the editor (load error).
// 4. A loaded note fills the field, titled Edit support info; without a note the title is Add support info (loaded).
// 5. Save sends the text and its formatting once; it spins until the reply (save).
// 6. An unchanged note or a saved one closes the editor (closed and saved).
// 7. An empty text asks to delete the note for all agents and deletes only when confirmed (delete).
// 8. An over-long note says it is too long and shakes the field; a failed save says so and stays open (errors).
// 9. The field reads as Support information (accessibility).
import XCTest
@testable import LoomCore
import LoomCompiler
import LoomTelegram

final class SupportUserInfoFlowTests: XCTestCase {
    private var calls: [String] = []

    private func source(_ path: String) throws -> String {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private func makeRuntime() throws -> (Document, LoomRuntime) {
        let libraries = LoomTelegramLibraries.registry()
        libraries.implementAction("supportUserInfo.load") { [unowned self] args, _ in self.calls.append("load:" + args[0].text) }
        libraries.implementAction("supportUserInfo.save") { [unowned self] args, _ in
            self.calls.append("save:" + args[0].text + ":" + args[1].text + ":" + String(args[2].asList?.count ?? 0) + ":" + (args[3].isTruthy ? "confirmed" : "ask"))
        }
        libraries.implementAction("supportUserInfo.setTitle") { [unowned self] args, _ in self.calls.append("title:" + args[0].text) }
        libraries.implementAction("ui.toast") { [unowned self] args, _ in self.calls.append("toast:" + args[0].text) }
        libraries.implementAction("ui.shake") { [unowned self] args, _ in self.calls.append("shake:" + args[0].text) }
        libraries.implementAction("ui.confirm") { [unowned self] args, _ in self.calls.append("confirm:" + args[0].text + ":" + args[1].text + ":" + args[2].text + ":" + args[3].text) }
        libraries.implementAction("ui.done") { [unowned self] _, _ in self.calls.append("done") }
        let document = try Document(data: LoomCompiler.compile(try source("SupportUI/Sources/SupportUI/Loom/support.user_info.loom"), prelude: LoomPrelude.telegram, libraries: libraries, trust: .app).encoded())
        let runtime = LoomRuntime(document: document, libraries: libraries, trust: .app)
        runtime.set("peerId", .string("42"))
        runtime.activateSources()
        _ = runtime.flush()
        XCTAssertTrue(runtime.handle("appear"))
        _ = runtime.flush()
        return (document, runtime)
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

    private func button(_ runtime: LoomRuntime) -> (enabled: Bool, loading: Bool) {
        guard case let .record(fields)? = runtime.value(of: "button") else {
            return (false, false)
        }
        return (fields["enabled"]?.isTruthy ?? false, fields["loading"]?.isTruthy ?? false)
    }

    private func load(_ runtime: LoomRuntime, ok: Bool = true, hasNote: Bool = true, text: String = "note", entities: [Value] = []) {
        XCTAssertTrue(runtime.handle("loaded", [.bool(ok), .bool(hasNote), .string(text), .list(entities)]))
        _ = runtime.flush()
    }

    private func handle(_ runtime: LoomRuntime, _ name: String, _ args: [Value] = []) {
        XCTAssertTrue(runtime.handle(name, args))
        _ = runtime.flush()
    }

    func testModal() throws {
        let (document, _) = try makeRuntime()
        XCTAssertEqual(document.title, "Support.Info.EditTitle")
        XCTAssertEqual(document.meta["presentation"], .string("modal"))
        XCTAssertEqual(document.meta["button"], .string("Modal.Save"))
        XCTAssertEqual(document.meta["analytics"], .string("peer_info.support_info"))
    }

    func testLoading() throws {
        let (_, runtime) = try makeRuntime()
        XCTAssertEqual(calls, ["load:42"])
        XCTAssertNil(find(runtime, "info"))
        XCTAssertNotNil(find(runtime, "loading"))
        XCTAssertFalse(button(runtime).enabled)
        handle(runtime, "primary")
        XCTAssertEqual(calls, ["load:42"])
    }

    func testLoadError() throws {
        let (_, runtime) = try makeRuntime()
        load(runtime, ok: false)
        XCTAssertEqual(calls, ["load:42", "toast:Support.Info.LoadError", "done"])
        XCTAssertNil(find(runtime, "info"))
    }

    func testLoaded() throws {
        let (_, runtime) = try makeRuntime()
        load(runtime, text: "vip customer")
        XCTAssertEqual(calls, ["load:42", "title:Support.Info.EditTitle"])
        XCTAssertNotNil(find(runtime, "info"))
        XCTAssertEqual(runtime.value(of: "text"), .string("vip customer"))
        XCTAssertTrue(button(runtime).enabled)

        calls = []
        let (_, empty) = try makeRuntime()
        load(empty, hasNote: false, text: "")
        XCTAssertEqual(calls, ["load:42", "title:Support.Info.AddTitle"])
    }

    func testSave() throws {
        let (_, runtime) = try makeRuntime()
        load(runtime)
        let bold: Value = .record(["type": .string("bold"), "offset": .int(0), "length": .int(3)])
        handle(runtime, "input", [.string("info"), .string("new note"), .list([bold])])
        handle(runtime, "primary")
        XCTAssertEqual(Array(calls.dropFirst(2)), ["save:42:new note:1:ask"])
        XCTAssertTrue(button(runtime).loading)
        handle(runtime, "primary")
        XCTAssertEqual(Array(calls.dropFirst(2)), ["save:42:new note:1:ask"])
    }

    func testClosedAndSaved() throws {
        for result in ["closed", "saved"] {
            calls = []
            let (_, runtime) = try makeRuntime()
            load(runtime)
            handle(runtime, "primary")
            handle(runtime, "saved", [.string(result)])
            XCTAssertEqual(calls.last, "done")
            XCTAssertFalse(button(runtime).enabled)
            handle(runtime, "primary")
            XCTAssertEqual(calls.filter { $0 == "done" }.count, 1)
            XCTAssertEqual(calls.filter { $0.hasPrefix("save:") }.count, 1)
        }
    }

    func testDelete() throws {
        let (_, runtime) = try makeRuntime()
        load(runtime)
        handle(runtime, "input", [.string("info"), .string(""), .list([])])
        handle(runtime, "primary")
        handle(runtime, "saved", [.string("confirmDelete")])
        XCTAssertEqual(calls.last, "confirm:deleteConfirmed:Support.Info.DeleteTitle:Support.Info.DeleteText:Modal.Delete")
        XCTAssertFalse(button(runtime).loading)
        XCTAssertFalse(calls.contains("done"))
        handle(runtime, "deleteConfirmed")
        XCTAssertEqual(calls.last, "save:42::0:confirmed")
        handle(runtime, "saved", [.string("saved")])
        XCTAssertEqual(calls.last, "done")
    }

    func testErrors() throws {
        let (_, runtime) = try makeRuntime()
        load(runtime)
        handle(runtime, "primary")
        handle(runtime, "saved", [.string("tooLong")])
        XCTAssertEqual(Array(calls.suffix(2)), ["toast:Support.Info.TooLong", "shake:info"])
        handle(runtime, "primary")
        handle(runtime, "saved", [.string("failed")])
        XCTAssertEqual(calls.last, "toast:Support.Info.SaveError")
        XCTAssertFalse(calls.contains("done"))
        XCTAssertTrue(button(runtime).enabled)
    }

    func testAccessibility() throws {
        let (_, runtime) = try makeRuntime()
        load(runtime)
        let field = try XCTUnwrap(find(runtime, "info"))
        XCTAssertEqual(field.style.accessibilityLabel, "Support.Info.Placeholder")
    }
}
