// Legacy behaviour (SupportTemplatesListController, SupportTemplateEditController, SupportTemplateFileController and SupportContactConfirmController on feature/support-mode), each asserted below:
// 1. A file's list shows Name, URL (None without one), Show in Finder, Open in Editor, Export only with edits, Restore Defaults enabled only with edits and the list info; My Templates shows New Template and Export only with templates (list tools).
// 2. The title is the file name or My Templates; a rename from the file page updates the list and its title (list title).
// 3. Rows show the question (or the keys), keys and answer, and Edited or Deleted; tapping one opens the editor, New Template opens an empty one (list rows).
// 4. Search needs every word, ignoring case, in the question, keys or answer, and shows the result count or No templates found; the tools hide while searching (list search).
// 5. Restore Defaults asks first and restores only when confirmed; the file tools call the library (list actions).
// 6. The editor starts from the template once it arrives; Done is enabled only when the fields make a template, saves through the library and closes once saved, shaking the answer when the save fails (editor save).
// 7. A file template offers Restore Default when edited or deleted and Delete unless deleted, with the info about the file; My Templates asks before Delete; a new template has neither and is titled New Template (editor actions).
// 8. The file page saves the name and URL through the library with Done loading meanwhile, closes with the new name on success and shows the error text otherwise; an empty name shakes (file page).
// 9. The contact confirmation shows the text and the contact, sends with the button, and offers Send without switching only when allowed; it answers once (contact confirmation).
import XCTest
@testable import LoomCore
import LoomCompiler
import LoomTelegram

private final class SupportScreenHarness {
    var calls: [String] = []
    var listUpdate: ((Value) -> Void)?
    var templateUpdate: ((Value) -> Void)?
    let runtime: LoomRuntime
    let document: Document

    init(_ path: String, state: [String: Value], configure: (LoomLibraries, SupportScreenHarness) -> Void = { _, _ in }) throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let source = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
        let libraries = LoomTelegramLibraries.registry()
        var harness: SupportScreenHarness?
        let record: (String) -> Void = { harness?.calls.append($0) }
        libraries.implementSource("supportTemplates.list") { _, _, update in
            harness?.listUpdate = update
            return {}
        }
        libraries.implementSource("supportTemplates.template") { _, _, update in
            harness?.templateUpdate = update
            return {}
        }
        libraries.implement("supportTemplates.fold") { args in
            return .string((args.first?.text ?? "").lowercased())
        }
        libraries.implement("supportTemplates.canSave") { args in
            let hasAnswer = !args[2].text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let hasKey = !args[1].text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let hasQuestion = !args[0].text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            return .bool(hasAnswer && (hasQuestion || hasKey))
        }
        for name in ["save", "remove", "restoreDefault", "restoreDefaults", "changeFile", "showInFinder", "openInEditor", "export", "alert", "setTitle"] {
            libraries.implementAction("supportTemplates." + name) { args, _ in
                record(([name] + args.map(\.text)).joined(separator: ":"))
            }
        }
        libraries.implementAction("ui.push") { args, _ in
            guard case let .record(state) = args[1] else { return }
            let keys = state.keys.sorted().map { $0 + "=" + (state[$0]?.text ?? "") }
            record((["push", args[0].text] + keys + [args.count > 2 ? args[2].text : ""]).joined(separator: ":"))
        }
        libraries.implementAction("ui.confirm") { args, _ in
            record("confirm:" + args[0].text + ":" + args[2].text)
        }
        libraries.implementAction("ui.done") { args, _ in
            record("done" + (args.first.map { ":" + $0.text } ?? ""))
        }
        libraries.implementAction("ui.shake") { args, _ in
            record("shake:" + args[0].text)
        }
        libraries.implementAction("ui.info") { args, _ in
            record("info:" + args[0].text)
        }
        let document = try Document(data: LoomCompiler.compile(source, prelude: LoomPrelude.telegram, libraries: libraries, trust: .app).encoded())
        self.document = document
        self.runtime = LoomRuntime(document: document, lazy: false, libraries: libraries, trust: .app)
        harness = self
        for (key, value) in state {
            self.runtime.set(key, value)
        }
        self.runtime.activateSources()
        _ = self.runtime.flush()
    }

    func find(_ id: String) -> Element? {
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
        visit(self.runtime.root)
        return found
    }

    var texts: [String] {
        var result: [String] = []
        self.runtime.root.forEachDescendant { element in
            if element.kind == .text {
                result.append(element.style.text)
            }
        }
        return result
    }

    func send(_ event: String, _ args: [Value] = []) {
        XCTAssertTrue(self.runtime.handle(event, args))
        _ = self.runtime.flush()
    }

    func tap(_ id: String) throws {
        let element = try XCTUnwrap(self.find(id), id)
        self.runtime.perform(action: try XCTUnwrap(element.style.onTap), on: element)
        _ = self.runtime.flush()
    }

    func type(_ slot: String, _ text: String) {
        self.runtime.set(slot, .string(text))
        self.send("input", [.string(slot), .string(text)])
    }
}

