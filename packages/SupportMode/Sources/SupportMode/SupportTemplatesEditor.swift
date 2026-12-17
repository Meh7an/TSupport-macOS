import Foundation
import SupportTemplates

public let supportOwnTemplatesExportName = "tl_my_templates.txt"

public enum SupportTemplateEditTarget: Equatable {
    case newOwn
    case own(SupportOwnTemplate)
    case file(name: String, id: String, template: SupportTemplatesQuestion, original: SupportTemplatesQuestion, status: SupportTemplatesListEntry.Status)

    public init(file name: String, entry: SupportTemplatesListEntry) {
        self = .file(name: name, id: entry.id, template: entry.template, original: entry.original ?? entry.template, status: entry.status)
    }
}

public struct SupportTemplateEditFields: Equatable {
    public var question: String
    public var keys: String
    public var value: String

    public init(question: String = "", keys: String = "", value: String = "") {
        self.question = question
        self.keys = keys
        self.value = value
    }
}

public enum SupportTemplateEditSave: Equatable {
    case own(SupportOwnTemplate)
    case edit(file: String, id: String, edit: SupportTemplateEdit)
}

public func supportTemplateKeys(fromText text: String) -> [String] {
    var result: [String] = []
    var present = Set<String>()
    for line in text.components(separatedBy: .newlines) {
        let key = line.trimmingCharacters(in: .whitespaces)
        let normalized = supportTemplatesNormalizedKey(key)
        if key.isEmpty || normalized.isEmpty || present.contains(normalized) {
            continue
        }
        present.insert(normalized)
        result.append(key)
    }
    return result
}

public func supportTemplateEditInitialFields(_ target: SupportTemplateEditTarget) -> SupportTemplateEditFields {
    switch target {
    case .newOwn:
        return SupportTemplateEditFields()
    case let .own(template):
        return SupportTemplateEditFields(question: template.question, keys: supportTemplateKeys(fromText: template.keys.joined(separator: "\n")).joined(separator: "\n"), value: template.value)
    case let .file(_, _, template, _, _):
        return SupportTemplateEditFields(question: template.question, keys: supportTemplateKeys(fromText: template.originalKeys.joined(separator: "\n")).joined(separator: "\n"), value: template.value)
    }
}

public func supportTemplateEditCanSave(_ fields: SupportTemplateEditFields) -> Bool {
    let value = supportTemplatesValueDroppingTrailingNewlines(fields.value)
    if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        return false
    }
    return !fields.question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !supportTemplateKeys(fromText: fields.keys).isEmpty
}

public func supportTemplateEditSave(_ target: SupportTemplateEditTarget, fields: SupportTemplateEditFields) -> SupportTemplateEditSave? {
    guard supportTemplateEditCanSave(fields) else {
        return nil
    }
    let question = fields.question.trimmingCharacters(in: .whitespacesAndNewlines)
    let keys = supportTemplateKeys(fromText: fields.keys)
    let value = supportTemplatesValueDroppingTrailingNewlines(fields.value)
    switch target {
    case .newOwn:
        return .own(SupportOwnTemplate(question: question, keys: keys, value: value))
    case let .own(template):
        return .own(SupportOwnTemplate(id: template.id, question: question, keys: keys, value: value))
    case let .file(name, id, _, original, _):
        return .edit(file: name, id: id, edit: SupportTemplateEdit(original: original, question: question, keys: keys, value: value))
    }
}

public func supportTemplateEditTarget(source: SupportTemplatesSource, id: String, entries: [SupportTemplatesListEntry], own: (String) -> SupportOwnTemplate?) -> SupportTemplateEditTarget? {
    switch source {
    case .own:
        if id.isEmpty {
            return .newOwn
        }
        return own(id).map(SupportTemplateEditTarget.own)
    case let .file(name):
        return entries.first(where: { $0.id == id }).map { SupportTemplateEditTarget(file: name, entry: $0) }
    }
}

public func supportTemplatesSearchFolded(_ text: String) -> String {
    return text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
}

public func supportTemplatesExportName(_ source: SupportTemplatesSource) -> String {
    switch source {
    case let .file(name):
        return name
    case .own:
        return supportOwnTemplatesExportName
    }
}

public func supportTemplatesSource(kind: String, file: String) -> SupportTemplatesSource? {
    switch kind {
    case "own":
        return .own
    case "file" where !file.isEmpty:
        return .file(file)
    default:
        return nil
    }
}

public func supportTemplatesStatusName(_ status: SupportTemplatesListEntry.Status) -> String {
    switch status {
    case .original:
        return "original"
    case .edited:
        return "edited"
    case .removed:
        return "removed"
    }
}
