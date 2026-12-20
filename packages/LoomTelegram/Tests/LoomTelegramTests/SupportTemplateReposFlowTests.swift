// Android behaviour (SupportTemplateReposActivity and SupportTemplateRepoPickerActivity on TSupport-Android feature/support-mode), each asserted below:
// 1. The repos screen has a URL field and Open Repo; Open Repo with an empty field shakes it, otherwise opens the trimmed URL once, with a spinner meanwhile (open).
// 2. An opened repo clears the field and pushes the picker with its URL and whether it is new; a failure shows its text (opened).
// 3. Saved repos list their title and "Version X, N of M imported" (without a version, "N of M imported"); clicking one opens it again (saved repos).
// 4. Removing a saved repo asks first and removes only when confirmed (remove).
// 5. The picker lists Languages and Extras with native names, the English name when it differs, and Imported or Name in use on rows that can't be chosen (picker rows).
// 6. A new repo preselects the suggested language; Import is enabled only with a selection; tapping toggles available rows only (picker selection).
// 7. Import sends the chosen URLs once with Import loading meanwhile, then shows one notice: a toast without errors, an alert listing each file's error otherwise, and clears the selection (picker import).
import XCTest
@testable import LoomCore
import LoomCompiler
import LoomTelegram

private final class RepoScreenHarness {
    var calls: [String] = []
    var update: ((Value) -> Void)?
    let runtime: LoomRuntime
    let document: Document

    init(_ name: String, state: [String: Value]) throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let source = try String(contentsOf: root.appendingPathComponent("SupportUI/Sources/SupportUI/Loom/\(name).loom"), encoding: .utf8)
        let libraries = LoomTelegramLibraries.registry()
        var harness: RepoScreenHarness?
        let record: (String) -> Void = { harness?.calls.append($0) }
        for source in ["repos", "repo"] {
            libraries.implementSource("supportTemplateRepos." + source) { _, _, update in
                harness?.update = update
                return {}
            }
        }
        libraries.implementAction("supportTemplateRepos.open") { args, _ in record("open:" + args[0].text) }
        libraries.implementAction("supportTemplateRepos.remove") { args, _ in record("remove:" + args[0].text) }
        libraries.implementAction("supportTemplateRepos.importFiles") { args, _ in
            record("import:" + args[0].text + ":" + (args[1].asList ?? []).map(\.text).joined(separator: ","))
        }
        libraries.implementAction("ui.push") { args, _ in
            guard case let .record(state) = args[1] else { return }
            record("push:" + args[0].text + ":" + (state["url"]?.text ?? "") + ":" + ((state["preselect"]?.isTruthy ?? false) ? "new" : "known"))
        }
        libraries.implementAction("ui.shake") { args, _ in record("shake:" + args[0].text) }
        libraries.implementAction("ui.info") { args, _ in record("info:" + args[0].text) }
        libraries.implementAction("supportTemplates.alert") { args, _ in record("alert:" + args[0].text + ":" + args[1].text) }
        libraries.implementAction("ui.toast") { args, _ in record("toast:" + args[0].text) }
        libraries.implementAction("ui.alert") { args, _ in record("alert:" + args[0].text) }
        libraries.implementAction("ui.menu") { args, _ in
            record("menu:" + args[0].text + ":" + (args[1].asList ?? []).map { item in
                guard case let .record(fields) = item else { return "" }
                return fields["id"]?.text ?? ""
            }.joined(separator: ","))
        }
        libraries.implementAction("ui.confirm") { args, _ in record("confirm:" + args[0].text + ":" + args[2].text) }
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

    func push(_ value: Value) {
        self.update?(value)
        _ = self.runtime.flush()
    }

    func tap(_ id: String) throws {
        let element = try XCTUnwrap(self.find(id), id)
        self.runtime.perform(action: try XCTUnwrap(element.style.onTap), on: element)
        _ = self.runtime.flush()
    }

    func type(_ slot: String, _ text: String) {
        self.runtime.set(slot, .string(text))
        _ = self.runtime.flush()
    }
}

private let listUrl = "https://templates.example.com/template_list.txt"

private func reposRecord(_ repos: [(url: String, title: String, version: String, files: [String])] = [], fileUrls: [String] = [], ready: Bool = true) -> Value {
    return .record([
        "ready": .bool(ready),
        "sizeText": .string("16 MB"),
        "fileUrls": .list(fileUrls.map(Value.string)),
        "repos": .list(repos.map { .record(["url": .string($0.url), "title": .string($0.title), "version": .string($0.version), "files": .list($0.files.map(Value.string))]) }),
    ])
}

