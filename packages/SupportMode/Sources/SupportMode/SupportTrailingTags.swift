import Foundation
import TelegramCore

public let supportTagsPillInset: CGFloat = 8.0
public let supportTagsPillSpacing: CGFloat = 4.0

public struct SupportTrailingTagsSettings: Equatable {
    public let collapsesMiddle: Bool

    public init(collapsesMiddle: Bool) {
        self.collapsesMiddle = collapsesMiddle
    }
}

public func supportTrailingTagsSettings(isSupportMode: Bool, settings: SupportSettings) -> SupportTrailingTagsSettings? {
    guard isSupportMode, settings.trailingTags else {
        return nil
    }
    return SupportTrailingTagsSettings(collapsesMiddle: settings.collapseMiddleTags)
}

public func supportMessageHasTrailingTags(text: String, entities: [MessageTextEntity], hasMedia: Bool, isIncoming: Bool) -> Bool {
    return isIncoming && !supportHasFormattedDate(entities) && trailingHashtagFooter(text: text, entities: entities, isCaption: hasMedia) != nil
}

private func supportHasFormattedDate(_ entities: [MessageTextEntity]) -> Bool {
    return entities.contains(where: { entity in
        if case .FormattedDate = entity.type {
            return true
        }
        return false
    })
}

public struct SupportTaggedMessage: Equatable {
    public let id: EngineMessage.Id
    public let index: EngineMessage.Index
    public let isTagged: Bool

    public init(id: EngineMessage.Id, index: EngineMessage.Index, isTagged: Bool) {
        self.id = id
        self.index = index
        self.isTagged = isTagged
    }
}

public func supportTrailingTagsExpanded(messages: [SupportTaggedMessage], maxReadIndex: EngineMessage.Index?, settings: SupportTrailingTagsSettings?, isSuspiciousPeer: Bool, isSearching: Bool, reachesStart: Bool, reachesEnd: Bool, toggled: [EngineMessage.Id: Bool]) -> [EngineMessage.Id: Bool] {
    guard let settings, !isSuspiciousPeer, !isSearching else {
        return [:]
    }
    let sorted = messages.sorted(by: { $0.index < $1.index })
    var taggedPositions: [Int] = []
    var taggedIds: [Int: EngineMessage.Id] = [:]
    var unreadDividerPosition: Int?
    var position = 0
    for message in sorted {
        if unreadDividerPosition == nil, let maxReadIndex, message.index > maxReadIndex {
            unreadDividerPosition = position
            position += 1
        }
        if message.isTagged {
            taggedPositions.append(position)
            taggedIds[position] = message.id
        }
        position += 1
    }
    let expanded = trailingTagsExpandedPositions(taggedPositions: taggedPositions, unreadDividerPosition: unreadDividerPosition, collapsesMiddle: settings.collapsesMiddle, reachesStart: reachesStart, reachesEnd: reachesEnd)
    var result: [EngineMessage.Id: Bool] = [:]
    for position in taggedPositions {
        if let id = taggedIds[position] {
            result[id] = toggled[id] ?? expanded.contains(position)
        }
    }
    return result
}

public struct SupportTrailingTagsContent: Equatable {
    public let text: String
    public let entities: [MessageTextEntity]
    public let hashtags: [String]
}

public func supportTrailingTagsContent(text: String, entities: [MessageTextEntity], isCaption: Bool) -> SupportTrailingTagsContent? {
    guard !supportHasFormattedDate(entities), let footer = trailingHashtagFooter(text: text, entities: entities, isCaption: isCaption), !footer.hashtags.isEmpty else {
        return nil
    }
    let body = (text as NSString).substring(to: footer.textEnd)
    let bodyEntities = entities.filter { $0.range.upperBound <= footer.textEnd }
    return SupportTrailingTagsContent(text: body, entities: bodyEntities, hashtags: footer.hashtags)
}

public func supportCopyTagsText(text: String, entities: [MessageTextEntity]) -> String? {
    guard let range = trailingHashtagBlockRange(text: text, entities: entities) else {
        return nil
    }
    return (text as NSString).substring(with: NSRange(location: range.lowerBound, length: range.count))
}

