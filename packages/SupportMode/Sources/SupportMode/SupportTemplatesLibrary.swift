import Foundation
import SwiftSignalKit
import SupportTemplates

public struct SupportTemplatesLibraryState: Equatable {
    public var folderPath: String?
    public var folderUnavailable: Bool
    public var templates: SupportTemplatesState?
    public var repos: [SupportTemplateRepoSaved]

    public init(folderPath: String? = nil, folderUnavailable: Bool = false, templates: SupportTemplatesState? = nil, repos: [SupportTemplateRepoSaved] = []) {
        self.folderPath = folderPath
        self.folderUnavailable = folderUnavailable
        self.templates = templates
        self.repos = repos
    }
}

public struct SupportTemplateRepoImportResult: Equatable {
    public let failures: [SupportTemplateRepoFailure]
    public let reload: SupportTemplatesReloadResult?
}

public final class SupportTemplatesLibrary {
    public typealias MakeManager = (_ folderPath: String, _ dataPath: String) -> SupportTemplatesManager

    private let paths: SupportTemplatesLibraryPaths
    private let watchesFolder: Bool
    private let makeManager: MakeManager
    private let fileManager = FileManager()
    private let statePromise = ValuePromise<SupportTemplatesLibraryState>(SupportTemplatesLibraryState(), ignoreRepeated: true)

    private var folder: URL?
    private var isAccessing = false
    private var watcher: SupportTemplatesFolderWatcher?
    private var observer: SupportTemplatesManager.ObserverToken?
    private let repoStore: SupportTemplateRepos
    private let repoQueue = DispatchQueue(label: "SupportTemplatesLibrary.repos", qos: .utility)
    private var openedRepos: [String: SupportTemplateRepo] = [:]

    public private(set) var manager: SupportTemplatesManager?

    public private(set) var currentState = SupportTemplatesLibraryState() {
        didSet {
            self.statePromise.set(self.currentState)
        }
    }

    public var state: Signal<SupportTemplatesLibraryState, NoError> {
        return self.statePromise.get()
    }

    public var templates: SupportTemplates? {
        return self.manager?.templates
    }

    public init(paths: SupportTemplatesLibraryPaths, watchesFolder: Bool = true, makeManager: @escaping MakeManager) {
        self.paths = paths
        self.watchesFolder = watchesFolder
        self.makeManager = makeManager
        self.repoStore = SupportTemplateRepos(folderPath: paths.dataPath)
    }

    deinit {
        self.close()
    }

    public func start() {
        let store = self.repoStore
        let repos = self.repoQueue.sync {
            return store.list()
        }
        if !repos.isEmpty {
            self.currentState.repos = repos
        }
        guard let bookmark = self.fileManager.contents(atPath: self.paths.bookmarkPath) else {
            return
        }
        guard let resolved = supportTemplatesResolveFolder(bookmark) else {
            self.currentState = SupportTemplatesLibraryState(folderUnavailable: true, repos: self.currentState.repos)
            return
        }
        self.open(resolved.url, refreshBookmark: resolved.isStale)
    }

    @discardableResult
    public func chooseFolder(_ url: URL) -> Bool {
        guard let bookmark = try? supportTemplatesFolderBookmark(for: url), self.saveBookmark(bookmark) else {
            return false
        }
        self.close()
        self.open(url, refreshBookmark: false)
        return true
    }

    public func reload(completion: @escaping (SupportTemplatesReloadResult?) -> Void) {
        guard let manager = self.manager else {
            completion(nil)
            return
        }
        manager.reload(completion: completion)
    }

    public func openedRepo(_ url: String) -> SupportTemplateRepo? {
        return self.openedRepos[url]
    }

    public func hasRepo(_ url: String) -> Bool {
        let trimmed = trimmedString(url)
        return self.currentState.repos.contains(where: { $0.url == trimmed })
    }

    public func openRepo(_ url: String, fetchList: @escaping SupportTemplateRepoListFetch, completion: @escaping (SupportTemplateRepoOpened) -> Void) {
        SupportTemplateRepoImport.open(fetchList: fetchList, url: url, completion: { [weak self] opened in
            DispatchQueue.main.async {
                if let self, case let .repo(repo) = opened {
                    self.openedRepos[repo.url] = repo
                    self.updateRepos(save: SupportTemplateRepoSaved(repo))
                }
                completion(opened)
            }
        })
    }

    public func removeRepo(_ url: String) {
        self.openedRepos[url] = nil
        self.currentState.repos = SupportTemplateRepos.removed(self.currentState.repos, url)
        let store = self.repoStore
        self.repoQueue.async {
            try? store.remove(url)
        }
    }

