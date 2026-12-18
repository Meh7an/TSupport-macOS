import Foundation
import SwiftSignalKit
import TelegramCore
import TelegramContext
import LoomCore
import LoomTelegram
import SupportMode

enum ShortcutListLoomLibrary {
    static func make(context: any AccountContextProtocol) -> LoomLibraries {
        let libraries = LoomLibraries(LoomTelegramLibraries.declarations)
        libraries.implementSource("supportShortcuts.list") { [weak context] _, _, update in
            guard let context, context.account.supportContext != nil else {
                update(.null)
                return {}
            }
            let disposable = (supportKeyShortcutsSignal(engine: context.engine) |> deliverOnMainQueue).start(next: { shortcuts in
                update(self.record(shortcuts))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implementAction("supportShortcuts.reset") { [weak context] _, _ in
            guard let context, context.account.supportContext != nil else { return }
            _ = updateSupportKeyShortcuts(engine: context.engine, { _ in .defaults }).start()
        }
        return libraries
    }

    private static func record(_ shortcuts: SupportKeyShortcuts) -> Value {
        let actions: [Value] = SupportKeyAction.allCases.map { action in
            let combos: [Value] = shortcuts.combos(action).map { combo in
                let fields = SupportKeyComboFields(combo)
                return .record(["key": .string(fields.key), "control": .bool(fields.control), "option": .bool(fields.option), "shift": .bool(fields.shift), "command": .bool(fields.command)])
            }
            return .record(["id": .string(action.rawValue), "combos": .list(combos)])
        }
        return .record(["isDefault": .bool(shortcuts.isDefault), "actions": .list(actions)])
    }
}