final class SupportTemplateReposFlowTests: XCTestCase {
    private func screen() throws -> RepoScreenHarness {
        let screen = try RepoScreenHarness("support.template.repos", state: [:])
        XCTAssertEqual(screen.document.title, "Support.Templates.Repos")
        XCTAssertEqual(screen.document.meta["analytics"], .string("settings.support.template_repos"))
        screen.push(reposRecord())
        return screen
    }

    func testOpenRepoNeedsAUrlAndOpensItOnce() throws {
        let screen = try screen()
        XCTAssertNotNil(screen.find("repoUrl"))
        XCTAssertNil(screen.find("repo." + listUrl))
        try screen.tap("openRepo")
        screen.type("url", "  " + listUrl + " ")
        try screen.tap("openRepo")
        try screen.tap("openRepo")
        XCTAssertEqual(screen.calls, ["shake:repoUrl", "open:" + listUrl])
    }

    func testAnOpenedRepoClearsTheFieldAndOpensThePicker() throws {
        let screen = try screen()
        screen.type("url", listUrl)
        screen.send("submit", [.string("repoUrl")])
        screen.send("opened", [.string(listUrl), .bool(true), .string(""), .string("")])
        XCTAssertEqual(screen.runtime.value(of: "url"), .string(""))
        screen.type("url", "https://x.org/list")
        try screen.tap("openRepo")
        screen.send("opened", [.string("https://x.org/list"), .bool(false), .string("http"), .string("404")])
        try screen.tap("openRepo")
        screen.send("opened", [.string("https://x.org/list"), .bool(false), .string("notList"), .string("")])
        XCTAssertEqual(screen.calls, ["open:" + listUrl, "push:support.template.repo:" + listUrl + ":new", "open:https://x.org/list", "alert:Support.Templates.RepoErrorTitle:Support.Templates.FileErrorHttp", "open:https://x.org/list", "alert:Support.Templates.RepoErrorTitle:Support.Templates.RepoErrorNotList"])
        XCTAssertEqual(screen.runtime.value(of: "url"), .string("https://x.org/list"))
    }

    func testSavedReposShowTheirProgressAndOpenAgain() throws {
        let screen = try screen()
        screen.push(reposRecord([(listUrl, "templates.example.com/template_list.txt", "2026-12-15", ["a", "b", "c"]), ("https://x.org/l", "x.org/l", "", ["d"])], fileUrls: ["a", "c", ""]))
        XCTAssertTrue(screen.texts.contains("templates.example.com/template_list.txt"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.RepoInfoVersion"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.RepoInfo"))
        XCTAssertTrue(screen.texts.contains("Support.Templates.RepoSavedInfo"))
        try screen.tap("repo.https://x.org/l")
        screen.send("opened", [.string("https://x.org/l"), .bool(false), .string(""), .string("")])
        XCTAssertEqual(screen.calls, ["open:https://x.org/l", "push:support.template.repo:https://x.org/l:known"])
    }

    func testRemoveAsksFirst() throws {
        let screen = try screen()
        screen.push(reposRecord([(listUrl, "templates.example.com/template_list.txt", "1", [])]))
        screen.send("menu", [.string("repo." + listUrl)])
        screen.send("menuPicked", [.string("remove")])
        XCTAssertEqual(screen.calls, ["menu:menuPicked:remove", "confirm:removeConfirmed:Support.Templates.RepoRemoveText"])
        screen.send("removeConfirmed")
        screen.send("removeConfirmed")
        XCTAssertEqual(screen.calls.last, "remove:" + listUrl)
        XCTAssertEqual(screen.calls.filter { $0.hasPrefix("remove:") }.count, 1)
    }
}

private func entry(_ url: String, _ nativeName: String, _ name: String, _ status: String = "available") -> Value {
    return .record(["url": .string(url), "code": .string(""), "name": .string(name), "nativeName": .string(nativeName), "rtl": .bool(false), "fileName": .string(""), "status": .string(status)])
}

private func repoRecord(preselected: String = "https://t.org/tl_en.txt", languages: [Value]? = nil, extras: [Value] = [entry("https://t.org/tl_tutorial.txt", "Tutorial", "Tutorial")]) -> Value {
    return .record([
        "found": .bool(true),
        "version": .string("1"),
        "sizeText": .string("16 MB"),
        "preselected": .string(preselected),
        "languages": .list(languages ?? [
            entry("https://t.org/tl_en.txt", "English", "English"),
            entry("https://t.org/tl_de.txt", "Deutsch", "German"),
            entry("https://t.org/tl_fa.txt", "Farsi", "Persian", "imported"),
            entry("https://t.org/tl_es.txt", "Espanol", "Spanish", "nameInUse"),
        ]),
        "extras": .list(extras),
    ])
}

