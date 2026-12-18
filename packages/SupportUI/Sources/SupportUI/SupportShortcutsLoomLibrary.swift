import Cocoa
import SwiftSignalKit
import TelegramCore
import TelegramContext
import LoomCore
import LoomTelegram
import SupportMode

enum SupportShortcutsLoomLibrary {
    static func make(context: any AccountContextProtocol) -> LoomLibraries {
        let libraries = LoomLibraries(LoomTelegramLibraries.declarations)
        let recorder = SupportShortcutRecorder()
        libraries.implementSource("supportShortcuts.list") { [weak context] _, _, update in
            guard let context, context.account.supportContext != nil else {
                update(.null)
                return {}
            }
            let disposable = (supportKeyShortcutsSignal(engine: context.engine) |> deliverOnMainQueue).start(next: { shortcuts in
                update(supportShortcutsRecord(shortcuts))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implementAction("supportShortcuts.reset") { [weak context] _, _ in
            guard let context, context.account.supportContext != nil else { return }
            _ = updateSupportKeyShortcuts(engine: context.engine, { _ in .defaults }).start()
        }
        libraries.implementAction("supportShortcuts.record") { [weak context] args, call in
            guard let context, context.account.supportContext != nil, args.count == 2, let action = SupportKeyAction(rawValue: args[0].text), let slot = args[1].asInt, slot >= 0, slot < SupportKeyAction.maxCombos else { return }
            recorder.pending = nil
            recorder.start(window: context.window, completion: { [weak context, weak recorder] recording in
                guard let context, case let .combo(combo) = recording else {
                    call.send("recorded", [.string("cancelled"), .string("")] + self.comboArgs(nil))
                    return
                }
                switch supportKeyShortcuts(supportContext: context.account.supportContext).assignment(of: combo, to: action) {
                case .assignable:
                    _ = updateSupportKeyShortcuts(engine: context.engine, { $0.assigning(combo, slot: slot, for: action) }).start()
                    call.send("recorded", [.string("saved"), .string("")] + self.comboArgs(combo))
                case .unchanged:
                    call.send("recorded", [.string("unchanged"), .string("")] + self.comboArgs(combo))
                case .needsModifier:
                    call.send("recorded", [.string("needsModifier"), .string("")] + self.comboArgs(combo))
                case .reservedByApp:
                    call.send("recorded", [.string("reserved"), .string("")] + self.comboArgs(combo))
                case let .usedBy(other):
                    recorder?.pending = (combo, other)
                    call.send("recorded", [.string("usedBy"), .string(other.rawValue)] + self.comboArgs(combo))
                }
            })
        }
        libraries.implementAction("supportShortcuts.stopRecording") { _, _ in
            recorder.stop()
        }
        libraries.implementAction("supportShortcuts.move") { [weak context] args, _ in
            guard let context, context.account.supportContext != nil, args.count == 2, let action = SupportKeyAction(rawValue: args[0].text), let slot = args[1].asInt, slot >= 0, slot < SupportKeyAction.maxCombos, let pending = recorder.pending else { return }
            recorder.pending = nil
            _ = updateSupportKeyShortcuts(engine: context.engine, { $0.moving(pending.combo, from: pending.other, toSlot: slot, of: action) }).start()
        }
        libraries.implementAction("supportShortcuts.remove") { [weak context] args, _ in
            guard let context, context.account.supportContext != nil, args.count == 2, let action = SupportKeyAction(rawValue: args[0].text), let slot = args[1].asInt, slot >= 0 else { return }
            _ = updateSupportKeyShortcuts(engine: context.engine, { $0.removing(slot: slot, from: action) }).start()
        }
        return libraries
    }

    private static func comboArgs(_ combo: SupportKeyCombo?) -> [Value] {
        guard let combo else {
            return [.string(""), .bool(false), .bool(false), .bool(false), .bool(false)]
        }
        let fields = SupportKeyComboFields(combo)
        return [.string(fields.key), .bool(fields.control), .bool(fields.option), .bool(fields.shift), .bool(fields.command)]
    }
}

func supportShortcutsRecord(_ shortcuts: SupportKeyShortcuts) -> Value {
    let actions: [Value] = SupportKeyAction.allCases.map { action in
        let combos: [Value] = shortcuts.combos(action).map { combo in
            let fields = SupportKeyComboFields(combo)
            return .record([
                "key": .string(fields.key),
                "control": .bool(fields.control),
                "option": .bool(fields.option),
                "shift": .bool(fields.shift),
                "command": .bool(fields.command),
            ])
        }
        return .record([
            "id": .string(action.rawValue),
            "combos": .list(combos),
        ])
    }
    return .record([
        "isDefault": .bool(shortcuts.isDefault),
        "actions": .list(actions),
    ])
}

final class SupportShortcutRecorder {
    var pending: (combo: SupportKeyCombo, other: SupportKeyAction)?
    private var monitor: Any?

    deinit {
        self.stop()
    }

    func start(window: NSWindow, completion: @escaping (SupportKeyRecording) -> Void) {
        self.stop()
        self.monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown, handler: { [weak self, weak window] event in
            guard let self, let window, event.window === window else {
                return event
            }
            let recording = supportKeyRecording(keyCode: event.keyCode, modifiers: event.modifierFlags, isRepeat: event.isARepeat)
            if recording == .ignore {
                return nil
            }
            self.stop()
            DispatchQueue.main.async {
                completion(recording)
            }
            return nil
        })
    }

    func stop() {
        if let monitor = self.monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
}
