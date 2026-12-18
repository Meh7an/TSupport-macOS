import XCTest
import SwiftSignalKit
@testable import SupportTemplates
@testable import SupportMode

let repoListUrl = "https://templates.example.com/template_list.txt"
private let base = "https://templates.example.com/"
private let enUrl = base + "tl_general_en.txt"
private let faUrl = base + "tl_general_fa_IR.txt"
private let ptUrl = base + "tl_general_pt_BR.txt"
private let esUrl = base + "tl_general_es.txt"
private let persian = String(String.UnicodeScalarView([0x0641, 0x0627, 0x0631, 0x0633, 0x06CC].compactMap(Unicode.Scalar.init)))
private let portuguese = "Portugu" + String(String.UnicodeScalarView([0x00EA].compactMap(Unicode.Scalar.init))) + "s (Brasil)"
private let template = "{QUESTION}\nHi\n{KEYS}\nhi\n{VALUE}\nHello"

let repoList = SupportTemplateRepoList(
    version: "2026-12-15",
    baseUrl: "https://templates.example.com/",
    defaultLocale: "en",
    languages: [
        SupportTemplateRepoListItem(code: "en", name: "English", nativeName: "English", url: "https://templates.example.com/tl_general_en.txt"),
        SupportTemplateRepoListItem(code: "pt-BR", name: "Portuguese (Brazil)", nativeName: portuguese, url: "https://templates.example.com/tl_general_pt_BR.txt"),
        SupportTemplateRepoListItem(code: "es", name: "Spanish (Spain)", nativeName: "Espanol", url: "https://templates.example.com/tl_general_es.txt"),
        SupportTemplateRepoListItem(code: "es-419", name: "Spanish (Latin America)", nativeName: "Espanol (Latinoamerica)", url: "https://templates.example.com/tl_general_es_419.txt"),
        SupportTemplateRepoListItem(code: "fa-IR", name: "Persian (Farsi)", nativeName: persian, rtl: true, url: "https://templates.example.com/tl_general_fa_IR.txt"),
    ],
    extras: [
        SupportTemplateRepoListItem(code: "tutorial", name: "Tutorial", url: "https://templates.example.com/tl_about_templates.txt"),
        SupportTemplateRepoListItem(code: "redirect", name: "Redirect", url: "https://templates.example.com/tl_redirect.txt"),
    ]
)

private func repo(_ list: SupportTemplateRepoList = repoList) -> SupportTemplateRepo? {
    return SupportTemplateRepo.make(listUrl: repoListUrl, list: list)
}

private func languages(_ base: String = "", _ items: SupportTemplateRepoListItem...) -> SupportTemplateRepoList {
    return SupportTemplateRepoList(baseUrl: base, languages: items)
}

private func language(_ code: String, _ url: String) -> SupportTemplateRepoListItem {
    return SupportTemplateRepoListItem(code: code, url: url)
}

final class SupportTemplateRepoTests: XCTestCase {
    func testMakesTheListFields() throws {
        let repo = try XCTUnwrap(repo())
        XCTAssertEqual(repo.url, repoListUrl)
        XCTAssertEqual(repo.version, "2026-12-15")
        XCTAssertEqual(repo.defaultLocale, "en")
        XCTAssertEqual(repo.languages.map(\.fileName), ["tl_general_en.txt", "tl_general_pt_BR.txt", "tl_general_es.txt", "tl_general_es_419.txt", "tl_general_fa_IR.txt"])
        XCTAssertEqual(repo.extras.map(\.fileName), ["tl_about_templates.txt", "tl_redirect.txt"])
        XCTAssertEqual(repo.entries.count, 7)
        XCTAssertEqual(repo.entries[6].fileName, "tl_redirect.txt")
    }

    func testKeepsLanguageNamesAndDirection() throws {
        let repo = try XCTUnwrap(repo())
        let persianEntry = repo.languages[4]
        XCTAssertEqual(persianEntry.kind, .language)
        XCTAssertEqual(persianEntry.code, "fa-IR")
        XCTAssertEqual(persianEntry.name, "Persian (Farsi)")
        XCTAssertEqual(persianEntry.nativeName, persian)
        XCTAssertTrue(persianEntry.rtl)
        XCTAssertEqual(persianEntry.url, faUrl)
        XCTAssertEqual(repo.languages[1].nativeName, portuguese)
        XCTAssertFalse(repo.languages[0].rtl)
    }

