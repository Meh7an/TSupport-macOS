import Foundation
import SupportTemplates
import SupportTemplatesXPC

public enum SupportTemplatesCanonicalResult: Equatable {
    case text(Data)
    case tooLarge
    case notText
    case noTemplates
}

public func supportTemplatesCanonicalText(_ data: Data) -> SupportTemplatesCanonicalResult {
    if data.count > SupportTemplatesLimits.maximumFileBytes {
        return .tooLarge
    }
    if String(data: data, encoding: .utf8) == nil {
        return .notText
    }
    let file = parseSupportTemplatesFile(data)
    if file.questions.isEmpty {
        return .noTemplates
    }
    let ordered = file.questions.sorted(by: { $0.key.utf16.lexicographicallyPrecedes($1.key.utf16) }).map(\.value)
    let text = Data(supportTemplatesFileText(ordered).utf8)
    if text.count > SupportTemplatesLimits.maximumFileBytes {
        return .tooLarge
    }
    return .text(text)
}
