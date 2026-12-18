import Foundation
import SupportTemplatesXPC

public func supportTemplateListRecords(_ data: Data) -> SupportTemplateListRecords? {
    guard data.count <= SupportTemplatesLimits.maximumFileBytes, !data.contains(0), String(data: data, encoding: .utf8) != nil, let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
        return nil
    }
    var remaining = SupportTemplatesLimits.maximumListItems
    var languages: [SupportTemplateListItem] = []
    for element in object["languages"] as? [Any] ?? [] where remaining > 0 {
        if let language = element as? [String: Any] {
            languages.append(supportTemplateListItem(code: supportTemplateListString(language["code"]), language))
            remaining -= 1
        }
    }
    var extras: [SupportTemplateListItem] = []
    let meta = object["meta"] as? [String: Any] ?? [:]
    for key in meta.keys.sorted(by: { $0.utf16.lexicographicallyPrecedes($1.utf16) }) where remaining > 0 {
        if let extra = meta[key] as? [String: Any] {
            extras.append(supportTemplateListItem(code: supportTemplateListBounded(key), extra))
            remaining -= 1
        }
    }
    return SupportTemplateListRecords(version: supportTemplateListString(object["version"]), baseUrl: supportTemplateListString(object["base_url"]), defaultLocale: supportTemplateListString(object["default_locale"]), languages: languages, extras: extras)
}

private func supportTemplateListItem(code: String, _ object: [String: Any]) -> SupportTemplateListItem {
    return SupportTemplateListItem(code: code, name: supportTemplateListString(object["name"]), nativeName: supportTemplateListString(object["native_name"]), rtl: supportTemplateListBool(object["rtl"]), url: supportTemplateListString(object["url"]))
}

private func supportTemplateListString(_ value: Any?) -> String {
    guard let string = value as? String else {
        return ""
    }
    return supportTemplateListBounded(string)
}

private func supportTemplateListBounded(_ string: String) -> String {
    return string.utf8.count <= SupportTemplatesLimits.maximumListFieldBytes ? string : ""
}

private func supportTemplateListBool(_ value: Any?) -> Bool {
    guard let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else {
        return false
    }
    return number.boolValue
}

public func supportTemplateListReply(_ download: SupportTemplatesDownload) -> ([String]?, SupportTemplatesReplyCode, String) {
    switch download {
    case let .data(data):
        guard let records = supportTemplateListRecords(data) else {
            return (nil, .notList, "")
        }
        return (records.fields, .success, "")
    case let .network(reason):
        return (nil, .network, SupportTemplatesLimits.boundedDetail(reason))
    case let .http(status):
        return (nil, .http, "\(status)")
    case .noData:
        return (nil, .noData, "")
    case .tooLarge:
        return (nil, .tooLarge, "")
    }
}
