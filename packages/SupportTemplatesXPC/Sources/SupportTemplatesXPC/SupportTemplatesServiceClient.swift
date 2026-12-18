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
    case .invalidUrl, .refused, .notList, .none:
        return .failure(.network(detail))
    }
}

public enum SupportTemplateListFetchError: Error, Equatable {
    case fetch(SupportTemplatesFetchError)
    case notList
}

public func supportTemplateListResult(fields: [String]?, code: Int32, detail: String) -> Result<SupportTemplateListRecords, SupportTemplateListFetchError> {
    switch SupportTemplatesReplyCode(rawValue: code) {
    case .success:
        guard let fields, let records = SupportTemplateListRecords(fields: fields) else {
            return .failure(.fetch(.noData))
        }
        return .success(records)
    case .notList, .notText, .noTemplates:
        return .failure(.notList)
    case .network, .noData, .http, .tooLarge, .invalidUrl, .refused, .none:
        switch supportTemplatesFetchResult(data: nil, code: code, detail: detail) {
        case let .failure(error):
            return .failure(.fetch(error))
        case .success:
            return .failure(.fetch(.noData))
        }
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
    private let maximumActive: Int
    private var active = 0
    private var waiting: [() -> Void] = []

    public init(replyTimeout: TimeInterval = SupportTemplatesLimits.replyTimeout, maximumActive: Int = SupportTemplatesLimits.maximumClientFetches, makeConnection: @escaping () -> NSXPCConnection?) {
        self.replyTimeout = replyTimeout
        self.maximumActive = max(1, maximumActive)
        self.makeConnection = makeConnection
    }

    public var fetchList: (URL, @escaping (Result<SupportTemplateListRecords, SupportTemplateListFetchError>) -> Void) -> Void {
        return { [weak self] url, completion in
            guard let self else {
                completion(.failure(.fetch(.network(SupportTemplatesServiceClient.unavailableText))))
                return
            }
            self.fetchList(url, completion: completion)
        }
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
        self.call(failure: { .failure(.network($0)) }, completion: completion, start: { proxy, finish in
            proxy.fetchTemplates(url.absoluteString) { data, code, detail in
                finish(supportTemplatesFetchResult(data: data, code: code, detail: detail))
            }
        })
    }

    public func fetchList(_ url: URL, completion: @escaping (Result<SupportTemplateListRecords, SupportTemplateListFetchError>) -> Void) {
        self.call(failure: { .failure(.fetch(.network($0))) }, completion: completion, start: { proxy, finish in
            proxy.fetchTemplateList(url.absoluteString) { fields, code, detail in
                finish(supportTemplateListResult(fields: fields, code: code, detail: detail))
            }
        })
    }

    private func call<T>(failure: @escaping (String) -> T, completion: @escaping (T) -> Void, start: @escaping (SupportTemplatesServiceXPC, @escaping (T) -> Void) -> Void) {
        self.queue.async {
            self.waiting.append({
                self.run(failure: failure, completion: completion, start: start)
            })
            self.startWaiting()
        }
    }

    private func startWaiting() {
        while self.active < self.maximumActive, !self.waiting.isEmpty {
            let next = self.waiting.removeFirst()
            self.active += 1
            next()
        }
    }

    private func finished() {
        self.active -= 1
        self.startWaiting()
    }

    private func run<T>(failure: @escaping (String) -> T, completion: @escaping (T) -> Void, start: @escaping (SupportTemplatesServiceXPC, @escaping (T) -> Void) -> Void) {
        guard let connection = self.makeConnection() else {
            completion(failure(SupportTemplatesServiceClient.unavailableText))
            self.finished()
            return
        }
        let request = Request()
        let queue = self.queue
        let finish: (T) -> Void = { result in
            queue.async {
                if request.isFinished {
                    return
                }
                request.isFinished = true
                connection.invalidate()
                completion(result)
                self.finished()
            }
        }
        connection.remoteObjectInterface = SupportTemplatesLimits.interface()
        connection.interruptionHandler = {
            finish(failure(SupportTemplatesServiceClient.unavailableText))
        }
        connection.invalidationHandler = {
            finish(failure(SupportTemplatesServiceClient.unavailableText))
        }
        connection.resume()
        queue.asyncAfter(deadline: .now() + self.replyTimeout) {
            finish(failure(SupportTemplatesServiceClient.timeoutText))
        }
        let proxy = connection.remoteObjectProxyWithErrorHandler { error in
            finish(failure(error.localizedDescription))
        } as? SupportTemplatesServiceXPC
        guard let proxy else {
            finish(failure(SupportTemplatesServiceClient.unavailableText))
            return
        }
        start(proxy, finish)
    }
}
