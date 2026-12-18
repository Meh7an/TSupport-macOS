import Foundation
import Localization

enum L {
    enum modal {
        static var send: String { Localization.translate(key: "Modal.Send", hash: 0xdd61767489acc34f) }
    }

    enum navigation {
        static var done: String { Localization.translate(key: "Navigation.Done", hash: 0x229df821c93d785c) }
    }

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
        static var contactTemplatesConfirmTitle: String { Localization.translate(key: "Support.ContactTemplates.ConfirmTitle", hash: 0xed6ba1a65566f1c3) }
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
        static var switchingSendWithoutSwitching: String { Localization.translate(key: "Support.Switching.SendWithoutSwitching", hash: 0x42be0d02f259cc76) }
        static var templatesAnswerHeader: String { Localization.translate(key: "Support.Templates.AnswerHeader", hash: 0xc98756dbc539addb) }
        static var templatesAnswerPlaceholder: String { Localization.translate(key: "Support.Templates.AnswerPlaceholder", hash: 0xfab06146af64c619) }
        static var templatesAutocomplete: String { Localization.translate(key: "Support.Templates.Autocomplete", hash: 0x7370d02f999d5a03) }
        static var templatesChooseFolder: String { Localization.translate(key: "Support.Templates.ChooseFolder", hash: 0x0dfdc125c6f18ae5) }
        static var templatesDelete: String { Localization.translate(key: "Support.Templates.Delete", hash: 0xda446e14bbc4143d) }
        static var templatesDeleteAction: String { Localization.translate(key: "Support.Templates.DeleteAction", hash: 0x2cf98f7a4fe2ef29) }
        static var templatesDeleteConfirm: String { Localization.translate(key: "Support.Templates.DeleteConfirm", hash: 0xe6e621a29e404ae9) }
        static var templatesDeleted: String { Localization.translate(key: "Support.Templates.Deleted", hash: 0x122944326f1f5e75) }
        static var templatesDeletedInfo: String { Localization.translate(key: "Support.Templates.DeletedInfo", hash: 0x15c04c2f40e156eb) }
        static var templatesEditTitle: String { Localization.translate(key: "Support.Templates.EditTitle", hash: 0x94574417c4671912) }
        static var templatesEdited: String { Localization.translate(key: "Support.Templates.Edited", hash: 0x33f6662d6e5f852d) }
        static var templatesEditedInfo: String { Localization.translate(key: "Support.Templates.EditedInfo", hash: 0x025a92a8f17f73d5) }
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
        static var templatesExport: String { Localization.translate(key: "Support.Templates.Export", hash: 0xc976a52dd222723e) }
        static func templatesFileEdited(_ p1: Int) -> String { Localization.translate(key: "Support.Templates.FileEdited_other", pluralHashes: .init(zeroHolder: 0x2aab8e4dc43f4e43, zero: 0x69f4bde8585e740e, one: 0xa56b9507660e3f43, two: 0xa287fa2d73a83efa, few: 0xb30716ac080008b2, many: 0x2e0b421007a24cc9, other: 0x711425123ee9630c), [p1]) }
        static var templatesFileErrorHttp: String { Localization.translate(key: "Support.Templates.FileErrorHttp", hash: 0xbdf0db6d7d2e0397) }
        static var templatesFileErrorInvalidUrl: String { Localization.translate(key: "Support.Templates.FileErrorInvalidUrl", hash: 0x2985cbb3513a9bc6) }
        static var templatesFileErrorMissing: String { Localization.translate(key: "Support.Templates.FileErrorMissing", hash: 0xa251c1e6a6828f49) }
        static var templatesFileErrorNameTaken: String { Localization.translate(key: "Support.Templates.FileErrorNameTaken", hash: 0x324f3be717940dc0) }
        static var templatesFileErrorNetwork: String { Localization.translate(key: "Support.Templates.FileErrorNetwork", hash: 0x2d18df9cf0eae50c) }
        static var templatesFileErrorNoData: String { Localization.translate(key: "Support.Templates.FileErrorNoData", hash: 0x4057b7c81755653c) }
        static var templatesFileErrorNoTemplates: String { Localization.translate(key: "Support.Templates.FileErrorNoTemplates", hash: 0x14f0202acd515f18) }
        static var templatesFileErrorNotText: String { Localization.translate(key: "Support.Templates.FileErrorNotText", hash: 0xc99b32cfdd55adbc) }
        static var templatesFileErrorSave: String { Localization.translate(key: "Support.Templates.FileErrorSave", hash: 0x8e5a9c3ff30a84a3) }
        static var templatesFileErrorTooLarge: String { Localization.translate(key: "Support.Templates.FileErrorTooLarge", hash: 0x1962f4d9692b7333) }
        static var templatesFileErrorWrongName: String { Localization.translate(key: "Support.Templates.FileErrorWrongName", hash: 0xd9b1ac1f7da140b2) }
        static var templatesFileInfoEdited: String { Localization.translate(key: "Support.Templates.FileInfoEdited", hash: 0xbcac451a95f0d726) }
        static var templatesFileInfoEditedUrl: String { Localization.translate(key: "Support.Templates.FileInfoEditedUrl", hash: 0x0312ce9a4e3eacfe) }
        static var templatesFileInfoUrl: String { Localization.translate(key: "Support.Templates.FileInfoUrl", hash: 0x1efc3dfbaed97b6a) }
        static var templatesFileName: String { Localization.translate(key: "Support.Templates.FileName", hash: 0x8b8a2cdae0126524) }
        static var templatesFileNameHeader: String { Localization.translate(key: "Support.Templates.FileNameHeader", hash: 0x767395adeafdd58b) }
        static var templatesFileNameInfo: String { Localization.translate(key: "Support.Templates.FileNameInfo", hash: 0xd03161f371538038) }
        static func templatesFileTemplates(_ p1: Int) -> String { Localization.translate(key: "Support.Templates.FileTemplates_other", pluralHashes: .init(zeroHolder: 0x463a2aae29b8f669, zero: 0xfde9684444432401, one: 0xcb50d3594d59a53a, two: 0xaae7a8645b0db807, few: 0x9fe011ac6cffb0cd, many: 0x18c4711f6b8d2584, other: 0x9bbfb3cacb323f86), [p1]) }
        static var templatesFileTitle: String { Localization.translate(key: "Support.Templates.FileTitle", hash: 0xea91f5543e36b5dd) }
        static var templatesFileUrl: String { Localization.translate(key: "Support.Templates.FileUrl", hash: 0x0edb37982a9c156e) }
        static var templatesFileUrlHeader: String { Localization.translate(key: "Support.Templates.FileUrlHeader", hash: 0xad157821c7d965b3) }
        static var templatesFileUrlInfo: String { Localization.translate(key: "Support.Templates.FileUrlInfo", hash: 0xd655f90650291c2c) }
        static var templatesFileUrlNone: String { Localization.translate(key: "Support.Templates.FileUrlNone", hash: 0x4644159b6f51ee0c) }
        static var templatesFolder: String { Localization.translate(key: "Support.Templates.Folder", hash: 0x9ed2ff66dc29eb7c) }
        static var templatesFolderInfo: String { Localization.translate(key: "Support.Templates.FolderInfo", hash: 0x772293912a609e79) }
        static var templatesFromFileInfo: String { Localization.translate(key: "Support.Templates.FromFileInfo", hash: 0x96b442144185b07a) }
        static var templatesHeader: String { Localization.translate(key: "Support.Templates.Header", hash: 0xa8c8e41a125b4cb9) }
        static var templatesKeysHeader: String { Localization.translate(key: "Support.Templates.KeysHeader", hash: 0x5964433e384d6102) }
        static var templatesKeysInfo: String { Localization.translate(key: "Support.Templates.KeysInfo", hash: 0xa1d4101d1f638cae) }
        static var templatesKeysPlaceholder: String { Localization.translate(key: "Support.Templates.KeysPlaceholder", hash: 0x58d78e67050b37ff) }
        static var templatesLastReload: String { Localization.translate(key: "Support.Templates.LastReload", hash: 0x0ed84e84d71ae6df) }
        static var templatesListInfo: String { Localization.translate(key: "Support.Templates.ListInfo", hash: 0x24a3b1fdd16fa0ee) }
        static var templatesListInfoEdited: String { Localization.translate(key: "Support.Templates.ListInfoEdited", hash: 0xee093d0c777954c2) }
        static var templatesMyTemplates: String { Localization.translate(key: "Support.Templates.MyTemplates", hash: 0xb80c842c00575168) }
        static var templatesNewTemplate: String { Localization.translate(key: "Support.Templates.NewTemplate", hash: 0xb80d28b0cde2114c) }
        static var templatesNewTitle: String { Localization.translate(key: "Support.Templates.NewTitle", hash: 0x3e4f1888a600458e) }
        static var templatesNoFolder: String { Localization.translate(key: "Support.Templates.NoFolder", hash: 0x95cade03228dd737) }
        static var templatesNoticeAdded: String { Localization.translate(key: "Support.Templates.NoticeAdded", hash: 0x2ce11d48e8d32b64) }
        static var templatesNoticeAnswer: String { Localization.translate(key: "Support.Templates.NoticeAnswer", hash: 0x5067cb4b1815effd) }
        static var templatesNoticeKeys: String { Localization.translate(key: "Support.Templates.NoticeKeys", hash: 0xeaa808951427d8be) }
        static var templatesNoticeModified: String { Localization.translate(key: "Support.Templates.NoticeModified", hash: 0x3c2ccf2e5e0483fe) }
        static var templatesNoticeOldFile: String { Localization.translate(key: "Support.Templates.NoticeOldFile", hash: 0x3dc112f7c344b8c1) }
        static var templatesNoticeQuestion: String { Localization.translate(key: "Support.Templates.NoticeQuestion", hash: 0x2d5154a3f02b3d45) }
        static var templatesNoticeRemoved: String { Localization.translate(key: "Support.Templates.NoticeRemoved", hash: 0x2e98ac78f20fd1db) }
        static var templatesNoticeTitle: String { Localization.translate(key: "Support.Templates.NoticeTitle", hash: 0x8324940269d51387) }
        static var templatesOpenInEditor: String { Localization.translate(key: "Support.Templates.OpenInEditor", hash: 0xd734b511c06adb6a) }
        static var templatesOwnInfo: String { Localization.translate(key: "Support.Templates.OwnInfo", hash: 0x6f74f8699b1ab737) }
        static var templatesQuestionHeader: String { Localization.translate(key: "Support.Templates.QuestionHeader", hash: 0xa79988d7f98a2124) }
        static var templatesQuestionPlaceholder: String { Localization.translate(key: "Support.Templates.QuestionPlaceholder", hash: 0xabff31b4ddf31a0e) }
        static var templatesReload: String { Localization.translate(key: "Support.Templates.Reload", hash: 0x84c6e30e505ffac9) }
        static var templatesReloaded: String { Localization.translate(key: "Support.Templates.Reloaded", hash: 0x8dc4b533b8648187) }
        static var templatesReloading: String { Localization.translate(key: "Support.Templates.Reloading", hash: 0xc67e7e21847456aa) }
        static var templatesRepoAddHeader: String { Localization.translate(key: "Support.Templates.RepoAddHeader", hash: 0x4675d166430ec315) }
        static var templatesRepoAddInfo: String { Localization.translate(key: "Support.Templates.RepoAddInfo", hash: 0xfbf99206f8b07481) }
        static var templatesRepoErrorNotList: String { Localization.translate(key: "Support.Templates.RepoErrorNotList", hash: 0x0c09409b68bb6eb1) }
        static var templatesRepoExtras: String { Localization.translate(key: "Support.Templates.RepoExtras", hash: 0x5b69969132e11368) }
        static var templatesRepoFileError: String { Localization.translate(key: "Support.Templates.RepoFileError", hash: 0x42be17ba9c1ffb10) }
        static var templatesRepoImport: String { Localization.translate(key: "Support.Templates.RepoImport", hash: 0x6593308afb26b583) }
        static var templatesRepoImportDone: String { Localization.translate(key: "Support.Templates.RepoImportDone", hash: 0x2a1da4356c428a80) }
        static var templatesRepoImported: String { Localization.translate(key: "Support.Templates.RepoImported", hash: 0xacc72dcd5aff860d) }
        static var templatesRepoInfo: String { Localization.translate(key: "Support.Templates.RepoInfo", hash: 0x137900957d2c96e2) }
        static var templatesRepoInfoVersion: String { Localization.translate(key: "Support.Templates.RepoInfoVersion", hash: 0xc3a7d2a1bb91dafb) }
        static var templatesRepoLanguages: String { Localization.translate(key: "Support.Templates.RepoLanguages", hash: 0x974bc94ff0d56485) }
        static var templatesRepoNameInUse: String { Localization.translate(key: "Support.Templates.RepoNameInUse", hash: 0x225ed567baa2181b) }
        static var templatesRepoOpen: String { Localization.translate(key: "Support.Templates.RepoOpen", hash: 0xc90d7fea6800507c) }
        static var templatesRepoPickInfo: String { Localization.translate(key: "Support.Templates.RepoPickInfo", hash: 0x2cf7f44566d007a2) }
        static var templatesRepoPickTitle: String { Localization.translate(key: "Support.Templates.RepoPickTitle", hash: 0x5608eead00947334) }
        static var templatesRepoRemove: String { Localization.translate(key: "Support.Templates.RepoRemove", hash: 0x7d9fcc9c73593a23) }
        static var templatesRepoRemoveText: String { Localization.translate(key: "Support.Templates.RepoRemoveText", hash: 0x4237400696969397) }
        static var templatesRepoRemoveTitle: String { Localization.translate(key: "Support.Templates.RepoRemoveTitle", hash: 0x2e0044d5b75197dc) }
        static var templatesRepoSavedHeader: String { Localization.translate(key: "Support.Templates.RepoSavedHeader", hash: 0xb7117206356e2c1f) }
        static var templatesRepoSavedInfo: String { Localization.translate(key: "Support.Templates.RepoSavedInfo", hash: 0x0d7dc30f84eaf85b) }
        static var templatesRepoUrlPlaceholder: String { Localization.translate(key: "Support.Templates.RepoUrlPlaceholder", hash: 0x0a131ca65eed4ae9) }
        static var templatesRepos: String { Localization.translate(key: "Support.Templates.Repos", hash: 0x08712aa45bb4da46) }
        static var templatesRestoreAction: String { Localization.translate(key: "Support.Templates.RestoreAction", hash: 0xeae83c024aa81800) }
        static var templatesRestoreDefault: String { Localization.translate(key: "Support.Templates.RestoreDefault", hash: 0x96ad78c0724ed907) }
        static var templatesRestoreDefaults: String { Localization.translate(key: "Support.Templates.RestoreDefaults", hash: 0x12166c1173f392bf) }
        static var templatesRestoreText: String { Localization.translate(key: "Support.Templates.RestoreText", hash: 0x24b689733730d97c) }
        static var templatesRestoreTitle: String { Localization.translate(key: "Support.Templates.RestoreTitle", hash: 0x671319932012b963) }
        static var templatesSearchEmpty: String { Localization.translate(key: "Support.Templates.SearchEmpty", hash: 0xb44aeca7905e79f1) }
        static func templatesSearchResults(_ p1: Int) -> String { Localization.translate(key: "Support.Templates.SearchResults_other", pluralHashes: .init(zeroHolder: 0xc1bf3332a0045fd0, zero: 0x69aa761e0408d741, one: 0xb44be1111a2f331b, two: 0xb4d47e4f17404aef, few: 0x1eec5cff7a641430, many: 0x489de44a9e365674, other: 0x86c4425b94ce390d), [p1]) }
        static var templatesShowInFinder: String { Localization.translate(key: "Support.Templates.ShowInFinder", hash: 0xc4008e956fc2b38b) }
        static var templatesUpdated: String { Localization.translate(key: "Support.Templates.Updated", hash: 0xfb885aaefc9492f9) }
    }
}
