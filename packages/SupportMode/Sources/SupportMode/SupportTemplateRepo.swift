import Foundation
import SupportTemplates

public struct SupportTemplateRepoListItem: Equatable {
    public var code: String
    public var name: String
    public var nativeName: String
    public var rtl: Bool
    public var url: String

    public init(code: String = "", name: String = "", nativeName: String = "", rtl: Bool = false, url: String = "") {
        self.code = code
        self.name = name
        self.nativeName = nativeName
        self.rtl = rtl
        self.url = url
    }
}

public struct SupportTemplateRepoList: Equatable {
    public var version: String
    public var baseUrl: String
    public var defaultLocale: String
    public var languages: [SupportTemplateRepoListItem]
    public var extras: [SupportTemplateRepoListItem]

    public init(version: String = "", baseUrl: String = "", defaultLocale: String = "", languages: [SupportTemplateRepoListItem] = [], extras: [SupportTemplateRepoListItem] = []) {
        self.version = version
        self.baseUrl = baseUrl
        self.defaultLocale = defaultLocale
        self.languages = languages
        self.extras = extras
    }
}

public enum SupportTemplateRepoListFetchError: Error, Equatable {
    case fetch(SupportTemplatesFetchError)
    case notList
}

public typealias SupportTemplateRepoListFetch = (URL, @escaping (Result<SupportTemplateRepoList, SupportTemplateRepoListFetchError>) -> Void) -> Void

public enum SupportTemplateRepoEntryKind: Equatable {
    case language
    case extra
}

public struct SupportTemplateRepoEntry: Equatable {
    public let kind: SupportTemplateRepoEntryKind
    public let code: String
    public let name: String
    public let nativeName: String
    public let rtl: Bool
    public let url: String
    public let fileName: String
}

public struct SupportTemplateRepo: Equatable {
    public let url: String
    public let version: String
    public let defaultLocale: String
    public let languages: [SupportTemplateRepoEntry]
    public let extras: [SupportTemplateRepoEntry]

    public var entries: [SupportTemplateRepoEntry] {
        return self.languages + self.extras
    }

    public static func make(listUrl: String, list: SupportTemplateRepoList) -> SupportTemplateRepo? {
        let baseUrl = trimmedString(list.baseUrl)
        let base = supportTemplateRepoIsFetchable(baseUrl) ? baseUrl : listUrl
        var urls = Set<String>()
        var names = Set<String>()
        func entries(_ items: [SupportTemplateRepoListItem], kind: SupportTemplateRepoEntryKind) -> [SupportTemplateRepoEntry] {
            return items.compactMap { item in
                guard let entry = supportTemplateRepoEntry(item, kind: kind, base: base), !urls.contains(entry.url), !names.contains(entry.fileName.lowercased()) else {
                    return nil
                }
                urls.insert(entry.url)
                names.insert(entry.fileName.lowercased())
                return entry
            }
        }
        let languages = entries(list.languages, kind: .language)
        if languages.isEmpty {
            return nil
        }
        let extras = entries(list.extras, kind: .extra)
        return SupportTemplateRepo(url: listUrl, version: trimmedString(list.version), defaultLocale: trimmedString(list.defaultLocale), languages: languages, extras: extras)
    }
}

private let supportTemplateRepoMaximumUrlBytes = 4096

public func supportTemplateRepoIsFetchable(_ string: String) -> Bool {
    guard string.utf8.count <= supportTemplateRepoMaximumUrlBytes, let url = URL(string: string), let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https", let host = url.host, !host.isEmpty else {
        return false
    }
    return true
}

public func supportTemplateRepoResolvedUrl(base: String, reference: String) -> String? {
    let trimmed = trimmedString(reference)
    guard !trimmed.isEmpty, let url = URL(string: trimmed) else {
        return nil
    }
    let result: String
    if url.scheme != nil {
        result = trimmed
    } else {
        guard var baseUrl = URL(string: base) else {
            return nil
        }
        if baseUrl.path.isEmpty, let withPath = URL(string: base + "/") {
            baseUrl = withPath
        }
        guard let resolved = URL(string: trimmed, relativeTo: baseUrl) else {
            return nil
        }
        result = resolved.absoluteString
    }
    return supportTemplateRepoIsFetchable(result) ? result : nil
}

public func supportTemplateRepoFileNameIsValid(_ name: String) -> Bool {
    return isSupportTemplatesFileName(name) && !name.contains("/") && name.lowercased() != "tl_.txt"
}

public func supportTemplateRepoFileName(url: String, code: String) -> String? {
    guard let parsed = URL(string: url) else {
        return nil
    }
    let path = parsed.path
    let segment = path.components(separatedBy: "/").last ?? ""
    if supportTemplateRepoFileNameIsValid(segment) {
        return segment
    }
    let fallback = supportTemplatesFileNameNormalized(code.replacingOccurrences(of: "/", with: "_"))
    return supportTemplateRepoFileNameIsValid(fallback) ? fallback : nil
}

public func supportTemplateRepoTitle(_ url: String) -> String {
    guard let parsed = URL(string: url), let host = parsed.host, !host.isEmpty else {
        return url
    }
    return host + parsed.path
}

private func supportTemplateRepoEntry(_ item: SupportTemplateRepoListItem, kind: SupportTemplateRepoEntryKind, base: String) -> SupportTemplateRepoEntry? {
    let code = trimmedString(item.code)
    guard let url = supportTemplateRepoResolvedUrl(base: base, reference: item.url), let fileName = supportTemplateRepoFileName(url: url, code: code) else {
        return nil
    }
    let name = supportTemplateRepoFirstNonEmpty([trimmedString(item.name), code, fileName])
    let nativeName = supportTemplateRepoFirstNonEmpty([trimmedString(item.nativeName), name])
    return SupportTemplateRepoEntry(kind: kind, code: code, name: name, nativeName: nativeName, rtl: item.rtl, url: url, fileName: fileName)
}

private func supportTemplateRepoFirstNonEmpty(_ values: [String]) -> String {
    return values.first(where: { !$0.isEmpty }) ?? ""
}
