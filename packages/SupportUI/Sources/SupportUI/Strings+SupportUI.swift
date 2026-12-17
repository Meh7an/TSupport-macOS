import Foundation
import Localization

enum L {
    enum support {
        static var chatLoadingAll: String { Localization.translate(key: "Support.ChatLoading.All", hash: 0x8785c26beee3ecc8) }
        static var chatLoadingAllAction: String { Localization.translate(key: "Support.ChatLoading.AllAction", hash: 0x89f8f7ce3593d658) }
        static var chatLoadingAllText: String { Localization.translate(key: "Support.ChatLoading.AllText", hash: 0xa81c57866908380d) }
        static var chatLoadingAllTitle: String { Localization.translate(key: "Support.ChatLoading.AllTitle", hash: 0x85752115043dc749) }
        static var chatLoadingHeader: String { Localization.translate(key: "Support.ChatLoading.Header", hash: 0xb6bf204426198513) }
        static var chatLoadingInfo: String { Localization.translate(key: "Support.ChatLoading.Info", hash: 0x6d0ba8a0bc256278) }
        static var chatLoadingLoadAction: String { Localization.translate(key: "Support.ChatLoading.LoadAction", hash: 0x77f9f7170dfc9419) }
        static var chatLoadingLoadMore: String { Localization.translate(key: "Support.ChatLoading.LoadMore", hash: 0xd5ae918828026de8) }
        static var chatLoadingLoadedBackTo: String { Localization.translate(key: "Support.ChatLoading.LoadedBackTo", hash: 0xe8d79c50aa502584) }
        static var chatLoadingLoading: String { Localization.translate(key: "Support.ChatLoading.Loading", hash: 0x853467f17d0da708) }
        static var chatLoadingMonthText: String { Localization.translate(key: "Support.ChatLoading.MonthText", hash: 0x689538c6a7a5cbac) }
        static var chatLoadingMonthTitle: String { Localization.translate(key: "Support.ChatLoading.MonthTitle", hash: 0x0bea8e23bd1a0453) }
        static var chatLoadingPeriodDay: String { Localization.translate(key: "Support.ChatLoading.Period.Day", hash: 0x166fc420d6e0995d) }
        static var chatLoadingPeriodMonth: String { Localization.translate(key: "Support.ChatLoading.Period.Month", hash: 0x69c7445d6b3443d3) }
        static var chatLoadingPeriodWeek: String { Localization.translate(key: "Support.ChatLoading.Period.Week", hash: 0xbf39355c3b7ec628) }
        static var chatLoadingPeriodYear: String { Localization.translate(key: "Support.ChatLoading.Period.Year", hash: 0x440d2fd3aadb03d2) }
        static var chatLoadingYearText: String { Localization.translate(key: "Support.ChatLoading.YearText", hash: 0x3adfefc683adb79f) }
        static var chatLoadingYearTitle: String { Localization.translate(key: "Support.ChatLoading.YearTitle", hash: 0xd96dd24797f5b3e2) }
        static var fixOrderInfo: String { Localization.translate(key: "Support.FixOrder.Info", hash: 0x04cd3ac9137f504a) }
        static var fixOrderTitle: String { Localization.translate(key: "Support.FixOrder.Title", hash: 0x7c117ebcb39b5719) }
        static var hideOutgoingOnlyInfo: String { Localization.translate(key: "Support.HideOutgoingOnly.Info", hash: 0x4d59a3c29a5f3e87) }
        static var hideOutgoingOnlyTitle: String { Localization.translate(key: "Support.HideOutgoingOnly.Title", hash: 0xdff2a7e4a18dcaef) }
        static var modeLostRestart: String { Localization.translate(key: "Support.Mode.LostRestart", hash: 0x5a95bff479d8832e) }
        static var modeLostText: String { Localization.translate(key: "Support.Mode.LostText", hash: 0xa99c675d0b92f75e) }
        static var modeLostTitle: String { Localization.translate(key: "Support.Mode.LostTitle", hash: 0x6f122d5d654537c7) }
        static var quietAutoDownload: String { Localization.translate(key: "Support.Quiet.AutoDownload", hash: 0x0516d9483db21be9) }
        static var quietHideProfilePhotos: String { Localization.translate(key: "Support.Quiet.HideProfilePhotos", hash: 0x0b1f4fbe75e4f03d) }
        static var quietInAppNotifications: String { Localization.translate(key: "Support.Quiet.InAppNotifications", hash: 0xd8907a57aca61e5e) }
        static var quietInfo: String { Localization.translate(key: "Support.Quiet.Info", hash: 0x807448235aa801b7) }
        static var settingsSendSilently: String { Localization.translate(key: "Support.Settings.SendSilently", hash: 0x9a21cc02048f9e30) }
        static var settingsTitle: String { Localization.translate(key: "Support.Settings.Title", hash: 0xf399cc36318cebab) }
        static var switchingHeader: String { Localization.translate(key: "Support.Switching.Header", hash: 0xdcda1e4a1f361e21) }
        static var switchingJustSend: String { Localization.translate(key: "Support.Switching.JustSend", hash: 0x7baa6b765233a8f4) }
        static var switchingNext: String { Localization.translate(key: "Support.Switching.Next", hash: 0x3fb33db89b94887a) }
        static var switchingPrevious: String { Localization.translate(key: "Support.Switching.Previous", hash: 0x0a28ea115088dd39) }
        static var templatesAutocomplete: String { Localization.translate(key: "Support.Templates.Autocomplete", hash: 0x7370d02f999d5a03) }
        static var templatesChooseFolder: String { Localization.translate(key: "Support.Templates.ChooseFolder", hash: 0x0dfdc125c6f18ae5) }
        static var templatesErrorFolder: String { Localization.translate(key: "Support.Templates.ErrorFolder", hash: 0xc805124293f514fa) }
        static var templatesErrorImport: String { Localization.translate(key: "Support.Templates.ErrorImport", hash: 0x83e043ea7a177343) }
        static var templatesErrorInvalidUrl: String { Localization.translate(key: "Support.Templates.ErrorInvalidUrl", hash: 0x082d9c692d289b51) }
        static var templatesErrorNoTemplates: String { Localization.translate(key: "Support.Templates.ErrorNoTemplates", hash: 0x0c40af73e7fd2402) }
        static var templatesErrorNotText: String { Localization.translate(key: "Support.Templates.ErrorNotText", hash: 0x823a6929240ffa08) }
        static var templatesErrorSave: String { Localization.translate(key: "Support.Templates.ErrorSave", hash: 0xf556605175e68ef9) }
        static var templatesErrorTooLarge: String { Localization.translate(key: "Support.Templates.ErrorTooLarge", hash: 0x2bb212ea81754f81) }
        static var templatesErrorUnreadable: String { Localization.translate(key: "Support.Templates.ErrorUnreadable", hash: 0xaa668597903d4f91) }
        static var templatesErrorUpdateHttp: String { Localization.translate(key: "Support.Templates.ErrorUpdateHttp", hash: 0xe7bfea3decbc947c) }
        static var templatesErrorUpdateNetwork: String { Localization.translate(key: "Support.Templates.ErrorUpdateNetwork", hash: 0xdab8cbc7d1850c98) }
        static var templatesErrorUpdateNoData: String { Localization.translate(key: "Support.Templates.ErrorUpdateNoData", hash: 0xee8183c7a73d3cf6) }
        static var templatesErrorUpdateNoTemplates: String { Localization.translate(key: "Support.Templates.ErrorUpdateNoTemplates", hash: 0x864335175157fc1f) }
        static var templatesErrorUpdateNotText: String { Localization.translate(key: "Support.Templates.ErrorUpdateNotText", hash: 0x25d4b2eda5c8db1f) }
        static var templatesErrorUpdateTooLarge: String { Localization.translate(key: "Support.Templates.ErrorUpdateTooLarge", hash: 0x215154d69334306c) }
        static var templatesErrorWrongName: String { Localization.translate(key: "Support.Templates.ErrorWrongName", hash: 0x2208f05a126e70cc) }
        static var templatesErrorsTitle: String { Localization.translate(key: "Support.Templates.ErrorsTitle", hash: 0xd6568b92ab42a584) }
        static var templatesFileInfoUrl: String { Localization.translate(key: "Support.Templates.FileInfoUrl", hash: 0x1efc3dfbaed97b6a) }
        static func templatesFileTemplates(_ p1: Int) -> String { Localization.translate(key: "Support.Templates.FileTemplates_other", pluralHashes: .init(zeroHolder: 0x463a2aae29b8f669, zero: 0xfde9684444432401, one: 0xcb50d3594d59a53a, two: 0xaae7a8645b0db807, few: 0x9fe011ac6cffb0cd, many: 0x18c4711f6b8d2584, other: 0x9bbfb3cacb323f86), [p1]) }
        static var templatesFolder: String { Localization.translate(key: "Support.Templates.Folder", hash: 0x9ed2ff66dc29eb7c) }
        static var templatesFolderInfo: String { Localization.translate(key: "Support.Templates.FolderInfo", hash: 0x772293912a609e79) }
        static var templatesHeader: String { Localization.translate(key: "Support.Templates.Header", hash: 0xa8c8e41a125b4cb9) }
        static var templatesLastReload: String { Localization.translate(key: "Support.Templates.LastReload", hash: 0x0ed84e84d71ae6df) }
        static var templatesNoFolder: String { Localization.translate(key: "Support.Templates.NoFolder", hash: 0x95cade03228dd737) }
        static var templatesNoticeAdded: String { Localization.translate(key: "Support.Templates.NoticeAdded", hash: 0x2ce11d48e8d32b64) }
        static var templatesNoticeAnswer: String { Localization.translate(key: "Support.Templates.NoticeAnswer", hash: 0x5067cb4b1815effd) }
        static var templatesNoticeKeys: String { Localization.translate(key: "Support.Templates.NoticeKeys", hash: 0xeaa808951427d8be) }
        static var templatesNoticeModified: String { Localization.translate(key: "Support.Templates.NoticeModified", hash: 0x3c2ccf2e5e0483fe) }
        static var templatesNoticeOldFile: String { Localization.translate(key: "Support.Templates.NoticeOldFile", hash: 0x3dc112f7c344b8c1) }
        static var templatesNoticeQuestion: String { Localization.translate(key: "Support.Templates.NoticeQuestion", hash: 0x2d5154a3f02b3d45) }
        static var templatesNoticeRemoved: String { Localization.translate(key: "Support.Templates.NoticeRemoved", hash: 0x2e98ac78f20fd1db) }
        static var templatesNoticeTitle: String { Localization.translate(key: "Support.Templates.NoticeTitle", hash: 0x8324940269d51387) }
        static var templatesReload: String { Localization.translate(key: "Support.Templates.Reload", hash: 0x84c6e30e505ffac9) }
        static var templatesReloaded: String { Localization.translate(key: "Support.Templates.Reloaded", hash: 0x8dc4b533b8648187) }
        static var templatesReloading: String { Localization.translate(key: "Support.Templates.Reloading", hash: 0xc67e7e21847456aa) }
        static var templatesUpdated: String { Localization.translate(key: "Support.Templates.Updated", hash: 0xfb885aaefc9492f9) }
    }
}
