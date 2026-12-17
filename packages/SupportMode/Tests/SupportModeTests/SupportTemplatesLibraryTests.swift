import XCTest
import SwiftSignalKit
@testable import SupportTemplates
@testable import SupportMode

private let englishTexts: [SupportTemplatesTextKey: String] = [
    .errorWrongName: "'{name}' is not named tl_*.txt.",
    .errorNotText: "'{name}' is not UTF-8 text.",
    .errorNoTemplates: "'{name}' has no {URL} and no {QUESTION}.",
    .errorTooLarge: "'{name}' is larger than {size}.",
    .errorImport: "Could not import '{name}'.",
    .errorUnreadable: "Couldn't open '{name}' for reading!",
    .errorInvalidUrl: "Template update failed for '{name}': cannot fetch '{url}'.",
    .errorUpdateNetwork: "Template update failed for '{name}', url '{url}': {reason}",
    .errorUpdateNoData: "Template update failed for '{name}', url '{url}': no data",
    .errorUpdateHttp: "Template update failed for '{name}', url '{url}': HTTP {status}.",
    .errorUpdateTooLarge: "Template update failed for '{name}', url '{url}': the file is larger than {size}.",
    .errorUpdateNotText: "Template update failed for '{name}', url '{url}': the downloaded file is not UTF-8 text.",
    .errorUpdateNoTemplates: "Template update failed for '{name}', url '{url}': the downloaded file has no templates.",
    .errorSave: "Template update failed for '{name}': could not save the file.",
    .noticeTitle: "Template file '{name}' updated!",
    .noticeAdded: "-------- Added --------",
    .noticeModified: "-------- Modified --------",
    .noticeRemoved: "-------- Removed --------",
    .noticeQuestion: "Q: {question}",
    .noticeKeys: "K: {keys}",
    .noticeAnswer: "A: {answer}",
    .noticeOldFile: "(old file saved at '{name}.old')",
    .fileErrorWrongName: "The name must start with tl_, end with .txt and contain no slashes.",
    .fileErrorNameTaken: "A template file with this name already exists.",
    .fileErrorMissing: "This template file is no longer on this device.",
    .fileErrorInvalidUrl: "Could not download the file: it is not an http or https URL.",
    .fileErrorNetwork: "Could not download the file: {reason}",
    .fileErrorNoData: "Could not download the file: no data",
    .fileErrorHttp: "Could not download the file: HTTP {status}.",
    .fileErrorTooLarge: "Could not download the file: the file is larger than {size}.",
    .fileErrorNotText: "The file at this URL is not UTF-8 text.",
    .fileErrorNoTemplates: "The file at this URL has no templates.",
    .fileErrorSave: "Could not save the template file.",
    .reloaded: "Templates reloaded!",
    .updated: "Updated: {files}. The changes are in the Telegram chat.",
]

private let texts = SupportTemplatesTexts(text: { englishTexts[$0]! }, sizeText: "16 MB")

final class SupportTemplatesTextsTests: XCTestCase {
    func testEveryKeyHasEnglishText() {
        XCTAssertEqual(Set(englishTexts.keys), Set(SupportTemplatesTextKey.allCases))
    }