private func entry(_ id: String, question: String, keys: [String], value: String, status: String = "original") -> Value {
    return .record(["id": .string(id), "question": .string(question), "keys": .list(keys.map(Value.string)), "value": .string(value), "status": .string(status)])
}

private func list(found: Bool = true, url: String = "", editCount: Int = 0, entries: [Value]) -> Value {
    return .record(["found": .bool(found), "url": .string(url), "editCount": .int(editCount), "sizeText": .string("16 MB"), "entries": .list(entries)])
}

final class SupportTemplatesListFlowTests: XCTestCase {
    private let entries = [
        entry("a", question: "Refund", keys: ["refund", "money"], value: "Write to us", status: "edited"),
        entry("b", question: "", keys: ["hello", "hi"], value: "Hello there", status: "removed"),
        entry("c", question: "Password reset", keys: [], value: "Open Settings"),
    ]

    private func file(editCount: Int = 0, url: String = "") throws -> SupportScreenHarness {
        let screen = try SupportScreenHarness("SupportUI/Sources/SupportUI/Loom/support.templates.loom", state: ["kind": .string("file"), "file": .string("tl_main.txt")])
        XCTAssertEqual(screen.document.meta["analytics"], .string("settings.support.templates"))
        screen.listUpdate?(list(url: url, editCount: editCount, entries: self.entries))
        _ = screen.runtime.flush()
        return screen
    }

