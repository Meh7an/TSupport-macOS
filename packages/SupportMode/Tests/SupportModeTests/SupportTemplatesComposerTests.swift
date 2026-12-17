import XCTest
@testable import SupportTemplates
@testable import SupportMode

private func parse(_ text: String) -> SupportTemplatesFile {
    return parseSupportTemplatesFile(text.data(using: .utf8)!)
}

private func makeComposer() -> SupportTemplatesComposer {
    let main = parse("""
    {QUESTION}
    Payment failed
    {KEYS}
    payment
    pay
    {VALUE}
    Please try another card.

    {QUESTION}
    How to pay
    {VALUE}
    Use a payment card.

    {QUESTION}
    Delete account
    {KEYS}
    del
    {VALUE}
    Go to the deletion page.

    {QUESTION}
    Café hours
    {KEYS}
    café
    {VALUE}
    We open at nine.
    """)
    return SupportTemplatesComposer(templates: SupportTemplates(files: ["tl_a.txt": main]))
}

private func caret(_ text: String) -> NSRange {
    return NSRange(location: (text as NSString).length, length: 0)
}

final class SupportTemplatesComposerTests: XCTestCase {
    func testAvailabilityNeedsAQuestion() {
        XCTAssertTrue(makeComposer().isAvailable)
        XCTAssertFalse(SupportTemplatesComposer(templates: SupportTemplates(files: [:])).isAvailable)
        XCTAssertFalse(SupportTemplatesComposer(templates: SupportTemplates(files: ["tl_e.txt": SupportTemplatesFile()])).isAvailable)
    }

    func testRowJoinsOriginalKeys() {
        let rows = makeComposer().slash(text: "/pay", selection: caret("/pay"))?.rows ?? []
        XCTAssertEqual(rows.first, SupportTemplateRow(question: "Payment failed", keys: "payment, pay", value: "Please try another card."))
        XCTAssertFalse(rows.first?.isContact ?? true)
        XCTAssertTrue(SupportTemplateRow(question: "", keys: "", value: "contact:+1 A").isContact)
    }

    func testTabOpensWithAutocomplete() {
        let composer = makeComposer()
        XCTAssertEqual(composer.tabAction(text: "hi del", selection: caret("hi del"), autocomplete: true, panelIsOpen: false, backward: false), .open)
    }

    func testTabClosesAnOpenPanelEitherWay() {
        let composer = makeComposer()
        XCTAssertEqual(composer.tabAction(text: "", selection: caret(""), autocomplete: true, panelIsOpen: true, backward: false), .close)
        XCTAssertEqual(composer.tabAction(text: "", selection: caret(""), autocomplete: false, panelIsOpen: true, backward: true), .close)
    }

    func testShiftTabWithoutPanelKeepsItsStockMeaning() {
        XCTAssertEqual(makeComposer().tabAction(text: "del", selection: caret("del"), autocomplete: false, panelIsOpen: false, backward: true), .pass)
    }

    func testTabWithoutTemplatesKeepsItsStockMeaning() {
        let composer = SupportTemplatesComposer(templates: SupportTemplates(files: [:]))
        XCTAssertEqual(composer.tabAction(text: "del", selection: caret("del"), autocomplete: true, panelIsOpen: false, backward: false), .pass)
    }

    func testTabExpandsTheKeyBeforeTheCaretWithoutAutocomplete() {
        let text = "Hi 👋 del"
        let action = makeComposer().tabAction(text: text, selection: caret(text), autocomplete: false, panelIsOpen: false, backward: false)
        XCTAssertEqual(action, .expand(SupportTemplatesReplacement(range: NSRange(location: 6, length: 3), value: "Go to the deletion page.")))
    }

    func testTabExpandsASelectedKey() {
        let text = "x pay y"
        let action = makeComposer().tabAction(text: text, selection: NSRange(location: 2, length: 3), autocomplete: false, panelIsOpen: false, backward: false)
        XCTAssertEqual(action, .expand(SupportTemplatesReplacement(range: NSRange(location: 2, length: 3), value: "Please try another card.")))
    }

    func testTabWithoutAMatchIsSwallowed() {
        let text = "hello"
        XCTAssertEqual(makeComposer().tabAction(text: text, selection: caret(text), autocomplete: false, panelIsOpen: false, backward: false), .swallow)
    }

    func testButtonOpensWithAutocomplete() {
        let text = "del"
        XCTAssertEqual(makeComposer().buttonAction(text: text, selection: caret(text), autocomplete: true, panelIsOpen: false), .open)
    }

    func testButtonExpandsAKeyWithoutAutocomplete() {
        let text = "a del"
        XCTAssertEqual(makeComposer().buttonAction(text: text, selection: caret(text), autocomplete: false, panelIsOpen: false), .expand(SupportTemplatesReplacement(range: NSRange(location: 2, length: 3), value: "Go to the deletion page.")))
    }