    func testNamesExtrasByTheirMetaKey() throws {
        let tutorial = try XCTUnwrap(repo()).extras[0]
        XCTAssertEqual(tutorial.kind, .extra)
        XCTAssertEqual(tutorial.code, "tutorial")
        XCTAssertEqual(tutorial.name, "Tutorial")
        XCTAssertEqual(tutorial.nativeName, "Tutorial")
    }

    func testFallsBackForMissingNames() throws {
        let repo = try XCTUnwrap(repo(languages("",
            SupportTemplateRepoListItem(code: "de", name: "German", url: "https://x.org/tl_de.txt"),
            language("nl", "https://x.org/tl_nl.txt"),
            SupportTemplateRepoListItem(url: "https://x.org/tl_plain.txt")
        )))
        XCTAssertEqual(repo.languages[0].nativeName, "German")
        XCTAssertEqual(repo.languages[1].name, "nl")
        XCTAssertEqual(repo.languages[1].nativeName, "nl")
        XCTAssertEqual(repo.languages[2].name, "tl_plain.txt")
    }

    func testTrimsTheFields() throws {
        let repo = try XCTUnwrap(repo(SupportTemplateRepoList(version: " 3 \n", defaultLocale: " en ", languages: [SupportTemplateRepoListItem(code: " en ", name: " English ", url: " https://x.org/tl_en.txt ")])))
        XCTAssertEqual(repo.version, "3")
        XCTAssertEqual(repo.defaultLocale, "en")
        XCTAssertEqual(repo.languages[0].code, "en")
        XCTAssertEqual(repo.languages[0].name, "English")
        XCTAssertEqual(repo.languages[0].url, "https://x.org/tl_en.txt")
    }

    func testResolvesRelativeUrlsAgainstTheBaseUrl() throws {
        let repo = try XCTUnwrap(repo(languages("https://cdn.example.org/files/",
            language("en", "tl_en.txt"),
            language("de", "/root/tl_de.txt"),
            language("nl", "https://other.org/tl_nl.txt")
        )))
        XCTAssertEqual(repo.languages.map(\.url), ["https://cdn.example.org/files/tl_en.txt", "https://cdn.example.org/root/tl_de.txt", "https://other.org/tl_nl.txt"])
    }

    func testResolvesAgainstTheListUrlWithoutAUsableBaseUrl() {
        let reference = language("en", "tl_en.txt")
        XCTAssertEqual(repo(languages("", reference))?.languages[0].url, "https://templates.example.com/tl_en.txt")
        XCTAssertEqual(repo(languages("ftp://example.org/", reference))?.languages[0].url, "https://templates.example.com/tl_en.txt")
    }

    func testResolvesAgainstABaseUrlWithoutAPath() {
        XCTAssertEqual(supportTemplateRepoResolvedUrl(base: "https://example.org", reference: "tl_en.txt"), "https://example.org/tl_en.txt")
    }

    func testSkipsEntriesWithoutAFetchableUrl() throws {
        let repo = try XCTUnwrap(repo(languages("",
            language("en", "ftp://x.org/tl_en.txt"),
            language("de", "javascript:alert(1)"),
            language("fr", ""),
            SupportTemplateRepoListItem(code: "it"),
            language("nl", "https://x.org/tl_nl.txt")
        )))
        XCTAssertEqual(repo.languages.map(\.fileName), ["tl_nl.txt"])
    }

    func testNamesAFileFromItsCodeWhenTheUrlHasNoTemplateName() throws {
        let repo = try XCTUnwrap(repo(languages("",
            language("fa-IR", "https://x.org/get?lang=fa"),
            language("a/b", "https://x.org/"),
            language("", "https://x.org/list.json")
        )))
        XCTAssertEqual(repo.languages.map(\.fileName), ["tl_fa-IR.txt", "tl_a_b.txt"])
    }