    func testFileToolsFollowTheEdits() throws {
        let screen = try file()
        XCTAssertTrue(screen.texts.contains("tl_main.txt"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.FileUrlNone"))
        XCTAssertNotNil(screen.find("showInFinder"))
        XCTAssertNotNil(screen.find("openInEditor"))
        XCTAssertNil(screen.find("export"))
        XCTAssertNil(screen.find("newTemplate"))
        screen.send("open", [.string("restoreDefaults")])
        XCTAssertEqual(screen.calls, [])
        XCTAssertTrue(screen.texts.contains("Support.Templates.ListInfo"))
        screen.listUpdate?(list(url: "https://example.com/tl_main.txt", editCount: 2, entries: self.entries))
        _ = screen.runtime.flush()
        XCTAssertTrue(screen.texts.contains("https://example.com/tl_main.txt"))
        XCTAssertNotNil(screen.find("export"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.ListInfoEdited"))
    }

    func testMyTemplatesOffersNewTemplateAndExportOnlyWithTemplates() throws {
        let screen = try SupportScreenHarness("SupportUI/Sources/SupportUI/Loom/support.templates.loom", state: ["kind": .string("own"), "file": .string("")])
        screen.listUpdate?(list(entries: []))
        _ = screen.runtime.flush()
        XCTAssertNotNil(screen.find("newTemplate"))
        XCTAssertNil(screen.find("export"))
        XCTAssertNil(screen.find("fileName"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.OwnInfo"))
        screen.listUpdate?(list(entries: [entry("00000000000000ab", question: "Own", keys: ["own"], value: "Mine")]))
        _ = screen.runtime.flush()
        XCTAssertNotNil(screen.find("export"))
        try screen.tap("newTemplate")
        try screen.tap("export")
        XCTAssertEqual(screen.calls, ["push:support.template.edit:file=:kind=own:templateId=:", "export:own:"])
    }

    func testTitleIsTheFileNameAndFollowsARename() throws {
        let screen = try file()
        screen.send("appear")
        try screen.tap("fileName")
        screen.send("fileRenamed", [.string("tl_new.txt")])
        XCTAssertEqual(screen.runtime.value(of: "file"), .string("tl_new.txt"))
        XCTAssertEqual(screen.calls, ["setTitle:tl_main.txt", "push:support.template.file:file=tl_main.txt:name=tl_main.txt:sizeText=16 MB:url=:fileRenamed", "setTitle:tl_new.txt"])
        let own = try SupportScreenHarness("SupportUI/Sources/SupportUI/Loom/support.templates.loom", state: ["kind": .string("own"), "file": .string("")])
        own.send("appear")
        XCTAssertEqual(own.calls, ["setTitle:Support.Templates.MyTemplates"])
    }

    func testRowsShowTheTemplateAndOpenTheEditor() throws {
        let screen = try file()
        XCTAssertTrue(screen.texts.contains("Refund"))
        XCTAssertTrue(screen.texts.contains("hello, hi"))
        XCTAssertTrue(screen.texts.contains("refund, money · Write to us"))
        XCTAssertTrue(screen.texts.contains("Open Settings"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.Edited"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.Deleted"))
        try screen.tap("template.c")
        XCTAssertEqual(screen.calls, ["push:support.template.edit:file=tl_main.txt:kind=file:templateId=c:"])
    }

    func testSearchNeedsEveryWord() throws {
        let screen = try file(editCount: 1)
        screen.runtime.set("query", .string("PASSWORD settings"))
        _ = screen.runtime.flush()
        XCTAssertNil(screen.find("showInFinder"))
        XCTAssertNotNil(screen.find("template.c"))
        XCTAssertNil(screen.find("template.a"))
        XCTAssertTrue(screen.texts.contains(where: { $0.contains("Support.Templates.SearchResults") }))
        screen.runtime.set("query", .string("hello billing"))
        _ = screen.runtime.flush()
        XCTAssertNil(screen.find("template.b"))
        XCTAssertNotNil(screen.find("searchEmpty"))
        screen.runtime.set("query", .string(" "))
        _ = screen.runtime.flush()
        XCTAssertNotNil(screen.find("template.a"))
        XCTAssertNotNil(screen.find("showInFinder"))
    }

    func testRestoreDefaultsAsksFirstAndToolsCallTheLibrary() throws {
        let screen = try file(editCount: 1)
        try screen.tap("restoreDefaults")
        XCTAssertEqual(screen.calls, ["confirm:restoreConfirmed:Support.Templates.RestoreText"])
        screen.send("restoreConfirmed")
        try screen.tap("showInFinder")
        try screen.tap("openInEditor")
        try screen.tap("export")
        XCTAssertEqual(Array(screen.calls.dropFirst()), ["restoreDefaults:tl_main.txt", "showInFinder:tl_main.txt", "openInEditor:tl_main.txt", "export:file:tl_main.txt"])
    }
}

final class SupportTemplateEditFlowTests: XCTestCase {
    private func editor(kind: String = "file", id: String = "a") throws -> SupportScreenHarness {
        let screen = try SupportScreenHarness("SupportUI/Sources/SupportUI/Loom/support.template.edit.loom", state: ["kind": .string(kind), "file": .string(kind == "file" ? "tl_main.txt" : ""), "templateId": .string(id)])
        XCTAssertEqual(screen.document.meta["analytics"], .string("settings.support.template"))
        XCTAssertEqual(screen.document.meta["done"], .string("Navigation.Done"))
        return screen
    }

    private func template(_ screen: SupportScreenHarness, status: String = "original", question: String = "Refund", keys: String = "refund", value: String = "Write to us") {
        screen.templateUpdate?(.record(["found": .bool(true), "question": .string(question), "keys": .string(keys), "value": .string(value), "status": .string(status)]))
        _ = screen.runtime.flush()
    }

    func testDoneSavesOnlyAWholeTemplateAndClosesOnceSaved() throws {
        let screen = try editor()
        XCTAssertNil(screen.find("question"))
        XCTAssertEqual(screen.runtime.value(of: "canSave"), .bool(false))
        template(screen)
        XCTAssertEqual(screen.runtime.value(of: "question"), .string("Refund"))
        XCTAssertEqual(screen.runtime.value(of: "canSave"), .bool(true))
        screen.type("answer", "  ")
        XCTAssertEqual(screen.runtime.value(of: "canSave"), .bool(false))
        screen.send("done")
        XCTAssertEqual(screen.calls, [])
        screen.type("answer", "New answer")
        screen.type("keys", "refund\nmoney")
        screen.send("done")
        XCTAssertEqual(screen.runtime.value(of: "canSave"), .bool(false))
        XCTAssertEqual(screen.calls, ["save:file:tl_main.txt:a:Refund:refund\nmoney:New answer"])
        screen.send("saved", [.bool(false)])
        XCTAssertEqual(screen.runtime.value(of: "canSave"), .bool(true))
        screen.send("done")
        screen.send("saved", [.bool(true)])
        XCTAssertEqual(Array(screen.calls.suffix(3)), ["shake:answer", "save:file:tl_main.txt:a:Refund:refund\nmoney:New answer", "done"])
    }

    func testLaterTemplateUpdatesKeepTheTypedFields() throws {
        let screen = try editor()
        template(screen)
        screen.type("question", "Mine")
        template(screen, status: "edited")
        XCTAssertEqual(screen.runtime.value(of: "question"), .string("Mine"))
    }

    func testFileTemplateActionsFollowItsStatus() throws {
        let screen = try editor()
        template(screen)
        XCTAssertNil(screen.find("restoreDefault"))
        XCTAssertNotNil(screen.find("delete"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.FromFileInfo"))
        try screen.tap("delete")
        XCTAssertEqual(screen.calls, ["remove:file:tl_main.txt:a", "done"])

        let edited = try editor()
        template(edited, status: "edited")
        XCTAssertNotNil(edited.find("restoreDefault"))
        XCTAssertTrue(edited.texts.contains("Support.Templates.EditedInfo"))
        try edited.tap("restoreDefault")
        XCTAssertEqual(edited.calls, ["restoreDefault:tl_main.txt:a", "done"])

        let removed = try editor()
        template(removed, status: "removed")
        XCTAssertNotNil(removed.find("restoreDefault"))
        XCTAssertNil(removed.find("delete"))
        XCTAssertTrue(removed.texts.contains("Support.Templates.DeletedInfo"))
    }

    func testOwnTemplateAsksBeforeDeleteAndANewOneHasNoActions() throws {
        let screen = try editor(kind: "own", id: "00000000000000ab")
        template(screen)
        XCTAssertNil(screen.find("restoreDefault"))
        try screen.tap("delete")
        XCTAssertEqual(screen.calls, ["confirm:deleteConfirmed:Support.Templates.DeleteConfirm"])
        screen.send("deleteConfirmed")
        XCTAssertEqual(Array(screen.calls.dropFirst()), ["remove:own::00000000000000ab", "done"])

        let new = try editor(kind: "own", id: "")
        template(new, question: "", keys: "", value: "")
        new.send("appear")
        XCTAssertNil(new.find("delete"))
        XCTAssertNil(new.find("restoreDefault"))
        XCTAssertEqual(new.runtime.value(of: "canSave"), .bool(false))
        XCTAssertEqual(new.calls, ["setTitle:Support.Templates.NewTitle"])
    }
}

final class SupportTemplateFileFlowTests: XCTestCase {
    private func page() throws -> SupportScreenHarness {
        let screen = try SupportScreenHarness("SupportUI/Sources/SupportUI/Loom/support.template.file.loom", state: ["file": .string("tl_main.txt"), "name": .string("tl_main.txt"), "url": .string(""), "sizeText": .string("16 MB")])
        XCTAssertEqual(screen.document.meta["analytics"], .string("settings.support.template_file"))
        XCTAssertEqual(screen.document.meta["doneState"], .string("doneBar"))
        screen.send("appear")
        return screen
    }

    private func doneBar(_ screen: SupportScreenHarness) -> (enabled: Bool, loading: Bool) {
        guard case let .record(bar)? = screen.runtime.value(of: "doneBar") else { return (false, false) }
        return (bar["enabled"]?.isTruthy ?? false, bar["loading"]?.isTruthy ?? false)
    }

    func testDoneChangesTheFileAndClosesWithTheNewName() throws {
        let screen = try page()
        XCTAssertTrue(doneBar(screen).enabled)
        screen.type("name", "renamed")
        screen.type("url", "https://example.com/t.txt")
        screen.send("done")
        XCTAssertEqual(screen.calls, ["changeFile:tl_main.txt:renamed:https://example.com/t.txt"])
        XCTAssertTrue(doneBar(screen).loading)
        screen.send("done")
        XCTAssertEqual(screen.calls.count, 1)
        screen.send("fileChanged", [.string("tl_renamed.txt"), .string(""), .string("")])
        XCTAssertFalse(doneBar(screen).loading)
        XCTAssertEqual(screen.calls.last, "done:tl_renamed.txt")
    }

    func testErrorsShowTheirTextAndAnEmptyNameShakes() throws {
        let screen = try page()
        screen.type("name", "  ")
        XCTAssertFalse(doneBar(screen).enabled)
        screen.send("done")
        XCTAssertEqual(screen.calls, ["shake:name"])
        screen.type("name", "tl_other.txt")
        screen.send("done")
        screen.send("fileChanged", [.string("tl_main.txt"), .string("http"), .string("404")])
        screen.send("done")
        screen.send("fileChanged", [.string("tl_main.txt"), .string("nameTaken"), .string("")])
        XCTAssertEqual(Array(screen.calls.dropFirst()), ["changeFile:tl_main.txt:tl_other.txt:", "alert:Support.Templates.FileErrorTitle:Support.Templates.FileErrorHttp", "changeFile:tl_main.txt:tl_other.txt:", "alert:Support.Templates.FileErrorTitle:Support.Templates.FileErrorNameTaken"])
        XCTAssertTrue(doneBar(screen).enabled)
    }
}

final class SupportContactTemplateFlowTests: XCTestCase {
    private func modal(text: String = "See this", canSendWithoutSwitching: Bool = true) throws -> SupportScreenHarness {
        let screen = try SupportScreenHarness("SupportUI/Sources/SupportUI/Loom/support.contact_template.loom", state: ["text": .string(text), "firstName": .string("Sample"), "lastName": .string("Long Name"), "phone": .string("+100"), "canSendWithoutSwitching": .bool(canSendWithoutSwitching)])
        XCTAssertEqual(screen.document.title, "Support.ContactTemplates.ConfirmTitle")
        XCTAssertEqual(screen.document.meta["presentation"], .string("modal"))
        XCTAssertEqual(screen.document.meta["button"], .string("Modal.Send"))
        XCTAssertEqual(screen.document.meta["analytics"], .string("chat.support_contact_template"))
        return screen
    }

    func testShowsTheTextAndTheContactAndSendsOnce() throws {
        let screen = try modal()
        XCTAssertTrue(screen.texts.contains("See this"))
        XCTAssertTrue(screen.texts.contains("Sample Long Name"))
        XCTAssertTrue(screen.texts.contains("+100"))
        screen.send("primary")
        screen.send("primary")
        try screen.tap("sendWithoutSwitching")
        XCTAssertEqual(screen.calls, ["done:send"])
    }

    func testSendWithoutSwitchingOnlyWhenAllowed() throws {
        let screen = try modal(text: "")
        XCTAssertNil(screen.find("text"))
        try screen.tap("sendWithoutSwitching")
        XCTAssertEqual(screen.calls, ["done:sendWithoutSwitching"])
        let plain = try modal(canSendWithoutSwitching: false)
        XCTAssertNil(plain.find("sendWithoutSwitching"))
        plain.send("open", [.string("sendWithoutSwitching")])
        XCTAssertEqual(plain.calls, [])
    }
}
