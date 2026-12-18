import Foundation
import InputDataUI
import TelegramContext

public enum SupportLoomScreens {
    public static func register() {
        LoomScreenRegistry.register("support.settings", bundle: .module) { context, _ in
            SupportSettingsLoomLibrary.make(context: context)
        }
        LoomScreenRegistry.register("support.contact_template", bundle: .module)
        LoomScreenRegistry.register("support.shortcut", bundle: .module) { context, _ in
            SupportShortcutsLoomLibrary.make(context: context)
        }
        LoomScreenRegistry.register("support.user_info", bundle: .module) { context, _ in
            SupportUserInfoLoomLibrary.make(context: context)
        }
    }
}