    func testButtonOpensWhenNoKeyMatchesWithoutAutocomplete() {
        let text = "hello"
        XCTAssertEqual(makeComposer().buttonAction(text: text, selection: caret(text), autocomplete: false, panelIsOpen: false), .open)
    }

    func testButtonClosesAnOpenPanel() {
        XCTAssertEqual(makeComposer().buttonAction(text: "", selection: caret(""), autocomplete: false, panelIsOpen: true), .close)
    }

    func testButtonWithoutTemplatesDoesNothing() {
        let composer = SupportTemplatesComposer(templates: SupportTemplates(files: [:]))
        XCTAssertEqual(composer.buttonAction(text: "", selection: caret(""), autocomplete: true, panelIsOpen: false), .pass)
    }

    func testSlashAtTextStartListsEveryTemplateInEntryOrder() {
        let slash = makeComposer().slash(text: "/", selection: caret("/"))
        XCTAssertEqual(slash?.range, NSRange(location: 0, length: 1))
        XCTAssertEqual(slash?.rows.map(\.question), ["Café hours", "Delete account", "How to pay", "Payment failed"])
    }

    func testSlashNarrowsByKeyPrefixAndShortestKeyFirst() {
        let text = "Hello /pa"
        let slash = makeComposer().slash(text: text, selection: caret(text))
        XCTAssertEqual(slash?.range, NSRange(location: 6, length: 3))
        XCTAssertEqual(slash?.rows.map(\.question), ["Payment failed"])
    }

    func testSlashQueryIsNormalisedAsAKey() {
        let text = "/CAFE"
        XCTAssertEqual(makeComposer().slash(text: text, selection: caret(text))?.rows.map(\.question), ["Café hours"])
    }

    func testSlashRangeIsUtf16AfterEmoji() {
        let text = "👍🏽,/del"
        let slash = makeComposer().slash(text: text, selection: caret(text))
        XCTAssertEqual(slash?.range, NSRange(location: 5, length: 4))
        XCTAssertEqual(slash?.rows.map(\.question), ["Delete account"])
    }

    func testSlashAfterDotCommaOrNewline() {
        let composer = makeComposer()
        for text in ["a./del", "a,/del", "a\n/del", "a /del"] {
            XCTAssertNotNil(composer.slash(text: text, selection: caret(text)), text)
        }
    }

    func testSlashDoesNotTriggerInsideUrlsOrPaths() {
        let composer = makeComposer()
        for text in ["https://del", "a/del", "/del more", "/del "] {
            XCTAssertNil(composer.slash(text: text, selection: caret(text)), text)
        }
    }

    func testSlashNeedsACollapsedSelection() {
        XCTAssertNil(makeComposer().slash(text: "/del", selection: NSRange(location: 1, length: 3)))
    }

    func testSlashWithoutMatchesIsNil() {
        let text = "/zzz"
        XCTAssertNil(makeComposer().slash(text: text, selection: caret(text)))
    }

    func testSlashFollowsTheCaretInsideText() {
        let text = "/del rest"
        let slash = makeComposer().slash(text: text, selection: NSRange(location: 4, length: 0))
        XCTAssertEqual(slash?.range, NSRange(location: 0, length: 4))
    }

    func testSearchUsesTheTemplateQuery() {
        let composer = makeComposer()
        XCTAssertEqual(composer.search("deletion").map(\.question), ["Delete account"])
        XCTAssertEqual(composer.search(""), [])
    }

    func testSearchFindsWordsAfterOpeningPunctuation() {
        let composer = makeComposer()
        XCTAssertEqual(composer.search("(deletion").map(\.question), ["Delete account"])
        XCTAssertEqual(composer.search("«deletion").map(\.question), ["Delete account"])
        XCTAssertEqual(SupportTemplatesComposer(templates: SupportTemplates(files: ["tl_b.txt": parse("""
        {QUESTION}
        ¿Cómo pagar?
        {VALUE}
        ¡Usa una tarjeta!
        """)])).search("usa").map(\.question), ["¿Cómo pagar?"])
        XCTAssertEqual(composer.search("\"café").map(\.question), ["Café hours"])
    }

    func testRightToLeftFollowsTheFirstStrongCharacter() {
        XCTAssertTrue(supportTemplatesIsRightToLeft("سلام hello"))
        XCTAssertTrue(supportTemplatesIsRightToLeft("12 שלום"))
        XCTAssertFalse(supportTemplatesIsRightToLeft("hello سلام"))
        XCTAssertFalse(supportTemplatesIsRightToLeft(""))
    }
}