    func testSkipsRepeatedUrlsAndFileNames() throws {
        let repo = try XCTUnwrap(repo(languages("",
            language("en", "https://x.org/tl_en.txt"),
            language("en-GB", "https://x.org/tl_en.txt"),
            language("en-US", "https://y.org/TL_EN.TXT"),
            language("de", "https://x.org/tl_de.txt")
        )))
        XCTAssertEqual(repo.languages.map(\.fileName), ["tl_en.txt", "tl_de.txt"])
    }

    func testAnExtraCannotReuseALanguageFile() throws {
        var list = languages("", language("en", "https://x.org/tl_en.txt"))
        list.extras = [language("tutorial", "https://x.org/tl_en.txt"), language("guide", "https://y.org/tl_guide.txt")]
        XCTAssertEqual(try XCTUnwrap(repo(list)).extras.map(\.fileName), ["tl_guide.txt"])
    }

    func testRefusesAListWithoutAUsableLanguage() {
        XCTAssertNil(repo(SupportTemplateRepoList(version: "1")))
        XCTAssertNil(repo(languages("", language("en", "ftp://x.org/tl_en.txt"))))
        XCTAssertNil(repo(SupportTemplateRepoList(extras: [language("tutorial", "https://x.org/tl_tutorial.txt")])))
    }

    func testTitleIsTheHostAndPath() {
        XCTAssertEqual(supportTemplateRepoTitle("https://templates.example.com/template_list.txt"), "templates.example.com/template_list.txt")
        XCTAssertEqual(supportTemplateRepoTitle("https://example.org"), "example.org")
        XCTAssertEqual(supportTemplateRepoTitle("not a url"), "not a url")
    }
}

final class SupportTemplateReposTests: XCTestCase {
    private static let first = SupportTemplateRepoSaved(url: "https://a.org/list.txt", version: "1", fileUrls: ["https://a.org/tl_en.txt"])
    private static let second = SupportTemplateRepoSaved(url: "https://b.org/list.txt", version: "", fileUrls: [])

    private var root: URL!

    override func setUp() {
        super.setUp()
        self.root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: self.root)
        super.tearDown()
    }

    private var folder: String {
        return self.root.appendingPathComponent("support-templates").path
    }

    private var filePath: String {
        return self.folder + "/" + SupportTemplateRepos.fileName
    }

    func testSavesTheListUrlVersionAndFileUrls() throws {
        let saved = SupportTemplateRepoSaved(try XCTUnwrap(repo()))
        XCTAssertEqual(saved.url, repoListUrl)
        XCTAssertEqual(saved.version, "2026-12-15")
        XCTAssertEqual(saved.fileUrls.count, 7)
        XCTAssertEqual(saved.fileUrls[0], enUrl)
        XCTAssertEqual(saved.fileUrls[6], "https://templates.example.com/tl_redirect.txt")
    }

    func testEncodesAndDecodes() {
        let repos = [SupportTemplateReposTests.first, SupportTemplateReposTests.second]
        XCTAssertEqual(SupportTemplateRepos.decode(SupportTemplateRepos.encode(repos)), repos)
    }

    func testDecodesBrokenDataAsNoRepos() {
        XCTAssertEqual(SupportTemplateRepos.decode(Data("not json {".utf8)), [])
        XCTAssertEqual(SupportTemplateRepos.decode(Data("{\"url\": \"x\"}".utf8)), [])
        XCTAssertEqual(SupportTemplateRepos.decode(Data()), [])
    }

    func testSkipsDecodedReposWithoutAUrl() {
        let repos = SupportTemplateRepos.decode(Data("[{\"version\": \"1\"}, 3, {\"url\": \"https://c.org/l\", \"files\": [\"u\", 4, \"\"]}]".utf8))
        XCTAssertEqual(repos, [SupportTemplateRepoSaved(url: "https://c.org/l", version: "", fileUrls: ["u"])])
    }

    func testAddsANewRepoAtTheEndAndReplacesAKnownOneInPlace() {
        let first = SupportTemplateReposTests.first
        let second = SupportTemplateReposTests.second
        let updated = SupportTemplateRepoSaved(url: first.url, version: "2", fileUrls: [])
        let added = SupportTemplateRepos.added([first], second)
        XCTAssertEqual(added, [first, second])
        XCTAssertEqual(SupportTemplateRepos.added(added, updated), [updated, second])
    }

    func testRemovesARepoByUrl() {
        let first = SupportTemplateReposTests.first
        let second = SupportTemplateReposTests.second
        XCTAssertEqual(SupportTemplateRepos.removed([first, second], first.url), [second])
        XCTAssertEqual(SupportTemplateRepos.removed([second], "https://none.org"), [second])
    }

    func testStoresReposInTheAccountFolder() throws {
        let store = SupportTemplateRepos(folderPath: self.folder)
        XCTAssertEqual(store.list(), [])
        try store.save(SupportTemplateReposTests.first)
        try store.save(SupportTemplateReposTests.second)
        XCTAssertTrue(FileManager.default.fileExists(atPath: self.filePath))
        let names = try FileManager.default.contentsOfDirectory(atPath: self.folder)
        XCTAssertEqual(names, [SupportTemplateRepos.fileName])

        let reread = SupportTemplateRepos(folderPath: self.folder)
        XCTAssertEqual(reread.list(), [SupportTemplateReposTests.first, SupportTemplateReposTests.second])
        XCTAssertTrue(reread.contains(SupportTemplateReposTests.second.url))
        XCTAssertFalse(reread.contains("https://none.org"))
    }

    func testDeletesTheFileWithTheLastRepo() throws {
        let store = SupportTemplateRepos(folderPath: self.folder)
        try store.save(SupportTemplateReposTests.first)
        try store.remove(SupportTemplateReposTests.first.url)
        XCTAssertFalse(FileManager.default.fileExists(atPath: self.filePath))
        XCTAssertEqual(SupportTemplateRepos(folderPath: self.folder).list(), [])
    }

    func testReadsABrokenFileAsNoRepos() throws {
        try FileManager.default.createDirectory(atPath: self.folder, withIntermediateDirectories: true)
        try Data("{".utf8).write(to: URL(fileURLWithPath: self.filePath))
        XCTAssertEqual(SupportTemplateRepos(folderPath: self.folder).list(), [])
    }
}

