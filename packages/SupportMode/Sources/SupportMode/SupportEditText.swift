import Foundation
import TelegramCore
import SupportTemplates

public struct SupportEditText: Equatable {
    public let text: String
    public let entities: [MessageTextEntity]

    public init(text: String, entities: [MessageTextEntity]) {
        self.text = text
        self.entities = entities
    }
}

public func supportEditText(text: String, entities: [MessageTextEntity]) -> SupportEditText? {
    guard supportHashtagStripLength(text) != nil else {
        return nil
    }
    let stripped = supportStrippingHashtag(text: text, entities: entities, range: { $0.range }, updatedRange: { entity, range in
        return MessageTextEntity(range: range, type: entity.type)
    })
    return SupportEditText(text: stripped.text, entities: stripped.entities)
}
