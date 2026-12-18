import Foundation
import SupportTemplates

public struct SupportTemplateRepoFile: Equatable {
    public let name: String
    public let url: String

    public init(name: String, url: String) {
        self.name = name
        self.url = url
    }

    public init(_ info: SupportTemplatesFileInfo) {
        self.init(name: info.name, url: info.url)
    }
}

public enum SupportTemplateRepoEntryStatus: String, Equatable {
    case available
    case imported
    case nameInUse
}

public func supportTemplateRepoEntryStatus(_ entry: SupportTemplateRepoEntry, files: [SupportTemplateRepoFile]) -> SupportTemplateRepoEntryStatus {
    if files.contains(where: { $0.url == entry.url }) {
        return .imported
    }
    let name = entry.fileName.lowercased()
    if files.contains(where: { $0.name.lowercased() == name }) {
        return .nameInUse
    }
    return .available
}

public func supportTemplateRepoPreselectedUrl(_ repo: SupportTemplateRepo, appLanguage: String?, files: [SupportTemplateRepoFile]) -> String? {
    guard let entry = supportTemplateRepoMatching(repo.languages, tag: appLanguage) ?? supportTemplateRepoMatching(repo.languages, tag: repo.defaultLocale), supportTemplateRepoEntryStatus(entry, files: files) == .available else {
        return nil
    }
    return entry.url
}

public func supportTemplateRepoImportedCount(_ urls: [String], files: [SupportTemplateRepoFile]) -> Int {
    let imported = Set(files.map(\.url))
    return urls.filter { imported.contains($0) }.count
}

func supportTemplateRepoMatching(_ entries: [SupportTemplateRepoEntry], tag: String?) -> SupportTemplateRepoEntry? {
    let wanted = supportTemplateRepoNormalizedTag(tag)
    if wanted.isEmpty {
        return nil
    }
    if let exact = entries.first(where: { supportTemplateRepoNormalizedTag($0.code) == wanted }) {
        return exact
    }
    let language = supportTemplateRepoPrimaryTag(wanted)
    return entries.first(where: { supportTemplateRepoPrimaryTag(supportTemplateRepoNormalizedTag($0.code)) == language })
}

private func supportTemplateRepoNormalizedTag(_ tag: String?) -> String {
    guard let tag else {
        return ""
    }
    return trimmedString(tag).lowercased().replacingOccurrences(of: "_", with: "-")
}

private func supportTemplateRepoPrimaryTag(_ tag: String) -> String {
    return tag.components(separatedBy: "-").first ?? tag
}
