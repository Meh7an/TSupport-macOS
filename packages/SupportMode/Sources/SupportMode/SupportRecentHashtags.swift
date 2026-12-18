import Foundation
import SwiftSignalKit
import TelegramCore

public let supportRecentHashtagsLimit = 100
private let supportRecentHashtagsNarrowedLimit = 5
private let supportRecentHashtagsCollectionId = applicationSpecificOrderedItemListCollectionId(100)

public func supportSearchedHashtag(_ text: String) -> String? {
    let hashtag = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard hashtag.count > 1, hashtag.hasPrefix("#"), !hashtag.contains(where: { $0.isWhitespace }) else {
        return nil
    }
    return hashtag
}

public func supportRecentHashtags(_ hashtags: [String], matching query: String) -> [String] {
    let prefix = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard prefix.hasPrefix("#"), !prefix.contains(where: { $0.isWhitespace }) else {
        return []
    }
    let candidates = hashtags.filter { $0.hasPrefix("#") }
    if prefix == "#" {
        return candidates
    }
    let matches = candidates.filter { hashtag in
        let value = hashtag.lowercased()
        return value.hasPrefix(prefix) && value != prefix
    }
    return Array(matches.prefix(supportRecentHashtagsNarrowedLimit))
}

public func supportRecentHashtagItemId(_ hashtag: String) -> EngineMemoryBuffer? {
    guard let data = hashtag.data(using: .utf8) else {
        return nil
    }
    return EngineMemoryBuffer(data: data)
}

public func supportRecentHashtag(itemId: EngineMemoryBuffer) -> String? {
    return String(data: itemId.makeData(), encoding: .utf8)
}

public final class SupportRecentHashtagItem: Codable {
    public init() {
    }

    public init(from decoder: Decoder) throws {
    }

    public func encode(to encoder: Encoder) throws {
    }
}

public func supportAddRecentHashtag(engine: TelegramEngine, hashtag: String) -> Signal<Never, NoError> {
    guard let itemId = supportRecentHashtagItemId(hashtag) else {
        return .complete()
    }
    return engine.orderedLists.addOrMoveToFirstPosition(collectionId: supportRecentHashtagsCollectionId, id: itemId, item: SupportRecentHashtagItem(), removeTailIfCountExceeds: supportRecentHashtagsLimit)
}

public func supportRemoveRecentHashtag(engine: TelegramEngine, hashtag: String) -> Signal<Never, NoError> {
    guard let itemId = supportRecentHashtagItemId(hashtag) else {
        return .complete()
    }
    return engine.orderedLists.removeItem(collectionId: supportRecentHashtagsCollectionId, id: itemId)
}

public func supportRecentHashtagSearches(engine: TelegramEngine) -> Signal<[String], NoError> {
    return engine.data.subscribe(TelegramEngine.EngineData.Item.OrderedLists.ListItems(collectionId: supportRecentHashtagsCollectionId))
    |> map { items -> [String] in
        return items.compactMap { supportRecentHashtag(itemId: $0.id) }
    }
}
