import Foundation
import SupportTemplates

public enum SupportTemplatesTextKey: CaseIterable {
    case errorWrongName
    case errorNotText
    case errorNoTemplates
    case errorTooLarge
    case errorImport
    case errorUnreadable
    case errorInvalidUrl
    case errorUpdateNetwork
    case errorUpdateNoData
    case errorUpdateHttp
    case errorUpdateTooLarge
    case errorUpdateNotText
    case errorUpdateNoTemplates
    case errorSave
    case noticeTitle
    case noticeAdded
    case noticeModified
    case noticeRemoved
    case noticeQuestion
    case noticeKeys
    case noticeAnswer
    case noticeOldFile
    case reloaded
    case updated
}

public enum SupportTemplatesReloadSummary: Equatable {
    case toast(String)
    case alert(String)
}

public struct SupportTemplatesTexts {
    private let text: (SupportTemplatesTextKey) -> String
    private let sizeText: String

    public init(text: @escaping (SupportTemplatesTextKey) -> String, sizeText: String) {
        self.text = text
        self.sizeText = sizeText
    }

    private func format(_ key: SupportTemplatesTextKey, _ values: [String: String]) -> String {
        var result = self.text(key)
        for (name, value) in values.sorted(by: { $0.key < $1.key }) {
            result = result.replacingOccurrences(of: "{\(name)}", with: value)
        }
        return result
    }

    public func error(_ error: SupportTemplatesError) -> String {
        switch error {
        case let .file(name, problem):
            switch problem {
            case .wrongName:
                return self.format(.errorWrongName, ["name": name])
            case .notText:
                return self.format(.errorNotText, ["name": name])
            case .noTemplates:
                return self.format(.errorNoTemplates, ["name": name])
            case .tooLarge:
                return self.format(.errorTooLarge, ["name": name, "size": self.sizeText])
            }
        case let .importFailed(name):
            return self.format(.errorImport, ["name": name])
        case let .unreadable(name):
            return self.format(.errorUnreadable, ["name": name])
        case let .invalidUrl(name, url):
            return self.format(.errorInvalidUrl, ["name": name, "url": url])
        case let .updateFailed(name, url, problem):
            let values = ["name": name, "url": url]
            switch problem {
            case let .fetch(.network(reason)):
                return self.format(.errorUpdateNetwork, values.merging(["reason": reason], uniquingKeysWith: { $1 }))
            case .fetch(.noData):
                return self.format(.errorUpdateNoData, values)
            case let .fetch(.http(status)):
                return self.format(.errorUpdateHttp, values.merging(["status": "\(status)"], uniquingKeysWith: { $1 }))
            case .fetch(.tooLarge):
                return self.format(.errorUpdateTooLarge, values.merging(["size": self.sizeText], uniquingKeysWith: { $1 }))
            case .notText:
                return self.format(.errorUpdateNotText, values)
            case .noTemplates:
                return self.format(.errorUpdateNoTemplates, values)
            }
        case let .saveFailed(name):
            return self.format(.errorSave, ["name": name])
        }
    }

    public func notice(fileName: String, delta: SupportTemplatesDelta) -> String {
        let question: (SupportTemplatesQuestion) -> String = { item in
            return self.format(.noticeQuestion, ["question": item.question])
        }
        let answer: (SupportTemplatesQuestion) -> String = { item in
            return self.format(.noticeAnswer, ["answer": trimmedString(item.value)])
        }
        var result = self.format(.noticeTitle, ["name": fileName]) + "\n\n"
        if !delta.added.isEmpty {
            result += self.text(.noticeAdded) + "\n\n"
            for item in delta.added {
                let keys = self.format(.noticeKeys, ["keys": item.originalKeys.joined(separator: ", ")])
                result += question(item) + "\n" + keys + "\n" + answer(item) + "\n\n"
            }
        }
        if !delta.changed.isEmpty {
            result += self.text(.noticeModified) + "\n\n"
            for item in delta.changed {
                result += question(item) + "\n" + answer(item) + "\n\n"
            }
        }
        if !delta.removed.isEmpty {
            result += self.text(.noticeRemoved) + "\n\n"
            for item in delta.removed {
                result += question(item) + "\n\n"
            }
        }
        result += self.format(.noticeOldFile, ["name": fileName])
        return result
    }

    public func noticeParts(fileName: String, delta: SupportTemplatesDelta) -> [String] {
        return supportTemplatesNotificationParts(self.notice(fileName: fileName, delta: delta))
    }

    public func reloadSummary(_ result: SupportTemplatesReloadResult) -> SupportTemplatesReloadSummary {
        let updated = result.updatedFiles.isEmpty ? nil : self.format(.updated, ["files": result.updatedFiles.joined(separator: ", ")])
        if result.errors.isEmpty {
            return .toast([self.text(.reloaded), updated].compactMap { $0 }.joined(separator: " "))
        }
        return .alert((result.errors.map(self.error) + [updated].compactMap { $0 }).joined(separator: "\n\n"))
    }
}
