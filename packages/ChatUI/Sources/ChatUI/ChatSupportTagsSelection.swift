import Cocoa
import TGUIKit
import LoomUI
import InputTextView
import SupportMode

final class ChatSupportTagsSelectableText: ChatDrawnSelectableText {
    let attributedString: NSAttributedString
    var selectedRange: TextSelectedRange
    let interactions = TextViewInteractions()
    let mayItems = true
    let alwaysStaticItems = false
    let toolTipRects: [NSRect] = []
    let layoutSize: NSSize
    let targets: [SupportTagsSelectionTarget]
    private let selectText: NSColor

    init(selection: SupportTagsSelectionText, size: NSSize, selectText: NSColor) {
        self.attributedString = NSAttributedString(string: selection.text)
        self.targets = selection.targets
        self.layoutSize = size
        self.selectText = selectText
        self.selectedRange = TextSelectedRange(color: selectText)
    }

    private func select(_ range: NSRange?) {
        selectedRange = TextSelectedRange(range: range ?? NSMakeRange(NSNotFound, 0), color: selectText, def: true)
    }

    func clearSelect() {
        selectedRange.range = NSMakeRange(NSNotFound, 0)
    }

    func selectAll(at point: NSPoint) {
        select(supportTagsExpandedRange(targets: targets, range: NSRange(location: 0, length: attributedString.length)))
    }

    func selectWord(at point: NSPoint) {
        select(supportTagsSelectionTarget(targets: targets, at: point)?.range)
    }

    func link(at point: NSPoint) -> (Any, LinkType, NSRange, NSRect)? {
        nil
    }

    func formattedDate(at point: NSPoint) -> (TextViewFormattedDateData, NSRect)? {
        nil
    }

    func drawnSelectedRange(startPoint: NSPoint, currentPoint: NSPoint) -> NSRange {
        guard startPoint.x != -1, startPoint.y != -1, currentPoint.x != -1, currentPoint.y != -1 else { return NSMakeRange(NSNotFound, 0) }
        return supportTagsSelectedRange(targets: targets, start: startPoint, end: currentPoint) ?? NSMakeRange(NSNotFound, 0)
    }

    func drawnCharacterIndex(at point: NSPoint) -> Int {
        -1
    }

    func drawnSelectionRects(size: CGSize) -> [CGRect] {
        let range = selectedRange.range
        guard range.location != NSNotFound, range.length > 0 else { return [] }
        return supportTagsSelectedFrames(targets: targets, range: range)
    }
}

extension ChatSupportTagsRow {
    func supportTagsTexts(frames: [CGRect], into texts: inout [ChatLoomDrawnText]) {
        texts.removeAll { $0.layout is ChatSupportTagsSelectableText }
        let groups = supportTagGroups
        guard !groups.isEmpty, groups.count == frames.count else { return }
        for (tags, frame) in zip(groups, frames) {
            let text = ChatLoomDrawnText(frame: frame, layout: tags.selection, role: .other)
            if let above = texts.lastIndex(where: { $0.selectable && $0.frame.minY < frame.minY }) {
                texts.insert(text, at: above + 1)
            } else {
                texts.append(text)
            }
        }
    }
}