    func testErrorsFollowTheIosTexts() {
        XCTAssertEqual(texts.error(.file(name: "tl_a.txt", problem: .tooLarge)), "'tl_a.txt' is larger than 16 MB.")
        XCTAssertEqual(texts.error(.file(name: "tl_a.txt", problem: .noTemplates)), "'tl_a.txt' has no {URL} and no {QUESTION}.")
        XCTAssertEqual(texts.error(.unreadable(name: "tl_a.txt")), "Couldn't open 'tl_a.txt' for reading!")
        XCTAssertEqual(texts.error(.invalidUrl(name: "tl_a.txt", url: "ftp://x")), "Template update failed for 'tl_a.txt': cannot fetch 'ftp://x'.")
        XCTAssertEqual(texts.error(.updateFailed(name: "tl_a.txt", url: "https://x", problem: .fetch(.http(404)))), "Template update failed for 'tl_a.txt', url 'https://x': HTTP 404.")
        XCTAssertEqual(texts.error(.updateFailed(name: "tl_a.txt", url: "https://x", problem: .fetch(.network("offline")))), "Template update failed for 'tl_a.txt', url 'https://x': offline")
        XCTAssertEqual(texts.error(.updateFailed(name: "tl_a.txt", url: "https://x", problem: .fetch(.tooLarge))), "Template update failed for 'tl_a.txt', url 'https://x': the file is larger than 16 MB.")
        XCTAssertEqual(texts.error(.updateFailed(name: "tl_a.txt", url: "https://x", problem: .noTemplates)), "Template update failed for 'tl_a.txt', url 'https://x': the downloaded file has no templates.")
        XCTAssertEqual(texts.error(.saveFailed(name: "tl_a.txt")), "Template update failed for 'tl_a.txt': could not save the file.")
    }

    func testNoticeListsAddedModifiedAndRemoved() {
        var delta = SupportTemplatesDelta()
        delta.added = [SupportTemplatesQuestion(question: "New", originalKeys: ["n", "new one"], value: "  New answer\n")]
        delta.changed = [SupportTemplatesQuestion(question: "Changed", originalKeys: ["c"], value: "Changed answer")]
        delta.removed = [SupportTemplatesQuestion(question: "Gone", originalKeys: [], value: "x")]
        XCTAssertEqual(texts.notice(fileName: "tl_main.txt", delta: delta), "Template file 'tl_main.txt' updated!\n\n-------- Added --------\n\nQ: New\nK: n, new one\nA: New answer\n\n-------- Modified --------\n\nQ: Changed\nA: Changed answer\n\n-------- Removed --------\n\nQ: Gone\n\n(old file saved at 'tl_main.txt.old')")
        XCTAssertEqual(texts.noticeParts(fileName: "tl_main.txt", delta: delta).count, 1)
    }

    func testReloadSummaryIsAToastWithoutErrorsAndAnAlertWithThem() {
        XCTAssertEqual(texts.reloadSummary(SupportTemplatesReloadResult(errors: [], updatedFiles: [])), .toast("Templates reloaded!"))
        XCTAssertEqual(texts.reloadSummary(SupportTemplatesReloadResult(errors: [], updatedFiles: ["tl_a.txt", "tl_b.txt"])), .toast("Templates reloaded! Updated: tl_a.txt, tl_b.txt. The changes are in the Telegram chat."))
        XCTAssertEqual(texts.reloadSummary(SupportTemplatesReloadResult(errors: [.unreadable(name: "tl_a.txt")], updatedFiles: ["tl_b.txt"])), .alert("Couldn't open 'tl_a.txt' for reading!\n\nUpdated: tl_b.txt. The changes are in the Telegram chat."))
    }

    func testFileChangeErrors() {
        XCTAssertEqual(texts.fileChangeError(.wrongName), "The name must start with tl_, end with .txt and contain no slashes.")
        XCTAssertEqual(texts.fileChangeError(.nameTaken), "A template file with this name already exists.")
        XCTAssertEqual(texts.fileChangeError(.fetch(.http(404))), "Could not download the file: HTTP 404.")
        XCTAssertEqual(texts.fileChangeError(.fetch(.network("offline"))), "Could not download the file: offline")
        XCTAssertEqual(texts.fileChangeError(.fetch(.tooLarge)), "Could not download the file: the file is larger than 16 MB.")
        XCTAssertEqual(texts.fileChangeError(.notText), "The file at this URL is not UTF-8 text.")
        XCTAssertEqual(texts.fileChangeError(.saveFailed), "Could not save the template file.")
    }
}

