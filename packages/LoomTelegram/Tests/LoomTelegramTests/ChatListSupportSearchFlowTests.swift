// Legacy behaviour (SupportRecentHashtagRowItem and ChatListMessageRowItem's support badge on feature/support-mode), each asserted below:
// 1. A recent hashtag row shows the hashtag beside a hashtag icon and reads "Recent search, <hashtag>" as a button (hashtag row).
// 2. Clicking it applies it, right-click shows its menu and the VoiceOver Delete action removes it (hashtag actions).
// 3. A selected hashtag row draws the selected icon (hashtag selection).
// 4. A grouped message row shows the chat's unread count; a row without unread messages shows none (message badge).
import XCTest
import LoomCompiler
@testable import LoomCore
import LoomTelegram

final class ChatListSupportSearchFlowTests: XCTestCase {
    private final class Events: LoomRuntimeDelegate {
        var actions: [String] = []
        var arguments: [[Value]] = []

        func loomRuntimeNeedsFlush(_ runtime: LoomRuntime) {}

        func loomRuntime(_ runtime: LoomRuntime, emitted name: String, args: [Value]) {
            actions.append(name)
            arguments.append(args)
        }
    }

    private func runtime(events: Events, configure: (LoomLibraries) -> Void = { _ in }) throws -> LoomRuntime {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let url = root.appendingPathComponent("ChatListUI/Sources/ChatListUI/Loom/chatlist.search.loom")
        let libraries = LoomTelegramLibraries.registry()
        configure(libraries)
        let document = try LoomCompiler.compile(String(contentsOf: url, encoding: .utf8), prelude: LoomPrelude.telegram, libraries: libraries, trust: .app)
        let runtime = LoomRuntime(document: try Document(data: document.encoded()), libraries: libraries, trust: .app)
        runtime.delegate = events
        return runtime
    }

    private func elements(_ runtime: LoomRuntime) -> [Element] {
        var all: [Element] = []
        func collect(_ element: Element) {
            all.append(element)
            for index in 0..<element.rowCount { _ = runtime.realize(element, row: index) }
            element.children.forEach(collect)
        }
        collect(runtime.root)
        return all
    }

    private func hashtagRow(_ hashtag: String, token: Int) -> Value {
        return .record([
            "kind": .string("hashtag"), "id": .string("hashtag." + hashtag), "token": .int(token), "height": .int(40),
            "title": .string(hashtag), "label": .string("Recent search, " + hashtag), "deleteLabel": .string("Delete"), "divider": .bool(true),
        ])
    }

    func testHashtagRow() throws {
        let events = Events()
        let runtime = try runtime(events: events)
        runtime.set("results", .list([hashtagRow("#order", token: 3)]))
        _ = runtime.flush()
        let views = elements(runtime)
        let row = try XCTUnwrap(views.first { $0.style.id == "hashtag.#order" })
        XCTAssertEqual(row.style.accessibilityLabel, "Recent search, #order")
        XCTAssertTrue(views.contains { $0.kind == .text && $0.style.text == "#order" })
        XCTAssertTrue(views.contains { $0.style.image == "icon.supportRecentHashtag" })
    }

    func testHashtagActions() throws {
        let events = Events()
        let runtime = try runtime(events: events)
        runtime.set("results", .list([hashtagRow("#order", token: 3)]))
        _ = runtime.flush()
        let row = try XCTUnwrap(elements(runtime).first { $0.style.id == "hashtag.#order" })
        runtime.perform(action: try XCTUnwrap(row.style.onTap), on: row)
        runtime.perform(action: try XCTUnwrap(row.style.onMenu), on: row)
        XCTAssertEqual(row.style.accessibilityAction, "Delete")
        runtime.perform(action: try XCTUnwrap(row.style.onAccessibilityAction), on: row, arguments: [.int(0)])
        XCTAssertEqual(events.actions, ["open", "menu", "hashtagDelete"])
        XCTAssertEqual(events.arguments, Array(repeating: [.string("hashtag.#order"), .int(3)], count: 3))
    }

    func testHashtagSelection() throws {
        let events = Events()
        let runtime = try runtime(events: events)
        runtime.set("results", .list([hashtagRow("#order", token: 3)]))
        runtime.set("selected", .string("hashtag.#order"))
        _ = runtime.flush()
        let views = elements(runtime)
        XCTAssertTrue(views.contains { $0.style.image == "icon.supportRecentHashtagActive" })
        XCTAssertFalse(views.contains { $0.style.image == "icon.supportRecentHashtag" })
    }

    func testMessageBadge() throws {
        let events = Events()
        let runtime = try runtime(events: events) { libraries in
            libraries.implement("chatList.searchMessage") { arguments in
                guard let key = arguments.first?.asString else { return .null }
                var fields: [String: Value] = [
                    "id": .string(key), "token": arguments[1], "kind": .string("message"), "height": .int(70),
                    "title": .string("Chat"), "date": .string("12:00"), "label": .string("Chat, preview"),
                    "inset": .double(70), "titleWidth": .double(120), "previewTop": .double(30), "previewWidth": .double(200),
                    "preview": .list([.record(["text": .string("Preview")])]),
                ]
                if key == "message.badge" {
                    fields["badge"] = .string("3")
                    fields["muted"] = .bool(true)
                }
                return .record(fields)
            }
        }
        runtime.set("results", .list(["message.badge", "message.plain"].enumerated().map { index, key in
            Value.record(["kind": .string("message"), "id": .string(key), "token": .int(index + 1), "height": .int(70), "deferred": .bool(true)])
        }))
        _ = runtime.flush()
        let views = elements(runtime)
        let badges = views.filter { $0.kind == .text && $0.style.text == "3" }
        XCTAssertEqual(badges.count, 1)
    }
}
