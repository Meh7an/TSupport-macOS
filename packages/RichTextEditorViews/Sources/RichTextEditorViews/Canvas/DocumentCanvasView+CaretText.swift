#if canImport(AppKit)
import AppKit
import RichTextEditorCore

@available(macOS 12, *)
extension DocumentCanvasView {
    func caretText() -> RichTextEditorCaretText? {
        guard tableSelection == nil, !hasMarkedText() else { return nil }
        let lo = min(anchor, head), hi = max(anchor, head)
        guard let (region, local) = leafRegion(containingGlobal: lo), hi - region.globalStart <= region.length else { return nil }
        return RichTextEditorCaretText(text: region.layout.attributedString.string, selection: NSRange(location: local, length: hi - lo), offset: region.globalStart)
    }

    func replaceCaretText(_ range: NSRange, of caretText: RichTextEditorCaretText, with text: String) {
        if range.length == 0 && text.isEmpty { return }
        let from = caretText.offset + range.location
        selectedGlobalRange = (from, from + range.length)
        breakUndoCoalescing()
        commitText(text)
        breakUndoCoalescing()
    }
}
#endif