final class SupportTemplatesRecordsTests: XCTestCase {
    func testErrorRecordsCarryTheRawFields() {
        XCTAssertEqual(supportTemplatesErrorRecord(.file(name: "tl_a.txt", problem: .tooLarge)), SupportTemplatesErrorRecord(kind: "tooLarge", name: "tl_a.txt", url: "", detail: ""))
        XCTAssertEqual(supportTemplatesErrorRecord(.unreadable(name: "tl_a.txt")), SupportTemplatesErrorRecord(kind: "unreadable", name: "tl_a.txt", url: "", detail: ""))
        XCTAssertEqual(supportTemplatesErrorRecord(.invalidUrl(name: "tl_a.txt", url: "ftp://x")), SupportTemplatesErrorRecord(kind: "invalidUrl", name: "tl_a.txt", url: "ftp://x", detail: ""))
        XCTAssertEqual(supportTemplatesErrorRecord(.updateFailed(name: "tl_a.txt", url: "https://x", problem: .fetch(.http(404)))), SupportTemplatesErrorRecord(kind: "updateHttp", name: "tl_a.txt", url: "https://x", detail: "404"))
        XCTAssertEqual(supportTemplatesErrorRecord(.updateFailed(name: "tl_a.txt", url: "https://x", problem: .fetch(.network("offline")))), SupportTemplatesErrorRecord(kind: "updateNetwork", name: "tl_a.txt", url: "https://x", detail: "offline"))
        XCTAssertEqual(supportTemplatesErrorRecord(.updateFailed(name: "tl_a.txt", url: "https://x", problem: .notText)), SupportTemplatesErrorRecord(kind: "updateNotText", name: "tl_a.txt", url: "https://x", detail: ""))
        XCTAssertEqual(supportTemplatesErrorRecord(.saveFailed(name: "tl_a.txt")), SupportTemplatesErrorRecord(kind: "save", name: "tl_a.txt", url: "", detail: ""))
    }

    func testFileChangeErrorRecordsCarryTheRawFields() {
        XCTAssertEqual(supportTemplatesFileChangeErrorRecord(.wrongName), SupportTemplatesFileChangeErrorRecord(kind: "wrongName", detail: ""))
        XCTAssertEqual(supportTemplatesFileChangeErrorRecord(.fileMissing), SupportTemplatesFileChangeErrorRecord(kind: "missing", detail: ""))
        XCTAssertEqual(supportTemplatesFileChangeErrorRecord(.fetch(.http(404))), SupportTemplatesFileChangeErrorRecord(kind: "http", detail: "404"))
        XCTAssertEqual(supportTemplatesFileChangeErrorRecord(.fetch(.network("offline"))), SupportTemplatesFileChangeErrorRecord(kind: "network", detail: "offline"))
        XCTAssertEqual(supportTemplatesFileChangeErrorRecord(.fetch(.tooLarge)), SupportTemplatesFileChangeErrorRecord(kind: "tooLarge", detail: ""))
        XCTAssertEqual(supportTemplatesFileChangeErrorRecord(.noTemplates), SupportTemplatesFileChangeErrorRecord(kind: "noTemplates", detail: ""))
        XCTAssertEqual(supportTemplatesFileChangeErrorRecord(.saveFailed), SupportTemplatesFileChangeErrorRecord(kind: "save", detail: ""))
    }
}

final class SupportTemplatesFolderTests: XCTestCase {
    private var root: URL!

