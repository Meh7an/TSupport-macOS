import Foundation
import InputDataUI
import TelegramContext

public enum SupportLoomScreens {
    public static func register() {
        LoomScreenRegistry.register("support.settings", bundle: .module) { context, _ in
            SupportSettingsLoomLibrary.make(context: context)
        }
    }
}