final class SupportTemplateRepoChoiceTests: XCTestCase {
    private func file(_ name: String, _ url: String) -> SupportTemplateRepoFile {
        return SupportTemplateRepoFile(name: name, url: url)
    }

    private func entry(_ url: String) throws -> SupportTemplateRepoEntry {
        return try XCTUnwrap(try XCTUnwrap(repo()).entries.first(where: { $0.url == url }))
    }

    private func preselected(_ language: String?, _ files: [SupportTemplateRepoFile] = []) throws -> String? {
        return supportTemplateRepoPreselectedUrl(try XCTUnwrap(repo()), appLanguage: language, files: files)
    }

    func testMarksAFileWithTheSameUrlAsImported() throws {
        XCTAssertEqual(supportTemplateRepoEntryStatus(try self.entry(faUrl), files: [self.file("tl_renamed.txt", faUrl)]), .imported)
    }

    func testMarksATakenNameWithAnotherUrl() throws {
        let files = [self.file("TL_General_EN.txt", "https://elsewhere.org/tl_general_en.txt"), self.file("tl_general_fa_IR.txt", "")]
        XCTAssertEqual(supportTemplateRepoEntryStatus(try self.entry(enUrl), files: files), .nameInUse)
        XCTAssertEqual(supportTemplateRepoEntryStatus(try self.entry(faUrl), files: files), .nameInUse)
    }

    func testPrefersImportedOverATakenName() throws {
        XCTAssertEqual(supportTemplateRepoEntryStatus(try self.entry(enUrl), files: [self.file("tl_general_en.txt", enUrl)]), .imported)
    }

    func testLeavesOtherFilesAvailable() throws {
        let files = [self.file("tl_own.txt", ""), self.file("tl_general_de.txt", base + "x")]
        XCTAssertEqual(supportTemplateRepoEntryStatus(try self.entry(enUrl), files: files), .available)
    }