    override func setUp() {
        super.setUp()
        self.root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: self.root, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: self.root)
        super.tearDown()
    }

    func testPathsStayInsideTheAccountFolder() {
        let paths = SupportTemplatesLibraryPaths(accountBasePath: "/a/account-1")
        XCTAssertEqual(paths.dataPath, "/a/account-1/support-templates")
        XCTAssertEqual(paths.bookmarkPath, "/a/account-1/support-templates/folder.bookmark")
    }

    func testSecurityScopedBookmarkResolvesOutsideTheSandbox() throws {
        let folder = self.root.appendingPathComponent("TEMPLATES")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let bookmark = try supportTemplatesFolderBookmark(for: folder)
        let resolved = try XCTUnwrap(supportTemplatesResolveFolder(bookmark))
        XCTAssertEqual(resolved.url.resolvingSymlinksInPath().path, folder.resolvingSymlinksInPath().path)
        let started = resolved.url.startAccessingSecurityScopedResource()
        if started {
            resolved.url.stopAccessingSecurityScopedResource()
        }
    }

    func testBrokenBookmarkDoesNotResolve() {
        XCTAssertNil(supportTemplatesResolveFolder(Data("not a bookmark".utf8)))
    }

    func testOnlyTemplateFileNamesAreWatched() {
        XCTAssertEqual(supportTemplatesFileNames(in: ["tl_main.txt", "TL_Main.TXT", "tl_main.txt.old", "edits.json", ".DS_Store"]), ["tl_main.txt", "TL_Main.TXT"])
    }

    private func watch(_ changed: XCTestExpectation) throws -> SupportTemplatesFolderWatcher {
        let watcher = try XCTUnwrap(SupportTemplatesFolderWatcher(path: self.root.path, latency: 0.1, changed: {
            changed.fulfill()
        }))
        let settled = self.expectation(description: "settled")
        DispatchQueue.main.async {
            settled.fulfill()
        }
        self.wait(for: [settled], timeout: 1.0)
        return watcher
    }

    func testWatcherReportsANewTemplateFile() throws {
        let changed = self.expectation(description: "changed")
        changed.assertForOverFulfill = false
        let watcher = try self.watch(changed)
        try Data("{QUESTION}\nA\n{VALUE}\nB".utf8).write(to: self.root.appendingPathComponent("tl_main.txt"))
        self.wait(for: [changed], timeout: 10.0)
        _ = watcher
    }

    func testWatcherReportsAnInPlaceEdit() throws {
        let file = self.root.appendingPathComponent("tl_main.txt")
        try Data("{QUESTION}\nA\n{VALUE}\nB".utf8).write(to: file)
        let changed = self.expectation(description: "changed")
        changed.assertForOverFulfill = false
        let watcher = try self.watch(changed)
        let handle = try FileHandle(forWritingTo: file)
        handle.seekToEndOfFile()
        handle.write(Data("\nmore".utf8))
        handle.closeFile()
        self.wait(for: [changed], timeout: 10.0)
        _ = watcher
    }

    func testWatcherReportsAnAtomicReplace() throws {
        let file = self.root.appendingPathComponent("tl_main.txt")
        try Data("{QUESTION}\nA\n{VALUE}\nB".utf8).write(to: file)
        let changed = self.expectation(description: "changed")
        changed.assertForOverFulfill = false
        let watcher = try self.watch(changed)
        try Data("{QUESTION}\nA\n{VALUE}\nC".utf8).write(to: file, options: .atomic)
        self.wait(for: [changed], timeout: 10.0)
        _ = watcher
    }

    func testWatcherIgnoresOtherFiles() throws {
        let changed = self.expectation(description: "changed")
        changed.isInverted = true
        let watcher = try self.watch(changed)
        try Data("{}".utf8).write(to: self.root.appendingPathComponent("edits.json"))
        try Data("x".utf8).write(to: self.root.appendingPathComponent("tl_main.txt.old"))
        self.wait(for: [changed], timeout: 1.0)
        _ = watcher
    }
}

final class SupportTemplatesLibraryTests: XCTestCase {
    private var root: URL!
    private var folder: URL!
    private var paths: SupportTemplatesLibraryPaths!

