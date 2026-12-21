import Foundation

public let supportTagsSelectionVerticalWeight: CGFloat = 4.0

public struct SupportTagsSelectionTarget: Equatable {
    public let range: NSRange
    public let frame: CGRect

    public init(range: NSRange, frame: CGRect) {
        self.range = range
        self.frame = frame
    }
}

public struct SupportTagsSelectionText: Equatable {
    public let text: String
    public let targets: [SupportTagsSelectionTarget]

    public init(text: String, targets: [SupportTagsSelectionTarget]) {
        self.text = text
        self.targets = targets
    }
}

public func supportTagsSelectionText(hashtags: [String], layout: SupportTagsLayout, top: CGFloat) -> SupportTagsSelectionText {
    var text = ""
    var targets: [SupportTagsSelectionTarget] = []
    for pill in layout.pills {
        guard case let .tag(index) = pill.kind, hashtags.indices.contains(index) else {
            continue
        }
        if !text.isEmpty {
            text += " "
        }
        let location = (text as NSString).length
        text += hashtags[index]
        let range = NSRange(location: location, length: (hashtags[index] as NSString).length)
        targets.append(SupportTagsSelectionTarget(range: range, frame: pill.frame.offsetBy(dx: 0.0, dy: top)))
    }
    return SupportTagsSelectionText(text: text, targets: targets)
}

public func supportTagsSelectionOffset(targets: [SupportTagsSelectionTarget], point: CGPoint) -> Int? {
    guard let first = targets.first else {
        return nil
    }
    let top = targets.reduce(first.frame.minY) { min($0, $1.frame.minY) }
    let bottom = targets.reduce(first.frame.maxY) { max($0, $1.frame.maxY) }
    let y = min(max(point.y, top), bottom)
    var nearest = first
    var nearestDistance = CGFloat.greatestFiniteMagnitude
    for target in targets {
        let dx = max(0.0, max(target.frame.minX - point.x, point.x - target.frame.maxX))
        let dy = max(0.0, max(target.frame.minY - y, y - target.frame.maxY))
        let distance = dx + dy * supportTagsSelectionVerticalWeight
        if distance < nearestDistance {
            nearestDistance = distance
            nearest = target
        }
    }
    return point.x < nearest.frame.midX ? nearest.range.location : NSMaxRange(nearest.range)
}

public func supportTagsExpandedRange(targets: [SupportTagsSelectionTarget], range: NSRange) -> NSRange? {
    var lower: Int?
    var upper: Int?
    for target in targets where max(range.location, target.range.location) < min(NSMaxRange(range), NSMaxRange(target.range)) {
        lower = min(lower ?? target.range.location, target.range.location)
        upper = max(upper ?? NSMaxRange(target.range), NSMaxRange(target.range))
    }
    guard let lower, let upper else {
        return nil
    }
    return NSRange(location: lower, length: upper - lower)
}

public func supportTagsSelectedRange(targets: [SupportTagsSelectionTarget], start: CGPoint, end: CGPoint) -> NSRange? {
    guard let from = supportTagsSelectionOffset(targets: targets, point: start), let to = supportTagsSelectionOffset(targets: targets, point: end) else {
        return nil
    }
    return supportTagsExpandedRange(targets: targets, range: NSRange(location: min(from, to), length: abs(to - from)))
}

public func supportTagsSelectionTarget(targets: [SupportTagsSelectionTarget], at point: CGPoint) -> SupportTagsSelectionTarget? {
    return targets.first(where: { $0.frame.contains(point) })
}

public func supportTagsSelectedFrames(targets: [SupportTagsSelectionTarget], range: NSRange) -> [CGRect] {
    return targets.filter { max(range.location, $0.range.location) < min(NSMaxRange(range), NSMaxRange($0.range)) }.map(\.frame)
}
