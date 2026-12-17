import Foundation
import SupportTemplates

public struct SupportTemplatesLibraryPaths: Equatable {
    public let dataPath: String
    public let bookmarkPath: String

    public init(accountBasePath: String) {
        self.dataPath = accountBasePath + "/support-templates"
        self.bookmarkPath = self.dataPath + "/folder.bookmark"
    }
}

public struct SupportTemplatesResolvedFolder: Equatable {
    public let url: URL
    public let isStale: Bool
}

public func supportTemplatesFolderBookmark(for url: URL) throws -> Data {
    return try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
}

public func supportTemplatesResolveFolder(_ bookmark: Data) -> SupportTemplatesResolvedFolder? {
    var isStale = false
    guard let url = try? URL(resolvingBookmarkData: bookmark, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &isStale) else {
        return nil
    }
    return SupportTemplatesResolvedFolder(url: url, isStale: isStale)
}

public func supportTemplatesFileNames(in names: [String]) -> Set<String> {
    return Set(names.filter(isSupportTemplatesFileName))
}

public final class SupportTemplatesFolderWatcher {
    private let path: String
    private let latency: TimeInterval
    private let queue: DispatchQueue
    private let changed: () -> Void
    private var folderSource: DispatchSourceFileSystemObject?
    private var fileSources: [String: DispatchSourceFileSystemObject] = [:]
    private var pending: DispatchWorkItem?

    public init?(path: String, latency: TimeInterval = 0.3, queue: DispatchQueue = .main, changed: @escaping () -> Void) {
        self.path = path
        self.latency = latency
        self.queue = queue
        self.changed = changed
        guard let source = SupportTemplatesFolderWatcher.source(path: path, mask: [.write, .delete, .rename, .revoke], queue: queue, handler: { [weak self] in
            self?.folderChanged()
        }) else {
            return nil
        }
        self.folderSource = source
        queue.async { [weak self] in
            self?.watchFiles()
        }
    }

    deinit {
        self.pending?.cancel()
        self.folderSource?.cancel()
        for source in self.fileSources.values {
            source.cancel()
        }
    }

    private static func source(path: String, mask: DispatchSource.FileSystemEvent, queue: DispatchQueue, handler: @escaping () -> Void) -> DispatchSourceFileSystemObject? {
        let descriptor = open(path, O_EVTONLY)
        guard descriptor >= 0 else {
            return nil
        }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: mask, queue: queue)
        source.setEventHandler(handler: handler)
        source.setCancelHandler {
            close(descriptor)
        }
        source.resume()
        return source
    }

    private func currentNames() -> Set<String> {
        return supportTemplatesFileNames(in: (try? FileManager.default.contentsOfDirectory(atPath: self.path)) ?? [])
    }

    @discardableResult
    private func watchFiles() -> Bool {
        let names = self.currentNames()
        let previous = Set(self.fileSources.keys)
        for name in previous.subtracting(names) {
            self.fileSources[name]?.cancel()
            self.fileSources[name] = nil
        }
        for name in names.subtracting(previous) {
            self.fileSources[name] = SupportTemplatesFolderWatcher.source(path: self.path + "/" + name, mask: [.write, .extend, .delete, .rename, .revoke], queue: self.queue, handler: { [weak self] in
                self?.fileChanged(name)
            })
        }
        return names != previous
    }

    private func folderChanged() {
        if self.watchFiles() {
            self.schedule()
        }
    }

    private func fileChanged(_ name: String) {
        self.fileSources[name]?.cancel()
        self.fileSources[name] = nil
        self.watchFiles()
        self.schedule()
    }

    private func schedule() {
        self.pending?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.changed()
        }
        self.pending = item
        self.queue.asyncAfter(deadline: .now() + self.latency, execute: item)
    }
}