    func testPreselectsTheAppLanguage() throws {
        XCTAssertEqual(try self.preselected("fa"), faUrl)
        XCTAssertEqual(try self.preselected("pt_BR"), ptUrl)
        XCTAssertEqual(try self.preselected("pt-br"), ptUrl)
        XCTAssertEqual(try self.preselected("en"), enUrl)
    }

    func testPrefersAnExactCodeOverTheSameLanguage() throws {
        XCTAssertEqual(try self.preselected("es"), esUrl)
        XCTAssertEqual(try self.preselected("es_419"), base + "tl_general_es_419.txt")
        XCTAssertEqual(try self.preselected("es-MX"), esUrl)
    }

    func testFallsBackToTheDefaultLocale() throws {
        XCTAssertEqual(try self.preselected("ja"), enUrl)
        XCTAssertEqual(try self.preselected(""), enUrl)
        XCTAssertEqual(try self.preselected(nil), enUrl)
    }

    func testPreselectsNothingWhenTheMatchIsNotAvailable() throws {
        XCTAssertNil(try self.preselected("fa", [self.file("tl_fa.txt", faUrl)]))
        XCTAssertNil(try self.preselected("ja", [self.file("tl_general_en.txt", "")]))
    }

    func testPreselectsNothingWithoutAnyMatch() throws {
        let list = SupportTemplateRepoList(defaultLocale: "xx", languages: [language("de", "https://x.org/tl_de.txt")])
        XCTAssertNil(supportTemplateRepoPreselectedUrl(try XCTUnwrap(repo(list)), appLanguage: "ja", files: []))
    }

    func testCountsImportedRepoFiles() {
        let urls = [enUrl, faUrl, ptUrl]
        XCTAssertEqual(supportTemplateRepoImportedCount(urls, files: []), 0)
        XCTAssertEqual(supportTemplateRepoImportedCount(urls, files: [self.file("tl_a.txt", enUrl), self.file("tl_b.txt", enUrl), self.file("tl_c.txt", ptUrl), self.file("tl_d.txt", "")]), 2)
    }
}

final class SupportTemplateRepoImportTests: XCTestCase {
    private var responses: [String: Result<Data, SupportTemplatesFetchError>] = [:]
    private var fetched: [String] = []
    private let lock = NSLock()
    private var root: URL!

