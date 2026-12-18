import Cocoa
import SwiftSignalKit
import TelegramCore
import TGUIKit
import LoomNative
import BasicAlerts
import TelegramContext
import FilePanelHooks
import SupportMode
import SupportTemplates
import SupportTemplatesXPC

private func supportTemplatesText(_ key: SupportTemplatesTextKey) -> String {
    switch key {
    case .errorWrongName:
        return L.support.templatesErrorWrongName
    case .errorNotText:
        return L.support.templatesErrorNotText
    case .errorNoTemplates:
        return L.support.templatesErrorNoTemplates
    case .errorTooLarge:
        return L.support.templatesErrorTooLarge
    case .errorImport:
        return L.support.templatesErrorImport
    case .errorUnreadable:
        return L.support.templatesErrorUnreadable
    case .errorInvalidUrl:
        return L.support.templatesErrorInvalidUrl
    case .errorUpdateNetwork:
        return L.support.templatesErrorUpdateNetwork
    case .errorUpdateNoData:
        return L.support.templatesErrorUpdateNoData
    case .errorUpdateHttp:
        return L.support.templatesErrorUpdateHttp
    case .errorUpdateTooLarge:
        return L.support.templatesErrorUpdateTooLarge
    case .errorUpdateNotText:
        return L.support.templatesErrorUpdateNotText
    case .errorUpdateNoTemplates:
        return L.support.templatesErrorUpdateNoTemplates
    case .errorSave:
        return L.support.templatesErrorSave
    case .noticeTitle:
        return L.support.templatesNoticeTitle
    case .noticeAdded:
        return L.support.templatesNoticeAdded
    case .noticeModified:
        return L.support.templatesNoticeModified
    case .noticeRemoved:
        return L.support.templatesNoticeRemoved
    case .noticeQuestion:
        return L.support.templatesNoticeQuestion
    case .noticeKeys:
        return L.support.templatesNoticeKeys
    case .noticeAnswer:
        return L.support.templatesNoticeAnswer
    case .noticeOldFile:
        return L.support.templatesNoticeOldFile
    case .fileErrorWrongName:
        return L.support.templatesFileErrorWrongName
    case .fileErrorNameTaken:
        return L.support.templatesFileErrorNameTaken
    case .fileErrorMissing:
        return L.support.templatesFileErrorMissing
    case .fileErrorInvalidUrl:
        return L.support.templatesFileErrorInvalidUrl
    case .fileErrorNetwork:
        return L.support.templatesFileErrorNetwork
    case .fileErrorNoData:
        return L.support.templatesFileErrorNoData
    case .fileErrorHttp:
        return L.support.templatesFileErrorHttp
    case .fileErrorTooLarge:
        return L.support.templatesFileErrorTooLarge
    case .fileErrorNotText:
        return L.support.templatesFileErrorNotText
    case .fileErrorNoTemplates:
        return L.support.templatesFileErrorNoTemplates
    case .fileErrorSave:
        return L.support.templatesFileErrorSave
    case .reloaded:
        return L.support.templatesReloaded
    case .updated:
        return L.support.templatesUpdated
    }
}

func supportTemplatesSizeText() -> String {
    let formatter = ByteCountFormatter()
    formatter.countStyle = .memory
    return formatter.string(fromByteCount: Int64(supportTemplatesMaxFileSize))
}

private func supportTemplatesTexts() -> SupportTemplatesTexts {
    return SupportTemplatesTexts(text: supportTemplatesText, sizeText: supportTemplatesSizeText())
}

public func supportReloadTemplatesKeyEquivalent(context: any AccountContextProtocol) -> Signal<(key: String, modifiers: NSEvent.ModifierFlags)?, NoError> {
    return supportKeyShortcutsSignal(engine: context.engine)
    |> map { shortcuts in
        return shortcuts.reloadTemplatesMenuKeyEquivalent
    }
}

func supportTemplatesLibrary(context: any AccountContextProtocol) -> SupportTemplatesLibrary? {
    return SupportTemplatesLibraries.library(accountBasePath: context.account.basePath)
}

public func startSupportTemplates(context: any AccountContextProtocol) -> Disposable {
    let account = context.account
    let engine = context.engine
    return SupportTemplatesLibraries.acquire(accountBasePath: account.basePath, make: {
        return SupportTemplatesLibrary(paths: SupportTemplatesLibraryPaths(accountBasePath: account.basePath), makeManager: { folderPath, dataPath in
            return SupportTemplatesManager(folderPath: folderPath, dataPath: dataPath, fetch: SupportTemplatesServiceClient.shared.fetch, notify: { fileName, delta in
                let parts = supportTemplatesTexts().noticeParts(fileName: fileName, delta: delta)
                let _ = engine.messages.addSupportLocalNotification(texts: parts).startStandalone()
            }, log: { text in
                Logger.shared.log("SupportTemplates", text)
            })
        })
    })
}

func supportChooseTemplatesFolder(context: any AccountContextProtocol) {
    guard let library = supportTemplatesLibrary(context: context) else {
        return
    }
    FeatureFilePanelsHooks.selectFolder(for: context.window, completion: { path in
        library.chooseFolder(URL(fileURLWithPath: path, isDirectory: true))
    })
}

public func supportReloadTemplates(context: any AccountContextProtocol) {
    guard let library = supportTemplatesLibrary(context: context) else {
        return
    }
    let window = context.window
    library.reload(completion: { result in
        guard let result else {
            showModalText(for: window, text: L.support.templatesNoFolder)
            return
        }
        switch supportTemplatesTexts().reloadSummary(result) {
        case let .toast(text):
            showModalText(for: window, text: text)
        case let .alert(text):
            alert(for: window, header: L.support.templatesErrorsTitle, info: text)
        }
    })
}
