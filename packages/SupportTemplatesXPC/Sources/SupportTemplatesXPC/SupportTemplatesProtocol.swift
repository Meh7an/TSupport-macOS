import Foundation

@objc public protocol SupportTemplatesServiceXPC {
    func fetchTemplates(_ url: String, reply: @escaping (Data?, Int32, String) -> Void)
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
}

public enum SupportTemplatesLimits {
    public static let bundleName = "SupportTemplatesService.xpc"
    public static let maximumFileBytes = 16 * 1024 * 1024
    public static let maximumUrlBytes = 4096
    public static let maximumDetailBytes = 512
    public static let maximumConcurrentFetches = 8
    public static let maximumConnections = 4
    public static let requestTimeout: TimeInterval = 30
    public static let replyTimeout: TimeInterval = 45

    public static func interface() -> NSXPCInterface {
        return NSXPCInterface(with: SupportTemplatesServiceXPC.self)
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
