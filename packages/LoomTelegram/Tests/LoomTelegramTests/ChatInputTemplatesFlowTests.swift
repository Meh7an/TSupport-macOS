// Legacy behaviour (SupportTemplatesInput and ContextSupportTemplateRowItem on feature/support-mode), each asserted below:
// 1. An update shows the rows with the first one selected; a new mode clears the search query (update).
// 2. The search mode shows a search field and the hint when nothing matches; the slash list has neither (search field).
// 3. Typing in the search field asks the composer to search; nothing is asked in the slash list (search).
// 4. Down and Up move the selection and reveal the row; at an edge the slash list passes the key to the composer and the search panel keeps it (arrows).
// 5. Return inserts the selected template; with no rows it passes in the slash list (return).
// 6. Escape closes the panel; Tab closes the search panel and passes in the slash list (escape and tab).
// 7. A tap selects and inserts that row (tap).
// 8. focusSearch focuses the search field only in the search mode (focus).
// 9. Rows read the question as the VoiceOver label and the keys and value as its value, as the legacy row item (accessibility).
import XCTest
@testable import LoomCore
import LoomCompiler
import LoomTelegram

final class ChatInputTemplatesFlowTests: XCTestCase {
    private var calls: [String] = []

    private static func rows(_ count: Int) -> Value {
        return .list((0 ..< count).map { index in
            return .record([
                "id": .string("template.\(index)"),
                "question": .string("Question \(index)"),
                "keys": .string("key\(index)"),
                "value": .string("Answer \(index)"),
                "questionRtl": .bool(false),
                "keysRtl": .bool(false),
                "valueRtl": .bool(false),
            ])
        })
    }

    private func makeRuntime() throws -> LoomRuntime {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let source = try String(contentsOf: root.appendingPathComponent("ChatUI/Sources/ChatUI/Loom/chat.input.templates.loom"), encoding: .utf8)
        let libraries = LoomTelegramLibraries.registry()
        libraries.implementAction("supportTemplatesPanel.choose") { [unowned self] args, _ in
            self.calls.append("choose:" + args[0].text)
        }
        libraries.implementAction("supportTemplatesPanel.search") { [unowned self] args, _ in
            self.calls.append("search:" + args[0].text)
        }
        libraries.implementAction("supportTemplatesPanel.dismiss") { [unowned self] _, _ in
            self.calls.append("dismiss")
        }
        libraries.implementAction("ui.pass") { [unowned self] _, _ in
            self.calls.append("pass")
        }
        libraries.implementAction("ui.revealMinimal") { [unowned self] args, _ in
            self.calls.append("reveal:" + args[0].text + ":" + args[1].text)
        }
        libraries.implementAction("ui.focus") { [unowned self] args, _ in
            self.calls.append("focus:" + args[0].text)
        }
        let document = try Document(data: LoomCompiler.compile(source, prelude: LoomPrelude.telegram, libraries: libraries, trust: .app).encoded())
        let runtime = LoomRuntime(document: document, lazy: false, libraries: libraries, trust: .app)
        runtime.set("width", .int(400))
        _ = runtime.flush()
        return runtime
    }

    private func find(_ runtime: LoomRuntime, _ id: String) -> Element? {
        var found: Element?
        func visit(_ element: Element) {
            if found == nil {
                if element.style.id == id {
                    found = element
                } else {
                    element.children.forEach(visit)
                }
            }
        }
        visit(runtime.root)
        return found
    }

    private func update(_ runtime: LoomRuntime, _ mode: String, _ count: Int) {
        XCTAssertTrue(runtime.handle("update", [.string(mode), Self.rows(count)]))
        _ = runtime.flush()
    }

    private func key(_ runtime: LoomRuntime, _ name: String) {
        XCTAssertTrue(runtime.handle("navKey", [.string(name)]))
        _ = runtime.flush()
    }

    func testUpdateSelectsTheFirstRowAndANewModeClearsTheQuery() throws {
        let runtime = try makeRuntime()
        update(runtime, "search", 3)
        XCTAssertEqual(runtime.value(of: "selected"), .int(0))
        runtime.set("query", .string("pay"))
        update(runtime, "search", 1)
        XCTAssertEqual(runtime.value(of: "query"), .string("pay"))
        update(runtime, "slash", 2)
        XCTAssertEqual(runtime.value(of: "query"), .string(""))
        update(runtime, "slash", 0)
        XCTAssertEqual(runtime.value(of: "selected"), .int(-1))
    }

