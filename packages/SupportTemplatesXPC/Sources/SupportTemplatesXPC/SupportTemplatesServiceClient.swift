import Foundation
import SupportTemplates

public func supportTemplatesFetchResult(data: Data?, code: Int32, detail: String) -> Result<Data, SupportTemplatesFetchError> {
    let detail = SupportTemplatesLimits.boundedDetail(detail)
    switch SupportTemplatesReplyCode(rawValue: code) {
    case .success:
        guard let data, data.count <= SupportTemplatesLimits.maximumFileBytes, String(data: data, encoding: .utf8) != nil else {
            return .failure(.noData)
        }
        return .success(data)
    case .network:
        return .failure(.network(detail))
    case .noData:
        return .failure(.noData)
    case .http:
        return .failure(.http(Int(detail) ?? 0))
    case .tooLarge:
        return .failure(.tooLarge)
    case .notText:
        return .success(Data([0xFF]))
    case .noTemplates:
        return .success(Data())
    case .invalidUrl, .refused, .none:
        return .failure(.network(detail))
    }
}

public final class SupportTemplatesServiceClient {
    public static let shared = SupportTemplatesServiceClient(makeConnection: {
        let url = Bundle.main.bundleURL.appendingPathComponent("Contents/XPCServices/\(SupportTemplatesLimits.bundleName)")
        guard let name = Bundle(url: url)?.bundleIdentifier else {
            return nil
        }
        return NSXPCConnection(serviceName: name)
    })

    private final class Request {
        var isFinished = false
    }

    private let makeConnection: () -> NSXPCConnection?
    private let queue = DispatchQueue(label: "SupportTemplatesServiceClient", qos: .utility)
    private let replyTimeout: TimeInterval

    public init(replyTimeout: TimeInterval = SupportTemplatesLimits.replyTimeout, makeConnection: @escaping () -> NSXPCConnection?) {
        self.replyTimeout = replyTimeout
        self.makeConnection = makeConnection
    }

    public var fetch: SupportTemplatesFetch {
        return { [weak self] url, completion in
            guard let self else {
                completion(.failure(.network(SupportTemplatesServiceClient.unavailableText)))
                return
            }
            self.fetch(url, completion: completion)
        }
    }

    private static var unavailableText: String {
        return NSError(domain: NSCocoaErrorDomain, code: NSXPCConnectionInvalid).localizedDescription
    }

    private static var timeoutText: String {
        return NSError(domain: NSURLErrorDomain, code: NSURLErrorTimedOut).localizedDescription
    }

    public func fetch(_ url: URL, completion: @escaping (Result<Data, SupportTemplatesFetchError>) -> Void) {
        self.queue.async {
            guard let connection = self.makeConnection() else {
                completion(.failure(.network(SupportTemplatesServiceClient.unavailableText)))
                return
            }
            let request = Request()
            let queue = self.queue
            let finish: (Result<Data, SupportTemplatesFetchError>) -> Void = { result in
                queue.async {
                    if request.isFinished {
                        return
                    }
                    request.isFinished = true
                    connection.invalidate()
                    completion(result)
                }
            }
            connection.remoteObjectInterface = SupportTemplatesLimits.interface()
            connection.interruptionHandler = {
                finish(.failure(.network(SupportTemplatesServiceClient.unavailableText)))
            }
            connection.invalidationHandler = {
                finish(.failure(.network(SupportTemplatesServiceClient.unavailableText)))
            }
            connection.resume()
            queue.asyncAfter(deadline: .now() + self.replyTimeout) {
                finish(.failure(.network(SupportTemplatesServiceClient.timeoutText)))
            }
            let proxy = connection.remoteObjectProxyWithErrorHandler { error in
                finish(.failure(.network(error.localizedDescription)))
            } as? SupportTemplatesServiceXPC
            guard let proxy else {
                finish(.failure(.network(SupportTemplatesServiceClient.unavailableText)))
                return
            }
            proxy.fetchTemplates(url.absoluteString) { data, code, detail in
                finish(supportTemplatesFetchResult(data: data, code: code, detail: detail))
            }
        }
    }
}
