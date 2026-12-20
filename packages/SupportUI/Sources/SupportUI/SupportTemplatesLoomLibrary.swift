import Cocoa
import SwiftSignalKit
import TelegramContext
import InputDataUI
import LoomCore
import LoomTelegram
import FilePanelHooks
import BasicAlerts
import SupportMode
import SupportTemplates

enum SupportTemplatesLoomLibrary {
    static func install(_ libraries: LoomLibraries, context: any AccountContextProtocol) {
        libraries.implementSource("supportTemplates.list") { [weak context] args, _, update in
            guard let context, let library = supportTemplatesLibrary(context: context), let source = self.source(args, 0) else { return {} }
            let sizeText = supportTemplatesSizeText()
            let disposable = (library.state |> deliverOnMainQueue).start(next: { [weak library] state in
                guard let library, state.templates != nil, let manager = library.manager else {
                    update(.null)
                    return
                }
                update(self.listRecord(source: source, state: state, entries: manager.listEntries(source), sizeText: sizeText))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implementSource("supportTemplates.template") { [weak context] args, _, update in
            guard let context, let library = supportTemplatesLibrary(context: context), let source = self.source(args, 0), args.count == 3 else { return {} }
            let id = args[2].text
            let disposable = (library.state |> take(1) |> deliverOnMainQueue).start(next: { [weak library] _ in
                guard let manager = library?.manager, let target = self.target(source: source, id: id, manager: manager) else {
                    update(.record(["found": .bool(false)]))
                    return
                }
                update(self.templateRecord(target))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implement("supportTemplates.fold") { args in
            return .string(supportTemplatesSearchFolded(args.first?.text ?? ""))
        }
        libraries.implement("supportTemplates.canSave") { args in
            guard args.count == 3 else { return .bool(false) }
            return .bool(supportTemplateEditCanSave(SupportTemplateEditFields(question: args[0].text, keys: args[1].text, value: args[2].text)))
        }
        libraries.implementAction("supportTemplates.save") { [weak context] args, call in
            guard let context, args.count == 6, let manager = supportTemplatesLibrary(context: context)?.manager, let source = self.source(args, 0),
                  let target = self.target(source: source, id: args[2].text, manager: manager),
                  let save = supportTemplateEditSave(target, fields: SupportTemplateEditFields(question: args[3].text, keys: args[4].text, value: args[5].text)) else {
                call.send("saved", [.bool(false)])
                return
            }
            switch save {
            case let .own(template):
                manager.saveOwnTemplate(template)
            case let .edit(file, id, edit):
                manager.setEdit(file: file, id: id, edit: edit)
            }
            call.send("saved", [.bool(true)])
        }
        libraries.implementAction("supportTemplates.remove") { [weak context] args, _ in
            guard let context, args.count == 3, let manager = supportTemplatesLibrary(context: context)?.manager, let source = self.source(args, 0) else { return }
            let id = args[2].text
            switch source {
            case .own:
                manager.removeOwnTemplate(id: id)
            case let .file(name):
                manager.setEdit(file: name, id: id, edit: .removal)
            }
        }
        libraries.implementAction("supportTemplates.restoreDefault") { [weak context] args, _ in
            guard let context, args.count == 2, !args[0].text.isEmpty, let manager = supportTemplatesLibrary(context: context)?.manager else { return }
            manager.setEdit(file: args[0].text, id: args[1].text, edit: nil)
        }
        libraries.implementAction("supportTemplates.restoreDefaults") { [weak context] args, _ in
            guard let context, let name = args.first?.text, !name.isEmpty, let manager = supportTemplatesLibrary(context: context)?.manager else { return }
            manager.restoreDefaults(file: name)
        }
        libraries.implementAction("supportTemplates.changeFile") { [weak context] args, call in
            guard let context, args.count == 3, let library = supportTemplatesLibrary(context: context), let manager = library.manager else { return }
            let name = args[0].text
            let newName = args[1].text.trimmingCharacters(in: .whitespacesAndNewlines)
            let url = args[2].text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let file = library.currentState.templates?.files.first(where: { $0.name == name }) else {
                self.replyFileChanged(call, name: name, error: .fileMissing)
                return
            }
            let resolvedName = newName == name ? name : supportTemplatesFileNameNormalized(newName)
            if resolvedName == name && url == file.url {
                self.replyFileChanged(call, name: name, error: nil)
                return
            }
            manager.changeFile(name: name, newName: resolvedName, url: url, completion: { result in
                switch result {
                case .success:
                    self.replyFileChanged(call, name: resolvedName, error: nil)
                case let .failure(error):
                    self.replyFileChanged(call, name: name, error: error)
                }
            })
        }
        libraries.implementAction("supportTemplates.showInFinder") { [weak context] args, _ in
            guard let context, let url = self.fileURL(context: context, name: args.first?.text ?? "") else { return }
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
        libraries.implementAction("supportTemplates.openInEditor") { [weak context] args, _ in
            guard let context, let url = self.fileURL(context: context, name: args.first?.text ?? "") else { return }
            NSWorkspace.shared.open(url)
        }
        libraries.implementAction("supportTemplates.export") { [weak context] args, _ in
            guard let context, let manager = supportTemplatesLibrary(context: context)?.manager, let source = self.source(args, 0) else { return }
            let name = supportTemplatesExportName(source)
            let folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("support-templates-export", isDirectory: true)
            let url = folder.appendingPathComponent(name)
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try Data(manager.exportText(source).utf8).write(to: url, options: .atomic)
            } catch {
                alert(for: context.window, header: L.support.templatesFileErrorTitle, info: L.support.templatesFileErrorSave)
                return
            }
            FeatureFilePanelsHooks.savePanel(file: url.path, ext: "txt", for: context.window, defaultName: name)
        }
        libraries.implementAction("supportTemplates.alert") { [weak context] args, _ in
            guard let context, args.count == 2 else { return }
            alert(for: context.window, header: args[0].text, info: args[1].text)
        }
        libraries.implementAction("supportTemplates.setTitle") { args, call in
            guard let view = call.origin as? NSView, let screen = LoomScreenController.owner(of: view), screen.screenId == "support.templates" || screen.screenId == "support.template.edit", let title = args.first?.asString else { return }
            screen.titleText = title
        }
    }

    private static func source(_ args: [Value], _ index: Int) -> SupportTemplatesSource? {
        guard args.count > index + 1 else { return nil }
        return supportTemplatesSource(kind: args[index].text, file: args[index + 1].text)
    }

    private static func target(source: SupportTemplatesSource, id: String, manager: SupportTemplatesManager) -> SupportTemplateEditTarget? {
        let entries: [SupportTemplatesListEntry]
        switch source {
        case .file:
            entries = manager.listEntries(source)
        case .own:
            entries = []
        }
        return supportTemplateEditTarget(source: source, id: id, entries: entries, own: manager.ownTemplate(id:))
    }

    private static func fileURL(context: any AccountContextProtocol, name: String) -> URL? {
        guard !name.isEmpty, let folder = supportTemplatesLibrary(context: context)?.currentState.folderPath else { return nil }
        return URL(fileURLWithPath: folder, isDirectory: true).appendingPathComponent(name)
    }

    private static func replyFileChanged(_ call: LoomCall, name: String, error: SupportTemplatesFileChangeError?) {
        let record = error.map(supportTemplatesFileChangeErrorRecord)
        call.send("fileChanged", [.string(name), .string(record?.kind ?? ""), .string(record?.detail ?? "")])
    }

    private static func listRecord(source: SupportTemplatesSource, state: SupportTemplatesLibraryState, entries: [SupportTemplatesListEntry], sizeText: String) -> Value {
        let file: SupportTemplatesFileInfo?
        switch source {
        case let .file(name):
            file = state.templates?.files.first(where: { $0.name == name })
        case .own:
            file = nil
        }
        let found: Bool
        switch source {
        case .file:
            found = file != nil
        case .own:
            found = true
        }
        let records: [Value] = entries.map { entry in
            return .record([
                "id": .string(entry.id),
                "question": .string(entry.template.question),
                "keys": .list(entry.template.originalKeys.map(Value.string)),
                "value": .string(entry.template.value),
                "status": .string(supportTemplatesStatusName(entry.status)),
            ])
        }
        return .record([
            "found": .bool(found),
            "url": .string(file?.url ?? ""),
            "editCount": .int(file?.editCount ?? 0),
            "sizeText": .string(sizeText),
            "entries": .list(records),
        ])
    }

    private static func templateRecord(_ target: SupportTemplateEditTarget) -> Value {
        let fields = supportTemplateEditInitialFields(target)
        let status: String
        switch target {
        case .newOwn, .own:
            status = "original"
        case let .file(_, _, _, _, entryStatus):
            status = supportTemplatesStatusName(entryStatus)
        }
        return .record([
            "found": .bool(true),
            "question": .string(fields.question),
            "keys": .string(fields.keys),
            "value": .string(fields.value),
            "status": .string(status),
        ])
    }
}
