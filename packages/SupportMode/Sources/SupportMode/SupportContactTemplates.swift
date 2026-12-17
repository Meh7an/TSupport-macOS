import Foundation
import SupportTemplates

public struct SupportContactTemplate: Equatable {
    public let phone: String
    public let firstName: String
    public let lastName: String
    public let comment: String
    public let text: String
}

public enum SupportContactTemplateChoice: Equatable {
    case malformed
    case finishEditing
    case confirm(SupportContactTemplate)
}

public func supportContactTemplateChoice(value: String, isEditing: Bool, composerText: String, selection: NSRange, replacing range: NSRange?) -> SupportContactTemplateChoice {
    guard let contact = SupportTemplateContact(value: value) else {
        return .malformed
    }
    if isEditing {
        return .finishEditing
    }
    let text = contact.textToSend(composerText: composerText, selection: selection, replacing: range)
    return .confirm(SupportContactTemplate(phone: contact.phone, firstName: contact.firstName, lastName: contact.lastName, comment: contact.comment, text: text))
}

public func supportContactTemplateReplyGoesOnContact(hasText: Bool) -> Bool {
    return !hasText
}

public enum SupportContactTemplateAction: String {
    case send
    case sendWithoutSwitching
}
