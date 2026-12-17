import Foundation
import SupportTemplates

public struct SupportTemplatesErrorRecord: Equatable {
    public let kind: String
    public let name: String
    public let url: String
    public let detail: String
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
