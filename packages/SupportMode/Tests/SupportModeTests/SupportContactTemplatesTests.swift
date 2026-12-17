import XCTest
import SupportMode

final class SupportContactTemplatesTests: XCTestCase {
    private func choice(_ value: String, isEditing: Bool = false, text: String = "", selection: NSRange = NSRange(location: 0, length: 0), replacing range: NSRange? = nil) -> SupportContactTemplateChoice {
        return supportContactTemplateChoice(value: value, isEditing: isEditing, composerText: text, selection: selection, replacing: range)
    }

    private func confirmed(_ choice: SupportContactTemplateChoice) -> SupportContactTemplate? {
        if case let .confirm(template) = choice {
            return template
        }
        return nil
    }

    func testParsesPhoneNamesAndComment() {
        let template = confirmed(self.choice("contact:+100  Sample Long  Name\nHello\n there "))
        XCTAssertEqual(template?.phone, "+100")
        XCTAssertEqual(template?.firstName, "Sample")
        XCTAssertEqual(template?.lastName, "Long Name")
        XCTAssertEqual(template?.comment, "Hello\n there ")
    }

    func testNoLastNameAndNoComment() {
        let template = confirmed(self.choice("contact:+100 Sample"))
        XCTAssertEqual(template?.lastName, "")
        XCTAssertEqual(template?.comment, "")
        XCTAssertEqual(template?.text, "")
    }

    func testMalformedValues() {
        XCTAssertEqual(self.choice("contact:+100"), .malformed)
        XCTAssertEqual(self.choice("contact:"), .malformed)
        XCTAssertEqual(self.choice("contact:\n+100 Sample"), .malformed)
        XCTAssertEqual(self.choice("contact:+100\tSample"), .malformed)
        XCTAssertEqual(self.choice("Contact:+100 Sample"), .malformed)
    }

    func testMalformedWinsOverEditing() {
        XCTAssertEqual(self.choice("contact:+100", isEditing: true), .malformed)
    }

    func testEditingRefusesValidContact() {
        XCTAssertEqual(self.choice("contact:+100 Sample\nHi", isEditing: true), .finishEditing)
    }

    func testCommentReplacesSlashRange() {
        let template = confirmed(self.choice("contact:+100 Sample\nSee this", text: "Hello /cont", selection: NSRange(location: 11, length: 0), replacing: NSRange(location: 6, length: 5)))
        XCTAssertEqual(template?.text, "Hello See this")
    }

    func testCommentReplacesSelectionWithoutRange() {
        let template = confirmed(self.choice("contact:+100 Sample\nB", text: "A x C", selection: NSRange(location: 2, length: 1)))
        XCTAssertEqual(template?.text, "A B C")
    }

    func testTextIsTrimmed() {
        let template = confirmed(self.choice("contact:+100 Sample\n  spaced  \n", text: " key ", selection: NSRange(location: 4, length: 0), replacing: NSRange(location: 1, length: 3)))
        XCTAssertEqual(template?.text, "spaced")
    }

    func testOutOfRangeKeepsComposerText() {
        let template = confirmed(self.choice("contact:+100 Sample\nHi", text: " abc ", replacing: NSRange(location: 4, length: 5)))
        XCTAssertEqual(template?.text, "abc")
    }

    func testReplyGoesOnContactOnlyWithoutText() {
        XCTAssertTrue(supportContactTemplateReplyGoesOnContact(hasText: false))
        XCTAssertFalse(supportContactTemplateReplyGoesOnContact(hasText: true))
    }

    func testModalResultsAreTheActionNames() {
        XCTAssertEqual(SupportContactTemplateAction(rawValue: "send"), .send)
        XCTAssertEqual(SupportContactTemplateAction(rawValue: "sendWithoutSwitching"), .sendWithoutSwitching)
        XCTAssertNil(SupportContactTemplateAction(rawValue: "cancel"))
    }
}
