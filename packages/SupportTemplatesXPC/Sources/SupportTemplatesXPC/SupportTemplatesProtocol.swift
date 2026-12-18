import Foundation

@objc public protocol SupportTemplatesServiceXPC {
    func fetchTemplates(_ url: String, reply: @escaping (Data?, Int32, String) -> Void)
    func fetchTemplateList(_ url: String, reply: @escaping ([String]?, Int32, String) -> Void)
}

public enum SupportTemplatesReplyCode: Int32 {
    case success = 0
    case network = 1
    case noData = 2
    case http = 3
    case tooLarge = 4
    case notText = 5
    case noTemplates = 6
    case invalidUrl = 7
    case refused = 8
    case notList = 9
}

public struct SupportTemplateListItem: Equatable {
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

public struct SupportTemplateListRecords: Equatable {
    public static let headerCount = 4
    public static let itemFieldCount = 5

    public var version: String
    public var baseUrl: String
    public var defaultLocale: String
    public var languages: [SupportTemplateListItem]
    public var extras: [SupportTemplateListItem]

    public init(version: String = "", baseUrl: String = "", defaultLocale: String = "", languages: [SupportTemplateListItem] = [], extras: [SupportTemplateListItem] = []) {
        self.version = version
        self.baseUrl = baseUrl
        self.defaultLocale = defaultLocale
        self.languages = languages
        self.extras = extras
    }

    public var fields: [String] {
        var result = [self.version, self.baseUrl, self.defaultLocale, "\(self.languages.count)"]
        for item in self.languages + self.extras {
            result += [item.code, item.name, item.nativeName, item.rtl ? "1" : "0", item.url]
        }
        return result
    }

    public init?(fields: [String]) {
        let header = SupportTemplateListRecords.headerCount
        let size = SupportTemplateListRecords.itemFieldCount
        guard fields.count >= header, (fields.count - header) % size == 0, (fields.count - header) / size <= SupportTemplatesLimits.maximumListItems, fields.allSatisfy({ $0.utf8.count <= SupportTemplatesLimits.maximumListFieldBytes }), let languageCount = Int(fields[3]), languageCount >= 0, languageCount <= (fields.count - header) / size else {
            return nil
        }
        var items: [SupportTemplateListItem] = []
        var index = header
        while index < fields.count {
            guard fields[index + 3] == "0" || fields[index + 3] == "1" else {
                return nil
            }
            items.append(SupportTemplateListItem(code: fields[index], name: fields[index + 1], nativeName: fields[index + 2], rtl: fields[index + 3] == "1", url: fields[index + 4]))
            index += size
        }
        self.init(version: fields[0], baseUrl: fields[1], defaultLocale: fields[2], languages: Array(items[0 ..< languageCount]), extras: Array(items[languageCount...]))
    }
}

public enum SupportTemplatesLimits {
    public static let bundleName = "SupportTemplatesService.xpc"
    public static let maximumFileBytes = 16 * 1024 * 1024
    public static let maximumUrlBytes = 4096
    public static let maximumDetailBytes = 512
    public static let maximumConcurrentFetches = 8
    public static let maximumConnections = 8
    public static let maximumClientFetches = 4
    public static let requestTimeout: TimeInterval = 30
    public static let replyTimeout: TimeInterval = 45
    public static let maximumListItems = 500
    public static let maximumListFieldBytes = 4096

    public static func interface() -> NSXPCInterface {
        let interface = NSXPCInterface(with: SupportTemplatesServiceXPC.self)
        let classes = NSSet(array: [NSArray.self, NSString.self])
        interface.setClasses(classes as! Set<AnyHashable>, for: #selector(SupportTemplatesServiceXPC.fetchTemplateList(_:reply:)), argumentIndex: 0, ofReply: true)
        return interface
    }

    public static func fetchUrl(_ string: String) -> URL? {
        guard string.utf8.count <= maximumUrlBytes, let url = URL(string: string), let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https", let host = url.host, !host.isEmpty else {
            return nil
        }
        return url
    }

    public static func boundedDetail(_ detail: String) -> String {
        var result = ""
        for character in detail {
            if result.utf8.count + String(character).utf8.count > maximumDetailBytes {
                break
            }
            result.append(character)
        }
        return result
    }
}
