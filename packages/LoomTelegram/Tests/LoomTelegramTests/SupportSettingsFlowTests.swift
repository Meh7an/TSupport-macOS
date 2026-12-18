// Legacy behaviour (SupportSettingsController, InputDataController on feature/support-mode), each asserted below:
// 1. Title Support.Settings.Title and analytics settings.support; no rows until the stored settings arrive (meta, waits for settings).
// 2. One switch, Send all messages without sound, shows the stored sendAllSilently value (switch follows settings).
// 3. Tapping the switch stores the opposite value through supportSettings.set; later taps follow the updated settings (switch follows settings).
// 4. Opened from settings search with a focus, the screen reveals that row; without a focus it reveals nothing (focus).
// 5. Fix chats order and Hide outgoing-only chats switches store fixChatsOrder and hideChatsWithoutIncomingMessages (chat list switches).
// 6. The period list checks the stored chatLoadPeriod; 1 day and 1 week apply at once, 1 month, 1 year and All ask first and apply only when confirmed; the checked period does nothing (periods).
// 7. Held chats show Load more, which loads from the held time; while loading the row is disabled; with everything loaded there is no row (load more).
// 8. The chatLoadPeriod focus reveals the checked period once the settings arrive (period focus).
// 9. AFTER SENDING checks the stored switchBehavior; another choice stores it through supportSettings.setSwitchBehavior, the checked one does nothing, and the switchBehavior focus reveals the checked row (after sending).
// 10. Auto-download media, Hide profile photos and In-app notifications switches show and store automaticMediaDownload, hideProfilePhotos and inAppNotifications, off when not stored (quiet switches).
// 11. TEMPLATES shows only once templates are started: the autocomplete switch stores templatesAutocomplete, the folder row asks for a folder, Reload shows with a folder and does nothing while reloading, and each file gets a row (templates).
// 12. The templates footer shows the folder info, the last reload's errors instead, and the unavailable-folder text first (templates footer).
// 13. The templatesFolder focus reveals the folder row once the templates arrive (templates focus).
// 14. With a folder, My Templates shows the number of the agent's own templates and opens them; each file row opens that file's templates (template lists).
// 15. A file row's description adds the number of templates edited on this device (edited files).
// 16. With a folder, Template Repos follows Reload, shows the number of saved repos and opens the repos screen; the templatesRepos focus reveals it (template repos).
// 17. Show support tags stores trailingTags; Collapse support tags shows only while tags are on and stores collapseMiddleTags; the footer says what the current setting does (tags).
import XCTest
@testable import LoomCore
import LoomCompiler
import LoomTelegram

final class SupportSettingsFlowTests: XCTestCase {
    private var calls: [String] = []
    private var update: ((Value) -> Void)?
    private var loadUpdate: ((Value) -> Void)?
    private var templatesUpdate: ((Value) -> Void)?

    private static func templates(folder: Bool = true, unavailable: Bool = false, reloading: Bool = false, files: [(String, Int, Bool)] = [], edits: [String: Int] = [:], ownCount: Int = 0, repoCount: Int = 0, errors: [(String, String, String, String)] = []) -> Value {
        return .record([
            "folderPath": folder ? .string("/Users/agent/TEMPLATES") : .null,
            "folderName": .string(folder ? "TEMPLATES" : ""),
            "folderDisplayPath": .string(folder ? "~/TEMPLATES" : ""),
            "folderUnavailable": .bool(unavailable),
            "isReloading": .bool(reloading),
            "files": .list(files.map { .record(["name": .string($0.0), "templateCount": .int($0.1), "hasUrl": .bool($0.2), "editCount": .int(edits[$0.0] ?? 0)]) }),
            "ownTemplateCount": .int(ownCount),
            "repoCount": .int(repoCount),
            "errors": .list(errors.map { .record(["kind": .string($0.0), "name": .string($0.1), "url": .string($0.2), "detail": .string($0.3)]) }),
            "sizeText": .string("16 MB"),
        ])
    }

