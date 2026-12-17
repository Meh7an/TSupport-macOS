import Foundation
import SwiftSignalKit
import SupportTemplates

public struct SupportTemplatesLibraryState: Equatable {
    public var folderPath: String?
    public var folderUnavailable: Bool
    public var templates: SupportTemplatesState?

    public init(folderPath: String? = nil, folderUnavailable: Bool = false, templates: SupportTemplatesState? = nil) {
        self.folderPath = folderPath
        self.folderUnavailable = folderUnavailable
        self.templates = templates
    }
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
    }

    deinit {
        self.close()
    }

    public func start() {
        guard let bookmark = self.fileManager.contents(atPath: self.paths.bookmarkPath) else {
            return
        }
        guard let resolved = supportTemplatesResolveFolder(bookmark) else {
            self.currentState = SupportTemplatesLibraryState(folderUnavailable: true)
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

    private func open(_ url: URL, refreshBookmark: Bool) {
        self.isAccessing = url.startAccessingSecurityScopedResource()
        self.folder = url
        if refreshBookmark, let bookmark = try? supportTemplatesFolderBookmark(for: url) {
            _ = self.saveBookmark(bookmark)
        }
        let manager = self.makeManager(url.path, self.paths.dataPath)
        self.manager = manager
        self.currentState = SupportTemplatesLibraryState(folderPath: url.path, templates: manager.state)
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
