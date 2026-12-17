import Foundation
import SupportTemplates

public struct SupportTemplatesErrorRecord: Equatable {
    public let kind: String
    public let name: String
    public let url: String
    public let detail: String
}

public struct SupportTemplatesFileChangeErrorRecord: Equatable {
    public let kind: String
    public let detail: String
}

public func supportTemplatesFileChangeErrorRecord(_ error: SupportTemplatesFileChangeError) -> SupportTemplatesFileChangeErrorRecord {
    switch error {
    case .wrongName:
        return SupportTemplatesFileChangeErrorRecord(kind: "wrongName", detail: "")
    case .nameTaken:
        return SupportTemplatesFileChangeErrorRecord(kind: "nameTaken", detail: "")
    case .fileMissing:
        return SupportTemplatesFileChangeErrorRecord(kind: "missing", detail: "")
    case .invalidUrl:
        return SupportTemplatesFileChangeErrorRecord(kind: "invalidUrl", detail: "")
    case let .fetch(.network(reason)):
        return SupportTemplatesFileChangeErrorRecord(kind: "network", detail: reason)
    case .fetch(.noData):
        return SupportTemplatesFileChangeErrorRecord(kind: "noData", detail: "")
    case let .fetch(.http(status)):
        return SupportTemplatesFileChangeErrorRecord(kind: "http", detail: "\(status)")
    case .fetch(.tooLarge):
        return SupportTemplatesFileChangeErrorRecord(kind: "tooLarge", detail: "")
    case .notText:
        return SupportTemplatesFileChangeErrorRecord(kind: "notText", detail: "")
    case .noTemplates:
        return SupportTemplatesFileChangeErrorRecord(kind: "noTemplates", detail: "")
    case .saveFailed:
        return SupportTemplatesFileChangeErrorRecord(kind: "save", detail: "")
    }
}

public func supportTemplatesErrorRecord(_ error: SupportTemplatesError) -> SupportTemplatesErrorRecord {
    switch error {
    case let .file(name, problem):
        switch problem {
        case .wrongName:
            return SupportTemplatesErrorRecord(kind: "wrongName", name: name, url: "", detail: "")
        case .notText:
            return SupportTemplatesErrorRecord(kind: "notText", name: name, url: "", detail: "")
        case .noTemplates:
            return SupportTemplatesErrorRecord(kind: "noTemplates", name: name, url: "", detail: "")
        case .tooLarge:
            return SupportTemplatesErrorRecord(kind: "tooLarge", name: name, url: "", detail: "")
        }
    case let .importFailed(name):
        return SupportTemplatesErrorRecord(kind: "import", name: name, url: "", detail: "")
    case let .unreadable(name):
        return SupportTemplatesErrorRecord(kind: "unreadable", name: name, url: "", detail: "")
    case let .invalidUrl(name, url):
        return SupportTemplatesErrorRecord(kind: "invalidUrl", name: name, url: url, detail: "")
    case let .updateFailed(name, url, problem):
        switch problem {
        case let .fetch(.network(reason)):
            return SupportTemplatesErrorRecord(kind: "updateNetwork", name: name, url: url, detail: reason)
        case .fetch(.noData):
            return SupportTemplatesErrorRecord(kind: "updateNoData", name: name, url: url, detail: "")
        case let .fetch(.http(status)):
            return SupportTemplatesErrorRecord(kind: "updateHttp", name: name, url: url, detail: "\(status)")
        case .fetch(.tooLarge):
            return SupportTemplatesErrorRecord(kind: "updateTooLarge", name: name, url: url, detail: "")
        case .notText:
            return SupportTemplatesErrorRecord(kind: "updateNotText", name: name, url: url, detail: "")
        case .noTemplates:
            return SupportTemplatesErrorRecord(kind: "updateNoTemplates", name: name, url: url, detail: "")
        }
    case let .saveFailed(name):
        return SupportTemplatesErrorRecord(kind: "save", name: name, url: "", detail: "")
    }
}