    func testSearchModeShowsTheFieldAndTheHint() throws {
        let runtime = try makeRuntime()
        update(runtime, "search", 0)
        XCTAssertNotNil(find(runtime, "templatesSearch"))
        XCTAssertNotNil(find(runtime, "templatesHint"))
        update(runtime, "search", 2)
        XCTAssertNil(find(runtime, "templatesHint"))
        update(runtime, "slash", 2)
        XCTAssertNil(find(runtime, "templatesSearch"))
        XCTAssertNil(find(runtime, "templatesHint"))
    }

    func testTypingSearchesOnlyInTheSearchMode() throws {
        let runtime = try makeRuntime()
        update(runtime, "search", 2)
        XCTAssertTrue(runtime.handle("search", [.string("templatesSearch"), .string("card")]))
        update(runtime, "slash", 2)
        XCTAssertTrue(runtime.handle("search", [.string("templatesSearch"), .string("x")]))
        XCTAssertEqual(calls, ["search:card"])
    }

    func testArrowsMoveAndPassAtTheEdgeOnlyInTheSlashList() throws {
        let runtime = try makeRuntime()
        update(runtime, "slash", 3)
        key(runtime, "down")
        key(runtime, "down")
        XCTAssertEqual(runtime.value(of: "selected"), .int(2))
        key(runtime, "down")
        XCTAssertEqual(calls, ["reveal:template.1:top", "reveal:template.2:top", "pass"])
        calls = []
        update(runtime, "search", 3)
        key(runtime, "up")
        XCTAssertEqual(runtime.value(of: "selected"), .int(0))
        XCTAssertEqual(calls, [])
        key(runtime, "down")
        XCTAssertEqual(calls, ["reveal:template.1:top"])
        calls = []
        update(runtime, "slash", 0)
        key(runtime, "up")
        XCTAssertEqual(calls, ["pass"])
    }

    func testReturnInsertsTheSelectedRow() throws {
        let runtime = try makeRuntime()
        update(runtime, "slash", 3)
        key(runtime, "down")
        key(runtime, "return")
        XCTAssertEqual(calls.last, "choose:1")
        calls = []
        update(runtime, "slash", 0)
        key(runtime, "return")
        XCTAssertEqual(calls, ["pass"])
        calls = []
        update(runtime, "search", 0)
        key(runtime, "return")
        XCTAssertEqual(calls, [])
    }

    func testEscapeClosesAndTabClosesOnlyTheSearchPanel() throws {
        let runtime = try makeRuntime()
        update(runtime, "slash", 2)
        key(runtime, "escape")
        key(runtime, "tab")
        XCTAssertEqual(calls, ["dismiss", "pass"])
        calls = []
        update(runtime, "search", 2)
        key(runtime, "tab")
        XCTAssertEqual(calls, ["dismiss"])
    }

    func testTapSelectsAndInsertsTheRow() throws {
        let runtime = try makeRuntime()
        update(runtime, "search", 3)
        let row = try XCTUnwrap(find(runtime, "template.2"))
        runtime.perform(action: try XCTUnwrap(row.style.onTap), on: row)
        _ = runtime.flush()
        XCTAssertEqual(runtime.value(of: "selected"), .int(2))
        XCTAssertEqual(calls, ["choose:2"])
    }

    func testFocusSearchOnlyInTheSearchMode() throws {
        let runtime = try makeRuntime()
        update(runtime, "slash", 2)
        XCTAssertTrue(runtime.handle("focusSearch"))
        update(runtime, "search", 2)
        XCTAssertTrue(runtime.handle("focusSearch"))
        _ = runtime.flush()
        XCTAssertEqual(calls, ["focus:templatesSearch"])
    }

    func testRowsReadTheQuestionAndTheirKeysAndValue() throws {
        let runtime = try makeRuntime()
        update(runtime, "search", 1)
        let row = try XCTUnwrap(find(runtime, "template.0"))
        XCTAssertEqual(row.style.accessibilityLabel, "Question 0")
        XCTAssertEqual(row.style.accessibilityValue, .string("key0\nAnswer 0"))
        XCTAssertEqual(row.style.accessibilityRole, "button")
    }
}