    public func importFromRepo(_ entries: [SupportTemplateRepoEntry], fetch: @escaping SupportTemplatesFetch, completion: @escaping (SupportTemplateRepoImportResult) -> Void) {
        let importPath = self.paths.dataPath + "/repo-import-" + UUID().uuidString
        SupportTemplateRepoImport.download(fetch: fetch, entries: entries, completion: { [weak self] downloads, failures in
            let written = SupportTemplatesLibrary.writeImports(downloads, folderPath: importPath)
            DispatchQueue.main.async {
                let finish: (SupportTemplatesReloadResult?) -> Void = { reload in
                    try? FileManager().removeItem(atPath: importPath)
                    completion(SupportTemplateRepoImportResult(failures: failures + written.failures, reload: reload))
                }
                guard let manager = self?.manager else {
                    finish(nil)
                    return
                }
                manager.importFiles(written.urls, completion: finish)
            }
        })
    }

    private static func writeImports(_ downloads: [SupportTemplateRepoDownload], folderPath: String) -> (urls: [URL], failures: [SupportTemplateRepoFailure]) {
        var urls: [URL] = []
        var failures: [SupportTemplateRepoFailure] = []
        if downloads.isEmpty {
            return (urls, failures)
        }
        let fileManager = FileManager()
        try? fileManager.createDirectory(atPath: folderPath, withIntermediateDirectories: true)
        for download in downloads {
            let url = URL(fileURLWithPath: folderPath).appendingPathComponent(download.fileName)
            do {
                try download.data.write(to: url, options: .atomic)
                urls.append(url)
            } catch {
                failures.append(SupportTemplateRepoFailure(fileName: download.fileName, url: "", error: .saveFailed))
            }
        }
        return (urls, failures)
    }

    private func updateRepos(save repo: SupportTemplateRepoSaved) {
        self.currentState.repos = SupportTemplateRepos.added(self.currentState.repos, repo)
        let store = self.repoStore
        self.repoQueue.async {
            try? store.save(repo)
        }
    }

    private func open(_ url: URL, refreshBookmark: Bool) {
        self.isAccessing = url.startAccessingSecurityScopedResource()
        self.folder = url
        if refreshBookmark, let bookmark = try? supportTemplatesFolderBookmark(for: url) {
            _ = self.saveBookmark(bookmark)
        }
        let manager = self.makeManager(url.path, self.paths.dataPath)
        self.manager = manager
        self.currentState = SupportTemplatesLibraryState(folderPath: url.path, templates: manager.state, repos: self.currentState.repos)
        self.observer = manager.addStateObserver({ [weak self, weak manager] state in
            guard let self, let manager, self.manager === manager else {
                return
            }
            self.currentState.templates = state
        })
        if self.watchesFolder {
            self.watcher = SupportTemplatesFolderWatcher(path: url.path, changed: { [weak manager] in
                manager?.reloadLocal()
            })
        }
        manager.reload()
    }

    private func close() {
        self.watcher = nil
        if let observer = self.observer, let manager = self.manager {
            manager.removeStateObserver(observer)
        }
        self.observer = nil
        self.manager = nil
        if self.isAccessing {
            self.folder?.stopAccessingSecurityScopedResource()
        }
        self.isAccessing = false
        self.folder = nil
    }

    private func saveBookmark(_ bookmark: Data) -> Bool {
        do {
            try self.fileManager.createDirectory(atPath: self.paths.dataPath, withIntermediateDirectories: true)
            try bookmark.write(to: URL(fileURLWithPath: self.paths.bookmarkPath), options: .atomic)
            return true
        } catch {
            return false
        }
    }
}

public enum SupportTemplatesLibraries {
    private static var entries: [String: (library: SupportTemplatesLibrary, count: Int)] = [:]

    public static func library(accountBasePath: String) -> SupportTemplatesLibrary? {
        assert(Thread.isMainThread)
        return self.entries[accountBasePath]?.library
    }

    public static func acquire(accountBasePath: String, make: () -> SupportTemplatesLibrary) -> Disposable {
        assert(Thread.isMainThread)
        if let entry = self.entries[accountBasePath] {
            self.entries[accountBasePath] = (library: entry.library, count: entry.count + 1)
        } else {
            let library = make()
            self.entries[accountBasePath] = (library: library, count: 1)
            library.start()
        }
        return ActionDisposable {
            if Thread.isMainThread {
                self.release(accountBasePath)
            } else {
                DispatchQueue.main.async {
                    self.release(accountBasePath)
                }
            }
        }
    }

    private static func release(_ accountBasePath: String) {
        guard let entry = self.entries[accountBasePath] else {
            return
        }
        if entry.count <= 1 {
            self.entries[accountBasePath] = nil
        } else {
            self.entries[accountBasePath] = (library: entry.library, count: entry.count - 1)
        }
    }
}
