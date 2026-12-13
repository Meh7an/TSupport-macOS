import Foundation
import SwiftSignalKit
import TelegramCore
import TelegramContext
import LoomCore
import LoomTelegram
import SupportMode

enum SupportSettingsLoomLibrary {
    static func make(context: any AccountContextProtocol) -> LoomLibraries {
        let libraries = LoomLibraries(LoomTelegramLibraries.declarations)
        libraries.implementSource("supportSettings.settings") { [weak context] _, _, update in
            guard let context else { return {} }
            let settings = context.engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.ApplicationSpecificPreference(key: PreferencesKeys.supportSettings))
            |> map { entry -> SupportSettings in
                return entry?.get(SupportSettings.self) ?? .default
            }
            |> distinctUntilChanged
            |> deliverOnMainQueue
            let disposable = settings.start(next: { settings in
                update(record(settings))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implementAction("supportSettings.set") { [weak context] args, _ in
            guard let context, args.count == 2, let item = SupportSettingsSwitch(rawValue: args[0].text) else { return }
            let on = args[1].isTruthy
            _ = updateSupportSettingsInteractively(engine: context.engine, { settings in
                return supportSettingsSetting(item, to: on, in: settings)
            }).start()
        }
        return libraries
    }

    private static func record(_ settings: SupportSettings) -> Value {
        var fields: [String: Value] = [:]
        for (item, on) in supportSettingsSwitchValues(settings) {
            fields[item.rawValue] = .bool(on)
        }
        return .record(fields)
    }
}