    override func setUp() {
        super.setUp()
        self.root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: self.root)
        super.tearDown()
    }

    private var fetch: SupportTemplatesFetch {
        return { [weak self] url, completion in
            guard let self else { return }
            self.lock.lock()
            self.fetched.append(url.absoluteString)
            let response = self.responses[url.absoluteString] ?? .failure(.network("no response"))
            self.lock.unlock()
            DispatchQueue.global().async {
                completion(response)
            }
        }
    }

    private func text(_ text: String) -> Result<Data, SupportTemplatesFetchError> {
        return .success(Data(text.utf8))
    }

    private func entries(_ urls: String...) throws -> [SupportTemplateRepoEntry] {
        let all = try XCTUnwrap(repo()).entries
        return urls.compactMap { url in all.first(where: { $0.url == url }) }
    }

    private func open(_ url: String, _ result: Result<SupportTemplateRepoList, SupportTemplateRepoListFetchError>) -> (SupportTemplateRepoOpened?, [String]) {
        var opened: SupportTemplateRepoOpened?
        var requested: [String] = []
        SupportTemplateRepoImport.open(fetchList: { url, completion in
            requested.append(url.absoluteString)
            completion(result)
        }, url: url, completion: { opened = $0 })
        return (opened, requested)
    }

    private func download(_ entries: [SupportTemplateRepoEntry]) -> ([SupportTemplateRepoDownload], [SupportTemplateRepoFailure]) {
        let done = self.expectation(description: "downloaded")
        var result: ([SupportTemplateRepoDownload], [SupportTemplateRepoFailure]) = ([], [])
        SupportTemplateRepoImport.download(fetch: self.fetch, entries: entries, completion: { downloads, failures in
            result = (downloads, failures)
            done.fulfill()
        })
        self.wait(for: [done], timeout: 10)
        return result
    }

    func testOpensAList() throws {
        let (opened, requested) = self.open("  " + repoListUrl + "\n", .success(repoList))
        guard case let .repo(repo) = opened else {
            return XCTFail("\(String(describing: opened))")
        }
        XCTAssertEqual(repo.url, repoListUrl)
        XCTAssertEqual(repo.languages.count, 5)
        XCTAssertEqual(requested, [repoListUrl])
    }

    func testRefusesAUrlThatIsNotHttp() {
        let (opened, requested) = self.open("ftp://x.org/list.txt", .success(repoList))
        XCTAssertEqual(opened, .invalidUrl)
        XCTAssertEqual(requested, [])
        XCTAssertEqual(self.open("", .success(repoList)).0, .invalidUrl)
    }

    func testReportsAFailedListDownload() {
        XCTAssertEqual(self.open(repoListUrl, .failure(.fetch(.http(404)))).0, .fetch(.http(404)))
        XCTAssertEqual(supportTemplateRepoOpenErrorRecord(.fetch(.http(404))), SupportTemplateRepoOpenErrorRecord(kind: "http", detail: "404"))
    }

    func testReportsAFileThatIsNotAList() {
        XCTAssertEqual(self.open(repoListUrl, .failure(.notList)).0, .notList)
        XCTAssertEqual(self.open(repoListUrl, .success(SupportTemplateRepoList(version: "1"))).0, .notList)
        XCTAssertEqual(supportTemplateRepoOpenErrorRecord(.notList), SupportTemplateRepoOpenErrorRecord(kind: "notList", detail: ""))
        XCTAssertEqual(supportTemplateRepoOpenErrorRecord(.invalidUrl), SupportTemplateRepoOpenErrorRecord(kind: "invalidUrl", detail: ""))
    }

    func testSetsEachDownloadedFileUrlToItsListUrl() throws {
        self.responses[enUrl] = self.text(template)
        self.responses[faUrl] = self.text("{URL}\nhttps://old.org/tl_fa.txt\n\n" + template)
        let (downloads, failures) = self.download(try self.entries(enUrl, faUrl))
        XCTAssertEqual(failures, [])
        XCTAssertEqual(downloads.map(\.fileName), ["tl_general_en.txt", "tl_general_fa_IR.txt"])
        let english = parseSupportTemplatesFile(downloads[0].data)
        XCTAssertEqual(english.url, enUrl)
        XCTAssertEqual(english.questions.count, 1)
        XCTAssertEqual(parseSupportTemplatesFile(downloads[1].data).url, faUrl)
    }

    func testKeepsGoingWhenOneFileFails() throws {
        self.responses[enUrl] = self.text(template)
        self.responses[faUrl] = .failure(.http(500))
        let (downloads, failures) = self.download(try self.entries(faUrl, enUrl, ptUrl))
        XCTAssertEqual(downloads.map(\.fileName), ["tl_general_en.txt"])
        XCTAssertEqual(failures, [
            SupportTemplateRepoFailure(fileName: "tl_general_fa_IR.txt", url: faUrl, error: .fetch(.http(500))),
            SupportTemplateRepoFailure(fileName: "tl_general_pt_BR.txt", url: ptUrl, error: .fetch(.network("no response"))),
        ])
    }

    func testRefusesFilesWithoutTemplates() throws {
        self.responses[enUrl] = .success(Data([0xC3, 0x28]))
        self.responses[faUrl] = self.text("{COMMENT}\nnothing here")
        self.responses[ptUrl] = self.text("{URL}\n" + ptUrl)
        let (downloads, failures) = self.download(try self.entries(enUrl, faUrl, ptUrl))
        XCTAssertEqual(downloads, [])
        XCTAssertEqual(failures.map(\.error), [.notText, .noTemplates, .noTemplates])
    }

    func testFinishesAtOnceWithNothingToDownload() {
        var finished = false
        SupportTemplateRepoImport.download(fetch: self.fetch, entries: [], completion: { downloads, failures in
            XCTAssertEqual(downloads, [])
            XCTAssertEqual(failures, [])
            finished = true
        })
        XCTAssertTrue(finished)
        XCTAssertEqual(self.fetched, [])
    }

    func testImportsDownloadedFilesThatUpdateFromTheirUrl() throws {
        self.responses[enUrl] = self.text(template)
        self.responses[faUrl] = .failure(.http(404))
        self.responses[ptUrl] = self.text("{COMMENT}\nnothing here")
        let folder = self.root.appendingPathComponent("TEMPLATES")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let paths = SupportTemplatesLibraryPaths(accountBasePath: self.root.appendingPathComponent("account").path)
        let fetch = self.fetch
        let library = SupportTemplatesLibrary(paths: paths, watchesFolder: false, makeManager: { folderPath, dataPath in
            return SupportTemplatesManager(folderPath: folderPath, dataPath: dataPath, fetch: fetch, notify: { _, _ in }, log: { _ in })
        })
        XCTAssertTrue(library.chooseFolder(folder))

        let done = self.expectation(description: "imported")
        var result: SupportTemplateRepoImportResult?
        library.importFromRepo(try self.entries(enUrl, faUrl, ptUrl), fetch: fetch, completion: {
            result = $0
            done.fulfill()
        })
        self.wait(for: [done], timeout: 10)

        let imported = try XCTUnwrap(result)
        XCTAssertEqual(imported.failures.map(\.fileName), ["tl_general_fa_IR.txt", "tl_general_pt_BR.txt"])
        XCTAssertEqual(imported.reload?.errors, [])
        let files = library.manager?.state.files ?? []
        XCTAssertEqual(files.map(\.name), ["tl_general_en.txt"])
        XCTAssertEqual(files.first?.url, enUrl)
        let stored = try String(contentsOf: folder.appendingPathComponent("tl_general_en.txt"), encoding: .utf8)
        XCTAssertTrue(stored.hasPrefix("{URL}\n" + enUrl + "\n"))
        XCTAssertNotNil(library.templates?.matchExact("hi"))
        self.lock.lock()
        XCTAssertEqual(self.fetched.filter { $0 == enUrl }.count, 2)
        self.lock.unlock()
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: paths.dataPath).filter { $0.hasPrefix("repo-import-") }
        XCTAssertEqual(leftovers, [])
    }

    func testOpenedReposAreSavedAndRemovingKeepsTheFiles() throws {
        let paths = SupportTemplatesLibraryPaths(accountBasePath: self.root.appendingPathComponent("account").path)
        let library = SupportTemplatesLibrary(paths: paths, watchesFolder: false, makeManager: { folderPath, dataPath in
            return SupportTemplatesManager(folderPath: folderPath, dataPath: dataPath, fetch: { _, completion in completion(.failure(.noData)) }, notify: { _, _ in }, log: { _ in })
        })
        library.start()
        XCTAssertFalse(library.hasRepo(repoListUrl))
        let done = self.expectation(description: "opened")
        library.openRepo(repoListUrl, fetchList: { _, completion in completion(.success(repoList)) }, completion: { _ in done.fulfill() })
        self.wait(for: [done], timeout: 10)
        XCTAssertTrue(library.hasRepo(" " + repoListUrl))
        XCTAssertEqual(library.currentState.repos.map(\.url), [repoListUrl])
        XCTAssertEqual(library.openedRepo(repoListUrl)?.languages.count, 5)
        let filePath = paths.dataPath + "/" + SupportTemplateRepos.fileName
        self.waitUntil { FileManager.default.fileExists(atPath: filePath) }

        let relaunched = SupportTemplatesLibrary(paths: paths, watchesFolder: false, makeManager: { folderPath, dataPath in
            return SupportTemplatesManager(folderPath: folderPath, dataPath: dataPath, fetch: { _, completion in completion(.failure(.noData)) }, notify: { _, _ in }, log: { _ in })
        })
        relaunched.start()
        XCTAssertEqual(relaunched.currentState.repos.map(\.version), ["2026-12-15"])
        relaunched.removeRepo(repoListUrl)
        XCTAssertEqual(relaunched.currentState.repos, [])
        self.waitUntil { !FileManager.default.fileExists(atPath: filePath) }
        XCTAssertEqual(SupportTemplateRepos(folderPath: paths.dataPath).list(), [])
    }

    private func waitUntil(_ condition: @escaping () -> Bool) {
        let deadline = Date().addingTimeInterval(5)
        while !condition() && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.02))
        }
        XCTAssertTrue(condition())
    }
}