public enum SupportTagsToggle: Equatable {
    case more(Int)
    case fewer

    public var title: String {
        switch self {
        case let .more(count):
            return "+\(count)"
        case .fewer:
            return "\u{2212}"
        }
    }
}

public enum SupportTagsPillKind: Equatable {
    case tag(Int)
    case toggle(SupportTagsToggle)
}

public struct SupportTagsPill: Equatable {
    public let kind: SupportTagsPillKind
    public let frame: CGRect

    public init(kind: SupportTagsPillKind, frame: CGRect) {
        self.kind = kind
        self.frame = frame
    }
}

public struct SupportTagsLayout: Equatable {
    public let pills: [SupportTagsPill]
    public let size: CGSize

    public init(pills: [SupportTagsPill], size: CGSize) {
        self.pills = pills
        self.size = size
    }
}

public func supportTagsSuggestedWidth(labelWidths: [CGFloat], maxWidth: CGFloat) -> CGFloat {
    var width: CGFloat = 0.0
    for labelWidth in labelWidths.prefix(3) {
        width += ceil(labelWidth) + supportTagsPillInset * 2.0 + supportTagsPillSpacing
    }
    return min(maxWidth, width)
}

public func supportTagsPillWidth(labelWidth: CGFloat, contentWidth: CGFloat) -> CGFloat {
    return min(contentWidth, ceil(labelWidth) + supportTagsPillInset * 2.0)
}

public func supportTagsLayout(labelWidths: [CGFloat], toggleLabelWidth: (SupportTagsToggle) -> CGFloat, contentWidth: CGFloat, pillHeight: CGFloat, isExpanded: Bool) -> SupportTagsLayout {
    let pillWidth: (CGFloat) -> CGFloat = { labelWidth in
        return supportTagsPillWidth(labelWidth: labelWidth, contentWidth: contentWidth)
    }
    var visibleCount = labelWidths.count
    var toggle: SupportTagsToggle?
    if !isExpanded {
        var x: CGFloat = 0.0
        var fitting = 0
        for index in 0 ..< labelWidths.count {
            let width = pillWidth(labelWidths[index])
            let reserved = index == labelWidths.count - 1 ? 0.0 : supportTagsPillSpacing + pillWidth(toggleLabelWidth(.more(labelWidths.count - index - 1)))
            if x + width + reserved > contentWidth && fitting != 0 {
                break
            }
            x += width + supportTagsPillSpacing
            fitting += 1
        }
        visibleCount = fitting
        if visibleCount < labelWidths.count {
            toggle = .more(labelWidths.count - visibleCount)
        }
    } else {
        var x: CGFloat = 0.0
        var rowCount = 1
        for labelWidth in labelWidths {
            let width = pillWidth(labelWidth)
            if x != 0.0 && x + width > contentWidth {
                x = 0.0
                rowCount += 1
            }
            x += width + supportTagsPillSpacing
        }
        if rowCount > 1 {
            toggle = .fewer
        }
    }

    var pills: [SupportTagsPill] = []
    var x: CGFloat = 0.0
    var y: CGFloat = 0.0
    var maxX: CGFloat = 0.0
    let place: (SupportTagsPillKind, CGFloat) -> Void = { kind, labelWidth in
        let width = pillWidth(labelWidth)
        if x != 0.0 && x + width > contentWidth {
            x = 0.0
            y += pillHeight + supportTagsPillSpacing
        }
        pills.append(SupportTagsPill(kind: kind, frame: CGRect(x: x, y: y, width: width, height: pillHeight)))
        maxX = max(maxX, x + width)
        x += width + supportTagsPillSpacing
    }
    for index in 0 ..< visibleCount {
        place(.tag(index), labelWidths[index])
    }
    if let toggle {
        place(.toggle(toggle), toggleLabelWidth(toggle))
    }
    let height = pills.isEmpty ? 0.0 : y + pillHeight
    return SupportTagsLayout(pills: pills, size: CGSize(width: maxX, height: height))
}
