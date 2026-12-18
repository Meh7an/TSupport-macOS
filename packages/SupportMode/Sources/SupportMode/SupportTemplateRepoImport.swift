import Foundation
import SupportTemplates

public enum SupportTemplateRepoOpened: Equatable {
    case repo(SupportTemplateRepo)
    case invalidUrl
    case fetch(SupportTemplatesFetchError)
    case notList
}

public struct SupportTemplateRepoDownload: Equatable {
    public let fileName: String
    public let data: Data
}

public struct SupportTemplateRepoFailure: Equatable {
    public let fileName: String
    public let url: String
    public let error: SupportTemplatesFileChangeError
}

public struct SupportTemplateRepoOpenErrorRecord: Equatable {
    public let kind: String
    public let detail: String
}

public func supportTemplateRepoOpenErrorRecord(_ opened: SupportTemplateRepoOpened) -> SupportTemplateRepoOpenErrorRecord? {
    switch opened {
    case .repo:
        return nil
    case .invalidUrl:
        return SupportTemplateRepoOpenErrorRecord(kind: "invalidUrl", detail: "")
    case .notList:
        return SupportTemplateRepoOpenErrorRecord(kind: "notList", detail: "")
    case let .fetch(error):
        let record = supportTemplatesFileChangeErrorRecord(.fetch(error))
        return SupportTemplateRepoOpenErrorRecord(kind: record.kind, detail: record.detail)
    }
}

public enum SupportTemplateRepoImport {
    public static func open(fetchList: SupportTemplateRepoListFetch, url: String, completion: @escaping (SupportTemplateRepoOpened) -> Void) {
        let trimmed = trimmedString(url)
        guard supportTemplateRepoIsFetchable(trimmed), let fetchUrl = URL(string: trimmed) else {
            completion(.invalidUrl)
            return
        }
        fetchList(fetchUrl, { result in
            switch result {
            case let .failure(.fetch(error)):
                completion(.fetch(error))
            case .failure(.notList):
                completion(.notList)
            case let .success(list):
                if let repo = SupportTemplateRepo.make(listUrl: trimmed, list: list) {
                    completion(.repo(repo))
                } else {
                    completion(.notList)
                }
            }
        })
    }

    public static func download(fetch: SupportTemplatesFetch, entries: [SupportTemplateRepoEntry], completion: @escaping ([SupportTemplateRepoDownload], [SupportTemplateRepoFailure]) -> Void) {
        if entries.isEmpty {
            completion([], [])
            return
        }
        let lock = NSLock()
        var results = [Result<Data, SupportTemplatesFetchError>?](repeating: nil, count: entries.count)
        var remaining = entries.count
        for (index, entry) in entries.enumerated() {
            guard let url = URL(string: entry.url) else {
                lock.lock()
                results[index] = .failure(.noData)
                remaining -= 1
                let finished = remaining == 0
                lock.unlock()
                if finished {
                    self.finish(entries: entries, results: results, completion: completion)
                }
                continue
            }
            fetch(url, { result in
                lock.lock()
                results[index] = result
                remaining -= 1
                let finished = remaining == 0
                let snapshot = results
                lock.unlock()
                if finished {
                    self.finish(entries: entries, results: snapshot, completion: completion)
                }
            })
        }
    }

    public static func fileText(_ data: Data, url: String) -> Result<Data, SupportTemplatesFileChangeError> {
        if String(data: data, encoding: .utf8) == nil {
            return .failure(.notText)
        }
        let file = parseSupportTemplatesFile(data)
        if file.questions.isEmpty {
            return .failure(.noTemplates)
        }
        let ordered = file.questions.sorted(by: { $0.key.utf16.lexicographicallyPrecedes($1.key.utf16) }).map(\.value)
        return .success(Data(("{URL}\n" + url + "\n\n" + supportTemplatesFileText(ordered)).utf8))
    }

    private static func finish(entries: [SupportTemplateRepoEntry], results: [Result<Data, SupportTemplatesFetchError>?], completion: ([SupportTemplateRepoDownload], [SupportTemplateRepoFailure]) -> Void) {
        var downloads: [SupportTemplateRepoDownload] = []
        var failures: [SupportTemplateRepoFailure] = []
        for (entry, result) in zip(entries, results) {
            switch result ?? .failure(.noData) {
            case let .failure(error):
                failures.append(SupportTemplateRepoFailure(fileName: entry.fileName, url: entry.url, error: .fetch(error)))
            case let .success(data):
                switch self.fileText(data, url: entry.url) {
                case let .success(text):
                    downloads.append(SupportTemplateRepoDownload(fileName: entry.fileName, data: text))
                case let .failure(error):
                    failures.append(SupportTemplateRepoFailure(fileName: entry.fileName, url: entry.url, error: error))
                }
            }
        }
        completion(downloads, failures)
    }
}