final class SupportTemplateRepoPickerFlowTests: XCTestCase {
    private func picker(preselect: Bool) throws -> RepoScreenHarness {
        let screen = try RepoScreenHarness("support.template.repo", state: ["url": .string(listUrl), "preselect": .bool(preselect)])
        XCTAssertEqual(screen.document.title, "Support.Templates.RepoPickTitle")
        XCTAssertEqual(screen.document.meta["analytics"], .string("settings.support.template_repo"))
        XCTAssertEqual(screen.document.meta["done"], .string("Support.Templates.RepoImport"))
        XCTAssertEqual(screen.document.meta["doneState"], .string("doneBar"))
        screen.send("appear")
        screen.push(repoRecord())
        return screen
    }

    private func doneBar(_ screen: RepoScreenHarness) -> (enabled: Bool, loading: Bool) {
        guard case let .record(bar)? = screen.runtime.value(of: "doneBar") else { return (false, false) }
        return (bar["enabled"]?.isTruthy ?? false, bar["loading"]?.isTruthy ?? false)
    }

    private func checked(_ screen: RepoScreenHarness) -> [String] {
        guard case let .list(selected)? = screen.runtime.value(of: "selected") else { return [] }
        return selected.map(\.text)
    }

    func testRowsShowNamesAndWhatCannotBeChosen() throws {
        let screen = try picker(preselect: false)
        let texts = screen.texts
        XCTAssertTrue(texts.contains("Support.Templates.RepoLanguages"))
        XCTAssertTrue(texts.contains("Support.Templates.RepoExtras"))
        XCTAssertTrue(texts.contains("Deutsch"))
        XCTAssertTrue(texts.contains("German"))
        XCTAssertEqual(texts.filter { $0 == "English" }.count, 1)
        XCTAssertTrue(texts.contains("Support.Templates.RepoImported"))
        XCTAssertTrue(texts.contains("Support.Templates.RepoNameInUse"))
        XCTAssertTrue(texts.contains("Tutorial"))
        screen.push(repoRecord(extras: []))
        XCTAssertFalse(screen.texts.contains("Support.Templates.RepoExtras"))
    }

    func testANewRepoPreselectsTheSuggestedLanguage() throws {
        let screen = try picker(preselect: true)
        XCTAssertEqual(checked(screen), ["https://t.org/tl_en.txt"])
        XCTAssertTrue(doneBar(screen).enabled)
        screen.push(repoRecord())
        XCTAssertEqual(checked(screen), ["https://t.org/tl_en.txt"])
        let known = try picker(preselect: false)
        XCTAssertEqual(checked(known), [])
        XCTAssertFalse(doneBar(known).enabled)
    }

    func testTappingTogglesOnlyAvailableRows() throws {
        let screen = try picker(preselect: false)
        try screen.tap("entry.https://t.org/tl_de.txt")
        try screen.tap("entry.https://t.org/tl_tutorial.txt")
        XCTAssertEqual(checked(screen), ["https://t.org/tl_de.txt", "https://t.org/tl_tutorial.txt"])
        XCTAssertTrue(doneBar(screen).enabled)
        try screen.tap("entry.https://t.org/tl_de.txt")
        screen.send("open", [.string("entry.https://t.org/tl_fa.txt")])
        screen.send("open", [.string("entry.https://t.org/tl_es.txt")])
        XCTAssertEqual(checked(screen), ["https://t.org/tl_tutorial.txt"])
    }

    func testImportSendsTheChoiceOnceAndShowsOneNotice() throws {
        let screen = try picker(preselect: true)
        try screen.tap("entry.https://t.org/tl_de.txt")
        screen.send("done")
        screen.send("done")
        XCTAssertTrue(doneBar(screen).loading)
        XCTAssertEqual(screen.calls, ["import:" + listUrl + ":https://t.org/tl_en.txt,https://t.org/tl_de.txt"])
        screen.send("imported", [.list([]), .list([]), .list([]), .bool(true)])
        XCTAssertFalse(doneBar(screen).loading)
        XCTAssertEqual(checked(screen), [])
        XCTAssertEqual(screen.calls.last, "toast:Support.Templates.RepoImportDone")

        try screen.tap("entry.https://t.org/tl_de.txt")
        screen.send("done")
        let failure: Value = .record(["name": .string("tl_de.txt"), "kind": .string("http"), "detail": .string("500")])
        let error: Value = .record(["kind": .string("updateHttp"), "name": .string("tl_en.txt"), "url": .string("https://t.org/tl_en.txt"), "detail": .string("404")])
        screen.send("imported", [.list([failure]), .list([error]), .list([.string("tl_en.txt")]), .bool(true)])
        XCTAssertEqual(screen.calls.last, "alert:Support.Templates.RepoFileError\n\nSupport.Templates.ErrorUpdateHttp\n\nSupport.Templates.Updated")
    }
}
