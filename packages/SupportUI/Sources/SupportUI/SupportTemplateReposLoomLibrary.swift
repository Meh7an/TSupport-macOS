import Foundation
import SwiftSignalKit
import TelegramContext
import Localization
import LoomCore
import SupportMode
import SupportTemplates
import SupportTemplatesXPC

enum SupportTemplateReposLoomLibrary {
    static func install(_ libraries: LoomLibraries, context: any AccountContextProtocol) {
        libraries.implementSource("supportTemplateRepos.repos") { [weak context] _, _, update in
            guard let context, let library = supportTemplatesLibrary(context: context) else { return {} }
            let disposable = (library.state |> deliverOnMainQueue).start(next: { state in
                update(self.reposRecord(state))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implementSource("supportTemplateRepos.repo") { [weak context] args, _, update in
            guard let context, let library = supportTemplatesLibrary(context: context), let url = args.first?.text else { return {} }
            let disposable = (library.state |> deliverOnMainQueue).start(next: { [weak library] state in
                guard let repo = library?.openedRepo(url) else {
                    update(.record(["found": .bool(false)]))
                    return
                }
                update(self.repoRecord(repo, state: state))
            })
            return {
                disposable.dispose()
            }
        }
        libraries.implementAction("supportTemplateRepos.open") { [weak context] args, call in
            guard let context, let library = supportTemplatesLibrary(context: context), let url = args.first?.text else { return }
            let isNew = !library.hasRepo(url)
            library.openRepo(url, fetchList: supportTemplateRepoListFetch(), completion: { opened in
                let record = supportTemplateRepoOpenErrorRecord(opened)
                let openedUrl: String
                if case let .repo(repo) = opened {
                    openedUrl = repo.url
                } else {
                    openedUrl = url
                }
                call.send("opened", [.string(openedUrl), .bool(isNew), .string(record?.kind ?? ""), .string(record?.detail ?? "")])
            })
        }
        libraries.implementAction("supportTemplateRepos.remove") { [weak context] args, _ in
            guard let context, let library = supportTemplatesLibrary(context: context), let url = args.first?.text, !url.isEmpty else { return }
            library.removeRepo(url)
        }
        libraries.implementAction("supportTemplateRepos.importFiles") { [weak context] args, call in
            guard let context, args.count == 2, let library = supportTemplatesLibrary(context: context), let repo = library.openedRepo(args[0].text) else {
                call.send("imported", [.list([]), .list([]), .list([]), .bool(false)])
                return
            }
            let chosen = Set((args[1].asList ?? []).map(\.text))
            let entries = repo.entries.filter { chosen.contains($0.url) }
            library.importFromRepo(entries, fetch: SupportTemplatesServiceClient.shared.fetch, completion: { result in
                call.send("imported", self.importedArgs(result))
            })
        }
    }

    private static func files(_ state: SupportTemplatesLibraryState) -> [SupportTemplateRepoFile] {
        return (state.templates?.files ?? []).map(SupportTemplateRepoFile.init)
    }

    private static func reposRecord(_ state: SupportTemplatesLibraryState) -> Value {
        let repos: [Value] = state.repos.map { repo in
            return .record([
                "url": .string(repo.url),
                "title": .string(supportTemplateRepoTitle(repo.url)),
                "version": .string(repo.version),
                "files": .list(repo.fileUrls.map(Value.string)),
            ])
        }
        return .record([
            "ready": .bool(state.folderPath != nil),
            "sizeText": .string(supportTemplatesSizeText()),
            "repos": .list(repos),
            "fileUrls": .list((state.templates?.files ?? []).map { Value.string($0.url) }),
        ])
    }

    private static func repoRecord(_ repo: SupportTemplateRepo, state: SupportTemplatesLibraryState) -> Value {
        let files = self.files(state)
        let entry: (SupportTemplateRepoEntry) -> Value = { entry in
            return .record([
                "url": .string(entry.url),
                "code": .string(entry.code),
                "name": .string(entry.name),
                "nativeName": .string(entry.nativeName),
                "rtl": .bool(entry.rtl),
                "fileName": .string(entry.fileName),
                "status": .string(supportTemplateRepoEntryStatus(entry, files: files).rawValue),
            ])
        }
        return .record([
            "found": .bool(true),
            "version": .string(repo.version),
            "sizeText": .string(supportTemplatesSizeText()),
            "languages": .list(repo.languages.map(entry)),
            "extras": .list(repo.extras.map(entry)),
            "preselected": .string(supportTemplateRepoPreselectedUrl(repo, appLanguage: supportTemplateRepoAppLanguage(), files: files) ?? ""),
        ])
    }

    private static func importedArgs(_ result: SupportTemplateRepoImportResult) -> [Value] {
        let failures: [Value] = result.failures.map { failure in
            let record = supportTemplatesFileChangeErrorRecord(failure.error)
            return .record(["name": .string(failure.fileName), "kind": .string(record.kind), "detail": .string(record.detail)])
        }
        let errors: [Value] = (result.reload?.errors ?? []).map { error in
            let record = supportTemplatesErrorRecord(error)
            return .record(["kind": .string(record.kind), "name": .string(record.name), "url": .string(record.url), "detail": .string(record.detail)])
        }
        let updated = (result.reload?.updatedFiles ?? []).map(Value.string)
        return [.list(failures), .list(errors), .list(updated), .bool(result.reload != nil)]
    }
}

private func supportTemplateRepoAppLanguage() -> String {
    return appCurrentLanguage.baseLanguageCode.replacingOccurrences(of: "-raw", with: "")
}

private func supportTemplateRepoListFetch() -> SupportTemplateRepoListFetch {
    let client = SupportTemplatesServiceClient.shared
    return { url, completion in
        client.fetchList(url, completion: { result in
            switch result {
            case let .success(records):
                completion(.success(supportTemplateRepoList(records)))
            case let .failure(.fetch(error)):
                completion(.failure(.fetch(error)))
            case .failure(.notList):
                completion(.failure(.notList))
            }
        })
    }
}

private func supportTemplateRepoList(_ records: SupportTemplateListRecords) -> SupportTemplateRepoList {
    let item: (SupportTemplateListItem) -> SupportTemplateRepoListItem = { item in
        return SupportTemplateRepoListItem(code: item.code, name: item.name, nativeName: item.nativeName, rtl: item.rtl, url: item.url)
    }
    return SupportTemplateRepoList(version: records.version, baseUrl: records.baseUrl, defaultLocale: records.defaultLocale, languages: records.languages.map(item), extras: records.extras.map(item))
}
