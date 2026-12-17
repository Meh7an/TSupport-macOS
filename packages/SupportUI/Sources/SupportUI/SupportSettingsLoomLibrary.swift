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
        libraries.implementAction("supportSettings.setPeriod") { [weak context] args, _ in
            guard let context, args.count == 1, let seconds = args[0].asInt, seconds >= 0, seconds <= Int(Int32.max) else { return }
            _ = updateSupportSettingsInteractively(engine: context.engine, { settings in
                var settings = settings
                settings.chatLoadPeriod = Int32(seconds)
                return settings
            }).start()
        }
        libraries.implementAction("supportSettings.setSwitchBehavior") { [weak context] args, _ in
            guard let context, args.count == 1, let raw = args[0].asInt, raw >= 0, raw <= Int(Int32.max), let behavior = SupportSwitchBehavior(rawValue: Int32(raw)) else { return }
            _ = updateSupportSettingsInteractively(engine: context.engine, { settings in
                var settings = settings
                settings.switchBehavior = behavior
                return settings
            }).start()
        }
        libraries.implementSource("supportSettings.loadState") { [weak context] _, _, update in
            guard let context else { return {} }
            let disposable = (context.engine.messages.supportChatListLoadState() |> deliverOnMainQueue).start(next: { state in
                update(loadStateRecord(state))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implementAction("supportSettings.loadMore") { [weak context] args, _ in
            guard let context, args.count == 1, let holeTimestamp = args[0].asInt, holeTimestamp > 0, holeTimestamp <= Int(Int32.max) else { return }
            context.account.supportContext?.loadMoreChats(holeTimestamp: Int32(holeTimestamp))
        }
        return libraries
    }

    private static func record(_ settings: SupportSettings) -> Value {
        var fields: [String: Value] = [:]
        for (item, on) in supportSettingsSwitchValues(settings) {
            fields[item.rawValue] = .bool(on)
        }
        fields["chatLoadPeriod"] = .int(Int(settings.chatLoadPeriod))
        fields["switchBehavior"] = .int(Int(settings.switchBehavior.rawValue))
        return .record(fields)
    }

    private static func loadStateRecord(_ state: SupportChatListLoadState) -> Value {
        switch state {
        case .allLoaded:
            return .record(["state": .string("allLoaded"), "holeTimestamp": .null])
        case .loading:
            return .record(["state": .string("loading"), "holeTimestamp": .null])
        case let .held(holeTimestamp):
            return .record(["state": .string("held"), "holeTimestamp": .int(Int(holeTimestamp))])
        }
    }
}
