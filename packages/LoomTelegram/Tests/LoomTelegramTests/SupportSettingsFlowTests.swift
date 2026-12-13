// Legacy behaviour (SupportSettingsController, InputDataController on feature/support-mode), each asserted below:
// 1. Title Support.Settings.Title and analytics settings.support; no rows until the stored settings arrive (meta, waits for settings).
// 2. One switch, Send all messages without sound, shows the stored sendAllSilently value (switch follows settings).
// 3. Tapping the switch stores the opposite value through supportSettings.set; later taps follow the updated settings (switch follows settings).
// 4. Opened from settings search with a focus, the screen reveals that row; without a focus it reveals nothing (focus).
import XCTest
@testable import LoomCore
import LoomCompiler
import LoomTelegram

final class SupportSettingsFlowTests: XCTestCase {
    private var calls: [String] = []
    private var update: ((Value) -> Void)?

    private func makeRuntime(settings: Value?, focus: String = "") throws -> LoomRuntime {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let source = try String(contentsOf: root.appendingPathComponent("SupportUI/Sources/SupportUI/Loom/support.settings.loom"), encoding: .utf8)
        let libraries = LoomTelegramLibraries.registry()
        libraries.implementSource("supportSettings.settings") { [unowned self] _, _, update in
            self.update = update
            if let settings {
                update(settings)
            }
            return {}
        }
        libraries.implementAction("supportSettings.set") { [unowned self] args, _ in
            self.calls.append("set:" + args[0].text + ":" + (args[1].isTruthy ? "on" : "off"))
        }
        libraries.implementAction("ui.reveal") { [unowned self] args, _ in
            self.calls.append("reveal:" + args[0].text)
        }
        let document = try Document(data: LoomCompiler.compile(source, prelude: LoomPrelude.telegram, libraries: libraries, trust: .app).encoded())
        XCTAssertEqual(document.title, "Support.Settings.Title")
        XCTAssertEqual(document.meta["analytics"], .string("settings.support"))
        let runtime = LoomRuntime(document: document, libraries: libraries, trust: .app)
        runtime.set("focus", .string(focus))
        runtime.activateSources()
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

    private func tap(_ runtime: LoomRuntime, _ id: String) throws {
        let element = try XCTUnwrap(find(runtime, id), id)
        runtime.perform(action: try XCTUnwrap(element.style.onTap), on: element)
        _ = runtime.flush()
    }

    func testNoRowsUntilTheSettingsArrive() throws {
        let runtime = try makeRuntime(settings: nil)
        XCTAssertNil(find(runtime, "sendAllSilently"))
        XCTAssertTrue(runtime.handle("toggle", [.string("sendAllSilently")]))
        XCTAssertEqual(calls, [])
        update?(.record(["sendAllSilently": .bool(false)]))
        _ = runtime.flush()
        XCTAssertNotNil(find(runtime, "sendAllSilently"))
    }

    func testSwitchFollowsTheStoredSettings() throws {
        let runtime = try makeRuntime(settings: .record(["sendAllSilently": .bool(false)]))
        try tap(runtime, "sendAllSilently")
        XCTAssertEqual(calls, ["set:sendAllSilently:on"])
        update?(.record(["sendAllSilently": .bool(true)]))
        _ = runtime.flush()
        try tap(runtime, "sendAllSilently")
        XCTAssertEqual(calls, ["set:sendAllSilently:on", "set:sendAllSilently:off"])
    }

    func testFocusRevealsTheRowOnAppear() throws {
        let focused = try makeRuntime(settings: .record(["sendAllSilently": .bool(false)]), focus: "sendAllSilently")
        XCTAssertTrue(focused.handle("appear"))
        XCTAssertEqual(calls, ["reveal:sendAllSilently"])
        calls = []
        let plain = try makeRuntime(settings: .record(["sendAllSilently": .bool(false)]))
        XCTAssertTrue(plain.handle("appear"))
        XCTAssertEqual(calls, [])
    }
}
