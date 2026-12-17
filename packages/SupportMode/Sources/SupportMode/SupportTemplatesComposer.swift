import Foundation
import SupportTemplates

public struct SupportTemplateRow: Equatable, Hashable {
    public let question: String
    public let keys: String
    public let value: String

    public init(question: String, keys: String, value: String) {
        self.question = question
        self.keys = keys
        self.value = value
    }

    init(_ question: SupportTemplatesQuestion) {
        self.init(question: question.question, keys: question.originalKeys.joined(separator: ", "), value: question.value)
    }

    public var isContact: Bool {
        return supportTemplateValueIsContact(self.value)
    }
}

public struct SupportTemplatesReplacement: Equatable {
    public let range: NSRange
    public let value: String

    public init(range: NSRange, value: String) {
        self.range = range
        self.value = value
    }
}

public struct SupportTemplatesSlash: Equatable {
    public let range: NSRange
    public let rows: [SupportTemplateRow]
}

public enum SupportTemplatesTabAction: Equatable {
    case pass
    case close
    case open
    case expand(SupportTemplatesReplacement)
    case swallow
}

public final class SupportTemplatesComposer {
    public let templates: SupportTemplates
    public let isAvailable: Bool

    public init(templates: SupportTemplates) {
        self.templates = templates
        self.isAvailable = templates.files.values.contains(where: { !$0.questions.isEmpty })
    }

    public func tabAction(text: String, selection: NSRange, autocomplete: Bool, panelIsOpen: Bool, backward: Bool) -> SupportTemplatesTabAction {
        if panelIsOpen {
            return .close
        }
        if !self.isAvailable || backward {
            return .pass
        }
        if autocomplete {
            return .open
        }
        if let expansion = self.templates.expansion(text: text, selection: selection) {
            return .expand(SupportTemplatesReplacement(range: expansion.range, value: expansion.value))
        }
        return .swallow
    }

    public func buttonAction(text: String, selection: NSRange, autocomplete: Bool, panelIsOpen: Bool) -> SupportTemplatesTabAction {
        if panelIsOpen {
            return .close
        }
        if !self.isAvailable {
            return .pass
        }
        if !autocomplete, let expansion = self.templates.expansion(text: text, selection: selection) {
            return .expand(SupportTemplatesReplacement(range: expansion.range, value: expansion.value))
        }
        return .open
    }

    public func slash(text: String, selection: NSRange) -> SupportTemplatesSlash? {
        guard self.isAvailable, selection.location != NSNotFound, selection.length == 0 else {
            return nil
        }
        guard let query = supportTemplatesSlashQuery(text: text, caret: selection.location) else {
            return nil
        }
        let rows = self.templates.slashMatches(query.query).map(SupportTemplateRow.init)
        if rows.isEmpty {
            return nil
        }
        return SupportTemplatesSlash(range: query.range, rows: rows)
    }

    public func search(_ query: String) -> [SupportTemplateRow] {
        return self.templates.query(query).map(SupportTemplateRow.init)
    }
}

public func supportTemplatesIsRightToLeft(_ text: String) -> Bool {
    for scalar in text.unicodeScalars {
        switch scalar.value {
        case 0x0590 ... 0x08FF, 0xFB1D ... 0xFDFF, 0xFE70 ... 0xFEFF:
            return true
        default:
            if scalar.properties.isAlphabetic {
                return false
            }
        }
    }
    return false
}

public func supportTemplatesValueIsContact(_ value: String) -> Bool {
    return supportTemplateValueIsContact(value)
}

extension SupportTemplatesLibrary {
    public func makeComposer() -> SupportTemplatesComposer? {
        return self.templates.map(SupportTemplatesComposer.init)
    }
}

extension SupportTemplatesComposer {
    public func isBuilt(from library: SupportTemplatesLibrary) -> Bool {
        return self.templates === library.templates
    }
}
