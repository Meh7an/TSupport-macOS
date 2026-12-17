import XCTest
@testable import SupportTemplates
@testable import SupportMode

private func question(_ question: String, _ keys: [String], _ value: String) -> SupportTemplatesQuestion {
    return SupportTemplatesQuestion(question: question, originalKeys: keys, normalizedKeys: keys.map(supportTemplatesNormalizedKey), value: value)
}

private func fileTarget(_ template: SupportTemplatesQuestion, original: SupportTemplatesQuestion? = nil, status: SupportTemplatesListEntry.Status = .original) -> SupportTemplateEditTarget {
    return .file(name: "tl_main.txt", id: "hello", template: template, original: original ?? template, status: status)
}

final class SupportTemplatesEditorTests: XCTestCase {
    func testKeysAreOnePerLineTrimmedAndDeduplicatedByNormalisedForm() {
        XCTAssertEqual(supportTemplateKeys(fromText: " hi \n\nHI\r\nhello\n   \nHéllo"), ["hi", "hello"])
        XCTAssertEqual(supportTemplateKeys(fromText: ""), [])
    }

    func testInitialFieldsDeduplicateKeysFromAFile() {
        let fields = supportTemplateEditInitialFields(fileTarget(question("Hello", ["hi", "Hi", "hey"], "Answer")))
        XCTAssertEqual(fields, SupportTemplateEditFields(question: "Hello", keys: "hi\nhey", value: "Answer"))
        XCTAssertEqual(supportTemplateEditInitialFields(.newOwn), SupportTemplateEditFields())
    }

    func testDoneNeedsAnAnswerAndAQuestionOrAKey() {
        XCTAssertFalse(supportTemplateEditCanSave(SupportTemplateEditFields(question: "Q", keys: "", value: " \n\r\n")))
        XCTAssertFalse(supportTemplateEditCanSave(SupportTemplateEditFields(question: "  ", keys: "\n", value: "Answer")))
        XCTAssertTrue(supportTemplateEditCanSave(SupportTemplateEditFields(question: "Q", keys: "", value: "Answer")))
        XCTAssertTrue(supportTemplateEditCanSave(SupportTemplateEditFields(question: "", keys: "k", value: "Answer")))
    }

    func testSavingAnOwnTemplateTrimsAndKeepsItsId() {
        let fields = SupportTemplateEditFields(question: "  Own  ", keys: "a\n b \nA", value: "Line\n\r\n")
        guard case let .own(created)? = supportTemplateEditSave(.newOwn, fields: fields) else {
            return XCTFail()
        }
        XCTAssertEqual(created.question, "Own")
        XCTAssertEqual(created.keys, ["a", "b"])
        XCTAssertEqual(created.value, "Line")
        XCTAssertEqual(created.id.count, 16)

        let existing = SupportOwnTemplate(id: "00000000000000ab", question: "Old", keys: [], value: "Old")
        XCTAssertEqual(supportTemplateEditSave(.own(existing), fields: fields), .own(SupportOwnTemplate(id: "00000000000000ab", question: "Own", keys: ["a", "b"], value: "Line")))
        XCTAssertNil(supportTemplateEditSave(.newOwn, fields: SupportTemplateEditFields(question: "Q", value: "")))
    }

    func testSavingAFileTemplateStoresOnlyTheDifferences() {
        let original = question("Hello", ["hi", "hey"], "Answer")
        let fields = SupportTemplateEditFields(question: "Hello", keys: "HI\nyo", value: "New answer")
        XCTAssertEqual(supportTemplateEditSave(fileTarget(original), fields: fields), .edit(file: "tl_main.txt", id: "hello", edit: SupportTemplateEdit(value: "New answer", addedKeys: ["yo"], removedKeys: ["hey"])))
    }

    func testDoneOnADeletedTemplateBringsItBack() {
        let original = question("Hello", ["hi"], "Answer")
        let target = fileTarget(original, status: .removed)
        guard case let .edit(_, _, edit)? = supportTemplateEditSave(target, fields: supportTemplateEditInitialFields(target)) else {
            return XCTFail()
        }
        XCTAssertFalse(edit.isRemoved)
        XCTAssertEqual(edit, SupportTemplateEdit())
    }

    func testTargetsResolveFromTheSourceAndId() {
        let template = question("Hello", ["hi"], "Answer")
        let entry = SupportTemplatesListEntry(id: "hello", template: template, original: template, status: .edited)
        let own = SupportOwnTemplate(id: "00000000000000ab", question: "Own", keys: [], value: "V")
        let lookup: (String) -> SupportOwnTemplate? = { $0 == own.id ? own : nil }
        XCTAssertEqual(supportTemplateEditTarget(source: .file("tl_main.txt"), id: "hello", entries: [entry], own: lookup), .file(name: "tl_main.txt", id: "hello", template: template, original: template, status: .edited))
        XCTAssertNil(supportTemplateEditTarget(source: .file("tl_main.txt"), id: "gone", entries: [entry], own: lookup))
        XCTAssertEqual(supportTemplateEditTarget(source: .own, id: "", entries: [], own: lookup), .newOwn)
        XCTAssertEqual(supportTemplateEditTarget(source: .own, id: own.id, entries: [], own: lookup), .own(own))
        XCTAssertNil(supportTemplateEditTarget(source: .own, id: "0000000000000001", entries: [], own: lookup))
    }

    func testSourcesAndStatusNames() {
        XCTAssertEqual(supportTemplatesSource(kind: "own", file: ""), .own)
        XCTAssertEqual(supportTemplatesSource(kind: "file", file: "tl_a.txt"), .file("tl_a.txt"))
        XCTAssertNil(supportTemplatesSource(kind: "file", file: ""))
        XCTAssertNil(supportTemplatesSource(kind: "other", file: "tl_a.txt"))
        XCTAssertEqual(supportTemplatesStatusName(.original), "original")
        XCTAssertEqual(supportTemplatesStatusName(.edited), "edited")
        XCTAssertEqual(supportTemplatesStatusName(.removed), "removed")
    }

    func testSearchFoldingIgnoresCaseDiacriticsAndWidth() {
        XCTAssertEqual(supportTemplatesSearchFolded("Réinitialiser ＡＢ"), "reinitialiser ab")
    }

    func testExportName() {
        XCTAssertEqual(supportTemplatesExportName(.own), "tl_my_templates.txt")
        XCTAssertEqual(supportTemplatesExportName(.file("tl_main.txt")), "tl_main.txt")
    }
}