    override func setUp() {
        super.setUp()
        self.root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        self.folder = self.root.appendingPathComponent("TEMPLATES")
        try! FileManager.default.createDirectory(at: self.folder, withIntermediateDirectories: true)
        self.paths = SupportTemplatesLibraryPaths(accountBasePath: self.root.appendingPathComponent("account").path)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: self.root)
        super.tearDown()
    }

    private func makeLibrary(watchesFolder: Bool = false) -> SupportTemplatesLibrary {
        return SupportTemplatesLibrary(paths: self.paths, watchesFolder: watchesFolder, makeManager: { folderPath, dataPath in
            return SupportTemplatesManager(folderPath: folderPath, dataPath: dataPath, fetch: { _, completion in
                completion(.failure(.noData))
            }, notify: { _, _ in
            }, log: { _ in
            })
        })
    }

    private func place(_ name: String, _ text: String) {
        try! Data(text.utf8).write(to: self.folder.appendingPathComponent(name))
    }

    private func waitForState(_ library: SupportTemplatesLibrary, _ predicate: @escaping (SupportTemplatesLibraryState) -> Bool) {
        let done = self.expectation(description: "state")
        done.assertForOverFulfill = false
        let disposable = library.state.start(next: { state in
            if predicate(state) {
                done.fulfill()
            }
        })
        self.wait(for: [done], timeout: 10.0)
        disposable.dispose()
    }

    private func reload(_ library: SupportTemplatesLibrary) -> SupportTemplatesReloadResult? {
        let done = self.expectation(description: "reload")
        var result: SupportTemplatesReloadResult?
        library.reload(completion: {
            result = $0
            done.fulfill()
        })
        self.wait(for: [done], timeout: 10.0)
        return result
    }

    func testWithoutAFolderThereIsNoManagerAndReloadHasNoResult() {
        let library = self.makeLibrary()
        library.start()
        XCTAssertNil(library.manager)
        XCTAssertNil(library.templates)
        XCTAssertEqual(library.currentState, SupportTemplatesLibraryState())
        XCTAssertNil(self.reload(library))
    }

    func testChosenFolderLoadsAndIsKeptAcrossARelaunch() {
        self.place("tl_one.txt", "{QUESTION}\nA\n{KEYS}\nka\n{VALUE}\nB")
        let library = self.makeLibrary()
        XCTAssertTrue(library.chooseFolder(self.folder))
        XCTAssertEqual(library.currentState.folderPath, self.folder.path)
        self.waitForState(library, { $0.templates?.files.map(\.name) == ["tl_one.txt"] && $0.templates?.isReloading == false })
        XCTAssertEqual(library.templates?.matchExact("ka")?.question.value, "B")
        XCTAssertTrue(FileManager.default.fileExists(atPath: self.paths.bookmarkPath))

        let relaunched = self.makeLibrary()
        relaunched.start()
        XCTAssertEqual(relaunched.currentState.folderPath.map { URL(fileURLWithPath: $0).resolvingSymlinksInPath().path }, self.folder.resolvingSymlinksInPath().path)
        self.waitForState(relaunched, { $0.templates?.files.map(\.name) == ["tl_one.txt"] })
        XCTAssertEqual(relaunched.templates?.matchExact("ka")?.question.value, "B")
    }

    func testAnUnreadableBookmarkMarksTheFolderUnavailable() throws {
        try FileManager.default.createDirectory(atPath: self.paths.dataPath, withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: URL(fileURLWithPath: self.paths.bookmarkPath))
        let library = self.makeLibrary()
        library.start()
        XCTAssertNil(library.manager)
        XCTAssertEqual(library.currentState, SupportTemplatesLibraryState(folderUnavailable: true))
    }

    func testChoosingAnotherFolderSwitchesTheTemplates() throws {
        self.place("tl_one.txt", "{QUESTION}\nA\n{KEYS}\nka\n{VALUE}\nB")
        let other = self.root.appendingPathComponent("OTHER")
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        try Data("{QUESTION}\nC\n{KEYS}\nkc\n{VALUE}\nD".utf8).write(to: other.appendingPathComponent("tl_two.txt"))
        let library = self.makeLibrary()
        library.chooseFolder(self.folder)
        self.waitForState(library, { $0.templates?.files.map(\.name) == ["tl_one.txt"] })
        library.chooseFolder(other)
        self.waitForState(library, { $0.templates?.files.map(\.name) == ["tl_two.txt"] })
        XCTAssertNil(library.templates?.matchExact("ka"))
        XCTAssertEqual(library.templates?.matchExact("kc")?.question.value, "D")
    }

    func testAChangedFileIsReadAgainByTheWatcher() {
        self.place("tl_one.txt", "{QUESTION}\nA\n{KEYS}\nka\n{VALUE}\nFirst")
        let library = self.makeLibrary(watchesFolder: true)
        library.chooseFolder(self.folder)
        self.waitForState(library, { $0.templates?.files.count == 1 && $0.templates?.isReloading == false })
        self.place("tl_two.txt", "{QUESTION}\nC\n{KEYS}\nkc\n{VALUE}\nSecond")
        self.waitForState(library, { $0.templates?.files.map(\.name) == ["tl_one.txt", "tl_two.txt"] })
        XCTAssertEqual(library.templates?.matchExact("kc")?.question.value, "Second")
    }

    func testEditsLiveInTheAccountDataFolder() {
        self.place("tl_one.txt", "{QUESTION}\nA\n{KEYS}\nka\n{VALUE}\nB")
        let library = self.makeLibrary()
        library.chooseFolder(self.folder)
        self.waitForState(library, { $0.templates?.files.count == 1 && $0.templates?.isReloading == false })
        library.manager?.setEdit(file: "tl_one.txt", id: "a", edit: SupportTemplateEdit(value: "Mine"))
        self.waitForState(library, { $0.templates?.files.first?.editCount == 1 })
        XCTAssertTrue(FileManager.default.fileExists(atPath: self.paths.dataPath + "/edits.json"))
        XCTAssertFalse(FileManager.default.fileExists(atPath: self.folder.appendingPathComponent("edits.json").path))
    }

    func testEditsAndOwnTemplatesSurviveAFileChange() {
        self.place("tl_one.txt", "{QUESTION}\nA\n{KEYS}\nka\n{VALUE}\nB")
        let library = self.makeLibrary(watchesFolder: true)
        library.chooseFolder(self.folder)
        self.waitForState(library, { $0.templates?.files.count == 1 && $0.templates?.isReloading == false })
        library.manager?.setEdit(file: "tl_one.txt", id: "a", edit: SupportTemplateEdit(value: "Mine"))
        library.manager?.saveOwnTemplate(SupportOwnTemplate(question: "Own", keys: ["own"], value: "Own answer"))
        self.waitForState(library, { $0.templates?.files.first?.editCount == 1 && $0.templates?.ownTemplateCount == 1 })

        self.place("tl_one.txt", "{QUESTION}\nA\n{KEYS}\nka\n{VALUE}\nB2\n{QUESTION}\nC\n{KEYS}\nkc\n{VALUE}\nD")
        self.waitForState(library, { $0.templates?.files.first?.templateCount == 2 })
        XCTAssertEqual(library.templates?.matchExact("ka")?.question.value, "Mine")
        XCTAssertEqual(library.templates?.matchExact("own")?.question.value, "Own answer")
        XCTAssertEqual(library.manager?.listEntries(.file("tl_one.txt")).first?.original?.value, "B2")
    }

    func testLibrariesAreSharedPerAccountUntilTheLastRelease() {
        let key = self.root.appendingPathComponent("account").path
        var made = 0
        let make: () -> SupportTemplatesLibrary = {
            made += 1
            return self.makeLibrary()
        }
        let first = SupportTemplatesLibraries.acquire(accountBasePath: key, make: make)
        let second = SupportTemplatesLibraries.acquire(accountBasePath: key, make: make)
        XCTAssertEqual(made, 1)
        let library = SupportTemplatesLibraries.library(accountBasePath: key)
        XCTAssertNotNil(library)
        first.dispose()
        XCTAssertTrue(SupportTemplatesLibraries.library(accountBasePath: key) === library)
        second.dispose()
        XCTAssertNil(SupportTemplatesLibraries.library(accountBasePath: key))
        XCTAssertNil(SupportTemplatesLibraries.library(accountBasePath: key + "-other"))
    }
}