    private func texts(_ runtime: LoomRuntime) -> [String] {
        var result: [String] = []
        runtime.root.forEachDescendant { element in
            if element.kind == .text {
                result.append(element.style.text)
            }
        }
        return result
    }

    private static func settings(sendAllSilently: Bool = false, fixChatsOrder: Bool = true, hideChatsWithoutIncomingMessages: Bool = false, chatLoadPeriod: Int = 604800, switchBehavior: Int = 1) -> Value {
        return .record([
            "sendAllSilently": .bool(sendAllSilently),
            "fixChatsOrder": .bool(fixChatsOrder),
            "hideChatsWithoutIncomingMessages": .bool(hideChatsWithoutIncomingMessages),
            "chatLoadPeriod": .int(chatLoadPeriod),
            "switchBehavior": .int(switchBehavior),
        ])
    }

    private func makeRuntime(settings: Value?, loadState: Value? = nil, templates: Value? = nil, focus: String = "") throws -> LoomRuntime {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let source = try String(contentsOf: root.appendingPathComponent("SupportUI/Sources/SupportUI/Loom/support.settings.loom"), encoding: .utf8)
        let libraries = LoomTelegramLibraries.registry()
        libraries.implementSource("supportSettings.settings") { [unowned self] _, _, update in
            self.update = update
            if let settings {
                update(settings)
            }
            return {}
        }
        libraries.implementSource("supportSettings.loadState") { [unowned self] _, _, update in
            self.loadUpdate = update
            if let loadState {
                update(loadState)
            }
            return {}
        }
        libraries.implementAction("supportSettings.set") { [unowned self] args, _ in
            self.calls.append("set:" + args[0].text + ":" + (args[1].isTruthy ? "on" : "off"))
        }
        libraries.implementAction("supportSettings.setPeriod") { [unowned self] args, _ in
            self.calls.append("period:" + args[0].text)
        }
        libraries.implementAction("supportSettings.setSwitchBehavior") { [unowned self] args, _ in
            self.calls.append("behavior:" + args[0].text)
        }
        libraries.implementAction("supportSettings.loadMore") { [unowned self] args, _ in
            self.calls.append("loadMore:" + args[0].text)
        }
        libraries.implementSource("supportSettings.templates") { [unowned self] _, _, update in
            self.templatesUpdate = update
            if let templates {
                update(templates)
            }
            return {}
        }
        libraries.implementAction("supportSettings.chooseTemplatesFolder") { [unowned self] _, _ in
            self.calls.append("chooseFolder")
        }
        libraries.implementAction("supportSettings.reloadTemplates") { [unowned self] _, _ in
            self.calls.append("reload")
        }
        libraries.implementAction("ui.confirm") { [unowned self] args, _ in
            self.calls.append("confirm:" + args[0].text + ":" + args[1].text)
        }
        libraries.implementAction("ui.reveal") { [unowned self] args, _ in
            self.calls.append("reveal:" + args[0].text)
        }
        libraries.implementAction("ui.push") { [unowned self] args, _ in
            guard args.count > 1, case let .record(state) = args[1] else {
                self.calls.append("push:" + args[0].text)
                return
            }
            self.calls.append("push:" + args[0].text + ":" + (state["kind"]?.text ?? "") + ":" + (state["file"]?.text ?? ""))
        }
        let document = try Document(data: LoomCompiler.compile(source, prelude: LoomPrelude.telegram, libraries: libraries, trust: .app).encoded())
        XCTAssertEqual(document.title, "Support.Settings.Title")
        XCTAssertEqual(document.meta["analytics"], .string("settings.support"))
        let runtime = LoomRuntime(document: document, libraries: libraries, trust: .app)
        runtime.set("focus", .string(focus))
        runtime.activateSources()
        _ = runtime.flush()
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

    private func tap(_ runtime: LoomRuntime, _ id: String) throws {
        let element = try XCTUnwrap(find(runtime, id), id)
        runtime.perform(action: try XCTUnwrap(element.style.onTap), on: element)
        _ = runtime.flush()
    }

    func testNoRowsUntilTheSettingsArrive() throws {
        let runtime = try makeRuntime(settings: nil)
        XCTAssertNil(find(runtime, "sendAllSilently"))
        XCTAssertNil(find(runtime, "period.604800"))
        XCTAssertTrue(runtime.handle("toggle", [.string("sendAllSilently")]))
        XCTAssertTrue(runtime.handle("open", [.string("period.86400")]))
        XCTAssertEqual(calls, [])
        update?(Self.settings())
        _ = runtime.flush()
        XCTAssertNotNil(find(runtime, "sendAllSilently"))
        XCTAssertNotNil(find(runtime, "period.604800"))
    }

    func testSwitchFollowsTheStoredSettings() throws {
        let runtime = try makeRuntime(settings: Self.settings())
        try tap(runtime, "sendAllSilently")
        XCTAssertEqual(calls, ["set:sendAllSilently:on"])
        update?(Self.settings(sendAllSilently: true))
        _ = runtime.flush()
        try tap(runtime, "sendAllSilently")
        XCTAssertEqual(calls, ["set:sendAllSilently:on", "set:sendAllSilently:off"])
    }

    func testChatListSwitchesStoreTheirKeys() throws {
        let runtime = try makeRuntime(settings: Self.settings())
        try tap(runtime, "fixChatsOrder")
        try tap(runtime, "hideChatsWithoutIncomingMessages")
        XCTAssertEqual(calls, ["set:fixChatsOrder:off", "set:hideChatsWithoutIncomingMessages:on"])
        update?(Self.settings(fixChatsOrder: false, hideChatsWithoutIncomingMessages: true))
        _ = runtime.flush()
        try tap(runtime, "fixChatsOrder")
        try tap(runtime, "hideChatsWithoutIncomingMessages")
        XCTAssertEqual(calls, ["set:fixChatsOrder:off", "set:hideChatsWithoutIncomingMessages:on", "set:fixChatsOrder:on", "set:hideChatsWithoutIncomingMessages:off"])
    }

    func testQuietSwitchesStoreTheirKeys() throws {
        let runtime = try makeRuntime(settings: Self.settings())
        try tap(runtime, "automaticMediaDownload")
        try tap(runtime, "hideProfilePhotos")
        try tap(runtime, "inAppNotifications")
        XCTAssertEqual(calls, ["set:automaticMediaDownload:on", "set:hideProfilePhotos:on", "set:inAppNotifications:on"])
        update?(.record([
            "automaticMediaDownload": .bool(true),
            "hideProfilePhotos": .bool(true),
            "inAppNotifications": .bool(true),
            "chatLoadPeriod": .int(604800),
            "switchBehavior": .int(1),
        ]))
        _ = runtime.flush()
        calls = []
        try tap(runtime, "automaticMediaDownload")
        try tap(runtime, "hideProfilePhotos")
        try tap(runtime, "inAppNotifications")
        XCTAssertEqual(calls, ["set:automaticMediaDownload:off", "set:hideProfilePhotos:off", "set:inAppNotifications:off"])
    }

    func testTagSwitchesStoreTheirKeysAndCollapseFollowsShow() throws {
        let runtime = try makeRuntime(settings: Self.settings())
        XCTAssertNotNil(find(runtime, "trailingTags"))
        XCTAssertNil(find(runtime, "collapseMiddleTags"))
        XCTAssertTrue(texts(runtime).contains("Support.Tags.InfoOff"))
        try tap(runtime, "trailingTags")
        XCTAssertEqual(calls, ["set:trailingTags:on"])
        update?(.record([
            "trailingTags": .bool(true),
            "collapseMiddleTags": .bool(true),
            "chatLoadPeriod": .int(604800),
            "switchBehavior": .int(1),
        ]))
        _ = runtime.flush()
        XCTAssertTrue(texts(runtime).contains("Support.Tags.Info"))
        XCTAssertFalse(texts(runtime).contains("Support.Tags.InfoOff"))
        calls = []
        try tap(runtime, "collapseMiddleTags")
        try tap(runtime, "trailingTags")
        XCTAssertEqual(calls, ["set:collapseMiddleTags:off", "set:trailingTags:off"])
    }

    func testFocusRevealsTheShowTagsRow() throws {
        let runtime = try makeRuntime(settings: Self.settings(), focus: "trailingTags")
        XCTAssertTrue(runtime.handle("appear"))
        XCTAssertEqual(calls, ["reveal:trailingTags"])
    }

    func testShortPeriodsApplyAtOnceAndTheCheckedOneDoesNothing() throws {
        let runtime = try makeRuntime(settings: Self.settings(chatLoadPeriod: 604800))
        try tap(runtime, "period.604800")
        XCTAssertEqual(calls, [])
        try tap(runtime, "period.86400")
        XCTAssertEqual(calls, ["period:86400"])
        update?(Self.settings(chatLoadPeriod: 0))
        _ = runtime.flush()
        try tap(runtime, "period.604800")
        XCTAssertEqual(calls, ["period:86400", "period:604800"])
    }

    func testLongPeriodsAskFirstAndApplyOnlyWhenConfirmed() throws {
        let runtime = try makeRuntime(settings: Self.settings(chatLoadPeriod: 604800))
        try tap(runtime, "period.2592000")
        XCTAssertEqual(calls, ["confirm:periodConfirmed:Support.ChatLoading.MonthTitle"])
        calls = []
        try tap(runtime, "period.31536000")
        XCTAssertEqual(calls, ["confirm:periodConfirmed:Support.ChatLoading.YearTitle"])
        calls = []
        try tap(runtime, "period.0")
        XCTAssertEqual(calls, ["confirm:periodConfirmed:Support.ChatLoading.AllTitle"])
        XCTAssertTrue(runtime.handle("periodConfirmed"))
        _ = runtime.flush()
        XCTAssertEqual(calls, ["confirm:periodConfirmed:Support.ChatLoading.AllTitle", "period:0"])
        XCTAssertTrue(runtime.handle("periodConfirmed"))
        _ = runtime.flush()
        XCTAssertEqual(calls, ["confirm:periodConfirmed:Support.ChatLoading.AllTitle", "period:0"])
    }

    func testLoadMoreFollowsTheLoadState() throws {
        let runtime = try makeRuntime(settings: Self.settings(), loadState: .record(["state": .string("allLoaded"), "holeTimestamp": .null]))
        XCTAssertNil(find(runtime, "loadMore"))
        loadUpdate?(.record(["state": .string("loading"), "holeTimestamp": .null]))
        _ = runtime.flush()
        XCTAssertNotNil(find(runtime, "loadMore"))
        XCTAssertTrue(runtime.handle("open", [.string("loadMore")]))
        XCTAssertEqual(calls, [])
        loadUpdate?(.record(["state": .string("held"), "holeTimestamp": .int(1700000000)]))
        _ = runtime.flush()
        try tap(runtime, "loadMore")
        XCTAssertEqual(calls, ["loadMore:1700000000"])
    }

    func testFocusRevealsTheRowOnAppear() throws {
        let focused = try makeRuntime(settings: Self.settings(), focus: "sendAllSilently")
        XCTAssertTrue(focused.handle("appear"))
        XCTAssertEqual(calls, ["reveal:sendAllSilently"])
        calls = []
        let plain = try makeRuntime(settings: Self.settings())
        XCTAssertTrue(plain.handle("appear"))
        XCTAssertEqual(calls, [])
    }

    func testPeriodFocusRevealsTheCheckedPeriodOnceTheSettingsArrive() throws {
        let runtime = try makeRuntime(settings: nil, focus: "chatLoadPeriod")
        XCTAssertTrue(runtime.handle("appear"))
        XCTAssertEqual(calls, [])
        update?(Self.settings(chatLoadPeriod: 2592000))
        _ = runtime.flush()
        XCTAssertEqual(calls, ["reveal:period.2592000"])
        update?(Self.settings(chatLoadPeriod: 86400))
        _ = runtime.flush()
        XCTAssertEqual(calls, ["reveal:period.2592000"])
    }

    func testAfterSendingChecksTheStoredBehaviorAndStoresANewOne() throws {
        let runtime = try makeRuntime(settings: Self.settings(switchBehavior: 1))
        XCTAssertNotNil(find(runtime, "afterSending.0"))
        XCTAssertNotNil(find(runtime, "afterSending.2"))
        try tap(runtime, "afterSending.1")
        XCTAssertEqual(calls, [])
        try tap(runtime, "afterSending.0")
        XCTAssertEqual(calls, ["behavior:0"])
        update?(Self.settings(switchBehavior: 0))
        _ = runtime.flush()
        try tap(runtime, "afterSending.0")
        try tap(runtime, "afterSending.2")
        XCTAssertEqual(calls, ["behavior:0", "behavior:2"])
    }

    func testAfterSendingFocusRevealsTheCheckedBehavior() throws {
        let runtime = try makeRuntime(settings: Self.settings(switchBehavior: 2), focus: "switchBehavior")
        XCTAssertTrue(runtime.handle("appear"))
        XCTAssertEqual(calls, ["reveal:afterSending.2"])
    }

    func testTemplatesSectionWaitsForTheTemplates() throws {
        let runtime = try makeRuntime(settings: Self.settings())
        XCTAssertNil(find(runtime, "templatesAutocomplete"))
        XCTAssertNil(find(runtime, "templatesFolder"))
        templatesUpdate?(Self.templates(folder: false))
        _ = runtime.flush()
        XCTAssertNotNil(find(runtime, "templatesAutocomplete"))
        XCTAssertNotNil(find(runtime, "templatesFolder"))
        XCTAssertNil(find(runtime, "templatesReload"))
        XCTAssertTrue(texts(runtime).contains("Support.Templates.ChooseFolder"))
        try tap(runtime, "templatesAutocomplete")
        try tap(runtime, "templatesFolder")
        XCTAssertEqual(calls, ["set:templatesAutocomplete:on", "chooseFolder"])
    }

    func testReloadShowsWithAFolderAndWaitsWhileReloading() throws {
        let runtime = try makeRuntime(settings: Self.settings(), templates: Self.templates(files: [("tl_a.txt", 3, true), ("tl_b.txt", 1, false)]))
        XCTAssertNotNil(find(runtime, "templatesFile.tl_a.txt"))
        XCTAssertNotNil(find(runtime, "templatesFile.tl_b.txt"))
        XCTAssertTrue(texts(runtime).contains("TEMPLATES"))
        XCTAssertTrue(texts(runtime).contains("~/TEMPLATES"))
        try tap(runtime, "templatesReload")
        XCTAssertEqual(calls, ["reload"])
        templatesUpdate?(Self.templates(reloading: true, files: [("tl_a.txt", 3, true)]))
        _ = runtime.flush()
        XCTAssertNil(find(runtime, "templatesFile.tl_b.txt"))
        XCTAssertTrue(runtime.handle("open", [.string("templatesReload")]))
        _ = runtime.flush()
        XCTAssertEqual(calls, ["reload"])
        XCTAssertTrue(texts(runtime).contains("Support.Templates.Reloading"))
    }

    func testTemplatesFooterShowsInfoErrorsOrTheUnavailableFolder() throws {
        let runtime = try makeRuntime(settings: Self.settings(), templates: Self.templates())
        XCTAssertTrue(texts(runtime).contains("Support.Templates.FolderInfo"))
        templatesUpdate?(Self.templates(errors: [("updateHttp", "tl_a.txt", "https://x", "404"), ("unreadable", "tl_b.txt", "", "")]))
        _ = runtime.flush()
        XCTAssertTrue(texts(runtime).contains("Support.Templates.LastReload"))
        XCTAssertFalse(texts(runtime).contains("Support.Templates.FolderInfo"))
        templatesUpdate?(Self.templates(folder: false, unavailable: true))
        _ = runtime.flush()
        XCTAssertTrue(texts(runtime).contains("Support.Templates.ErrorFolder\n\nSupport.Templates.FolderInfo"))
    }

    func testMyTemplatesAndFileRowsOpenTheirLists() throws {
        let runtime = try makeRuntime(settings: Self.settings(), templates: Self.templates(folder: false))
        XCTAssertNil(find(runtime, "templatesOwn"))
        XCTAssertTrue(runtime.handle("open", [.string("templatesOwn")]))
        _ = runtime.flush()
        XCTAssertEqual(calls, [])
        templatesUpdate?(Self.templates(files: [("tl_a.txt", 3, true)]))
        _ = runtime.flush()
        XCTAssertNotNil(find(runtime, "templatesOwn"))
        XCTAssertTrue(texts(runtime).contains("Support.Templates.MyTemplates"))
        XCTAssertFalse(texts(runtime).contains("2"))
        templatesUpdate?(Self.templates(files: [("tl_a.txt", 3, true)], ownCount: 2))
        _ = runtime.flush()
        XCTAssertTrue(texts(runtime).contains("2"))
        try tap(runtime, "templatesOwn")
        try tap(runtime, "templatesFile.tl_a.txt")
        XCTAssertEqual(calls, ["push:support.templates:own:", "push:support.templates:file:tl_a.txt"])
    }

    func testTemplateReposFollowsReloadAndOpensTheRepos() throws {
        let runtime = try makeRuntime(settings: Self.settings(), templates: Self.templates(folder: false), focus: "templatesRepos")
        XCTAssertTrue(runtime.handle("appear"))
        XCTAssertNil(find(runtime, "templatesRepos"))
        XCTAssertTrue(runtime.handle("open", [.string("templatesRepos")]))
        _ = runtime.flush()
        XCTAssertEqual(calls, ["reveal:templatesRepos"])
        templatesUpdate?(Self.templates(files: [("tl_a.txt", 3, true)]))
        _ = runtime.flush()
        XCTAssertNotNil(find(runtime, "templatesRepos"))
        let titles = texts(runtime)
        let reload = try XCTUnwrap(titles.firstIndex(of: "Support.Templates.Reload"))
        XCTAssertEqual(titles.firstIndex(of: "Support.Templates.Repos"), reload + 1)
        XCTAssertFalse(titles.contains("3"))
        templatesUpdate?(Self.templates(files: [("tl_a.txt", 3, true)], repoCount: 3))
        _ = runtime.flush()
        XCTAssertEqual(texts(runtime)[reload + 2], "3")
        try tap(runtime, "templatesRepos")
        XCTAssertEqual(calls, ["reveal:templatesRepos", "push:support.template.repos"])
    }

    func testFileRowsCountTheirEdits() throws {
        let runtime = try makeRuntime(settings: Self.settings(), templates: Self.templates(files: [("tl_a.txt", 3, false), ("tl_b.txt", 2, true)]))
        XCTAssertFalse(texts(runtime).contains(where: { $0.contains("Support.Templates.FileInfoEdited") }))
        templatesUpdate?(Self.templates(files: [("tl_a.txt", 3, false), ("tl_b.txt", 2, true)], edits: ["tl_a.txt": 1, "tl_b.txt": 2]))
        _ = runtime.flush()
        XCTAssertTrue(texts(runtime).contains("Support.Templates.FileInfoEdited"))
        XCTAssertTrue(texts(runtime).contains("Support.Templates.FileInfoEditedUrl"))
    }

    func testTemplatesFolderFocusRevealsTheRowOnceTheTemplatesArrive() throws {
        let runtime = try makeRuntime(settings: Self.settings(), focus: "templatesFolder")
        XCTAssertTrue(runtime.handle("appear"))
        XCTAssertEqual(calls, ["reveal:templatesFolder"])
        XCTAssertNil(find(runtime, "templatesFolder"))
        templatesUpdate?(Self.templates())
        _ = runtime.flush()
        XCTAssertNotNil(find(runtime, "templatesFolder"))
    }
}
