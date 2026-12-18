#if canImport(AppKit)
import XCTest
import AppKit
@testable import RichTextEditorViews
import RichTextEditorCore

@available(macOS 12, *)
final class CanvasCaretTextTests: XCTestCase {
    private func canvas(_ texts: [String]) -> DocumentCanvasView {
        let v = DocumentCanvasView()
        v.setParagraphs(texts.enumerated().map {
            ParagraphBlock(id: BlockID("p\($0.offset)"), runs: [TextRun(text: $0.element)])
        }, width: 300)
        v.frame = CGRect(x: 0, y: 0, width: 300, height: 300); v.layoutSubtreeIfNeeded()
        return v
    }

    private func text(_ v: DocumentCanvasView, _ index: Int = 0) -> String {
        return (v.boxes[index] as! BlockBox).currentParagraph().text
    }

    private func type(_ v: DocumentCanvasView, _ um: UndoManager, _ string: String) {
        for character in string {
            um.beginUndoGrouping(); v.commitText(String(character)); um.endUndoGrouping()
        }
    }

    func test_caretText_isTheCaretParagraphInUtf16() {
        let v = canvas(["Alpha", "Hi \u{1F44B} del"])
        let start = v.boxes[1].textStart
        v.selectedGlobalRange = (start + 9, start + 9)
        XCTAssertEqual(v.caretText(), RichTextEditorCaretText(text: "Hi \u{1F44B} del", selection: NSRange(location: 9, length: 0), offset: start))
    }

    func test_caretText_keepsASelectionInsideOneParagraph() {
        let v = canvas(["one two"])
        let start = v.boxes[0].textStart
        v.selectedGlobalRange = (start + 4, start + 7)
        XCTAssertEqual(v.caretText()?.selection, NSRange(location: 4, length: 3))
    }

    func test_caretText_isNilAcrossParagraphs() {
        let v = canvas(["Alpha", "Beta"])
        v.selectedGlobalRange = (v.boxes[0].textStart + 2, v.boxes[1].textStart + 2)
        XCTAssertNil(v.caretText())
    }

    func test_replacingATypedKeyIsItsOwnUndoStep() {
        let v = canvas([""])
        let um = UndoManager(); um.groupsByEvent = false
        v.undoManagerOverride = um
        v.selectedGlobalRange = (v.boxes[0].textStart, v.boxes[0].textStart)
        type(v, um, "del")
        let caret = v.caretText()!
        um.beginUndoGrouping(); v.replaceCaretText(NSRange(location: 0, length: 3), of: caret, with: "Answer"); um.endUndoGrouping()
        type(v, um, "!")
        XCTAssertEqual(text(v), "Answer!")
        um.undo()
        XCTAssertEqual(text(v), "Answer")
        um.undo()
        XCTAssertEqual(text(v), "del")
    }

    func test_insertingAtACollapsedCaretIsItsOwnUndoStep() {
        let v = canvas([""])
        let um = UndoManager(); um.groupsByEvent = false
        v.undoManagerOverride = um
        v.selectedGlobalRange = (v.boxes[0].textStart, v.boxes[0].textStart)
        type(v, um, "Hi ")
        let caret = v.caretText()!
        um.beginUndoGrouping(); v.replaceCaretText(caret.selection, of: caret, with: "X"); um.endUndoGrouping()
        type(v, um, "y")
        XCTAssertEqual(text(v), "Hi Xy")
        XCTAssertEqual(v.head, v.boxes[0].textStart + 5)
        um.undo()
        XCTAssertEqual(text(v), "Hi X")
        um.undo()
        XCTAssertEqual(text(v), "Hi ")
    }

    func test_emptyValueDeletesTheKey() {
        let v = canvas(["a del"])
        let start = v.boxes[0].textStart
        v.selectedGlobalRange = (start + 5, start + 5)
        let caret = v.caretText()!
        v.replaceCaretText(NSRange(location: 2, length: 3), of: caret, with: "")
        XCTAssertEqual(text(v), "a ")
        XCTAssertEqual(v.head, start + 2)
    }

    func test_textOrSelectionChangeFiresOnEditsAndCaretMoves() {
        let v = canvas(["Alpha"])
        var count = 0
        v.onTextOrSelectionChange = { count += 1 }
        v.selectedGlobalRange = (v.boxes[0].textStart, v.boxes[0].textStart)
        v.commitText("x")
        XCTAssertGreaterThanOrEqual(count, 2)
    }
}
#endif
