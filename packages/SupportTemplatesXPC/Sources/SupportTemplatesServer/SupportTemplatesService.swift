import Foundation
import SupportTemplates
import SupportTemplatesXPC

public enum SupportTemplatesDownload: Equatable {
    case data(Data)
    case network(String)
    case http(Int)
    case noData
    case tooLarge
}

public typealias SupportTemplatesDownloader = (URL, @escaping (SupportTemplatesDownload) -> Void) -> Void

public func supportTemplatesUrlSessionDownloader() -> SupportTemplatesDownloader {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.httpCookieStorage = nil
    configuration.httpShouldSetCookies = false
    configuration.urlCache = nil
    configuration.timeoutIntervalForRequest = SupportTemplatesLimits.requestTimeout
    configuration.timeoutIntervalForResource = SupportTemplatesLimits.requestTimeout
    let session = URLSession(configuration: configuration)
    return { url, completion in
        session.downloadTask(with: url, completionHandler: { location, response, error in
            if let error {
                completion(.network(error.localizedDescription))
                return
            }
            if let response = response as? HTTPURLResponse, !(200 ..< 300).contains(response.statusCode) {
                completion(.http(response.statusCode))
                return
            }
            if let response, response.expectedContentLength > Int64(SupportTemplatesLimits.maximumFileBytes) {
                completion(.tooLarge)
                return
            }
            guard let location else {
                completion(.noData)
                return
            }
            let size = (try? FileManager.default.attributesOfItem(atPath: location.path)[.size] as? Int) ?? 0
            if size > SupportTemplatesLimits.maximumFileBytes {
                completion(.tooLarge)
                return
            }
            if let data = try? Data(contentsOf: location) {
                completion(.data(data))
            } else {
                completion(.noData)
            }
        }).resume()
    }
}

public func supportTemplatesReply(_ download: SupportTemplatesDownload) -> (Data?, SupportTemplatesReplyCode, String) {
    switch download {
    case let .network(reason):
        return (nil, .network, SupportTemplatesLimits.boundedDetail(reason))
    case let .http(status):
        return (nil, .http, "\(status)")
    case .noData:
        return (nil, .noData, "")
    case .tooLarge:
        return (nil, .tooLarge, "")
    case let .data(data):
        switch supportTemplatesCanonicalText(data) {
        case let .text(text):
            return (text, .success, "")
        case .tooLarge:
            return (nil, .tooLarge, "")
        case .notText:
            return (nil, .notText, "")
        case .noTemplates:
            return (nil, .noTemplates, "")
        }
    }
}

public final class SupportTemplatesSession: NSObject, SupportTemplatesServiceXPC {
    private let sandboxed: Bool
    private let download: SupportTemplatesDownloader
    private let lock = NSLock()
    private var running = 0
    private var invalidated = false

    public init(sandboxed: Bool, download: @escaping SupportTemplatesDownloader) {
        self.sandboxed = sandboxed
        self.download = download
    }

    public func invalidate() {
        self.lock.lock()
        self.invalidated = true
        self.lock.unlock()
    }

    public func fetchTemplates(_ url: String, reply: @escaping (Data?, Int32, String) -> Void) {
        self.start(url, refused: { code, detail in
            reply(nil, code.rawValue, detail)
        }, downloaded: { download in
            let (data, code, detail) = supportTemplatesReply(download)
            reply(data, code.rawValue, detail)
        })
    }

    public func fetchTemplateList(_ url: String, reply: @escaping ([String]?, Int32, String) -> Void) {
        self.start(url, refused: { code, detail in
            reply(nil, code.rawValue, detail)
        }, downloaded: { download in
            let (fields, code, detail) = supportTemplateListReply(download)
            reply(fields, code.rawValue, detail)
        })
    }

    private func start(_ url: String, refused: (SupportTemplatesReplyCode, String) -> Void, downloaded: @escaping (SupportTemplatesDownload) -> Void) {
        guard self.sandboxed else {
            refused(.refused, "")
            return
        }
        guard let fetchUrl = SupportTemplatesLimits.fetchUrl(url) else {
            refused(.invalidUrl, NSError(domain: NSURLErrorDomain, code: NSURLErrorBadURL).localizedDescription)
            return
        }
        self.lock.lock()
        guard !self.invalidated, self.running < SupportTemplatesLimits.maximumConcurrentFetches else {
            self.lock.unlock()
            refused(.refused, "")
            return
        }
        self.running += 1
        self.lock.unlock()
        self.download(fetchUrl, { [weak self] download in
            if let self {
                self.lock.lock()
                self.running -= 1
                self.lock.unlock()
            }
            downloaded(download)
        })
    }
}

public final class SupportTemplatesService: NSObject, NSXPCListenerDelegate {
    public static func run() -> Never {
        let service = SupportTemplatesService(sandboxed: ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil, download: supportTemplatesUrlSessionDownloader())
        service.exitsWhenUnused = true
        let listener = NSXPCListener.service()
        listener.delegate = service
        withExtendedLifetime(service) {
            listener.resume()
        }
        exit(EXIT_FAILURE)
    }

    private let sandboxed: Bool
    private let download: SupportTemplatesDownloader
    private let lock = NSLock()
    private var connections: [ObjectIdentifier: NSXPCConnection] = [:]
    var exitsWhenUnused = false
    var unusedGrace: TimeInterval = 5
    var terminate: () -> Void = { exit(EXIT_SUCCESS) }

    public init(sandboxed: Bool, download: @escaping SupportTemplatesDownloader) {
        self.sandboxed = sandboxed
        self.download = download
        super.init()
    }

    public func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        let key = ObjectIdentifier(connection)
        self.lock.lock()
        guard self.connections.count < SupportTemplatesLimits.maximumConnections else {
            self.lock.unlock()
            return false
        }
        self.connections[key] = connection
        self.lock.unlock()
        let session = SupportTemplatesSession(sandboxed: self.sandboxed, download: self.download)
        connection.exportedInterface = SupportTemplatesLimits.interface()
        connection.exportedObject = session
        connection.invalidationHandler = { [weak self, weak session] in
            session?.invalidate()
            guard let self else {
                return
            }
            self.lock.lock()
            self.connections.removeValue(forKey: key)
            let unused = self.connections.isEmpty
            self.lock.unlock()
            if unused {
                self.scheduleExitIfUnused()
            }
        }
        connection.interruptionHandler = { [weak session] in
            session?.invalidate()
        }
        connection.resume()
        return true
    }

    private func scheduleExitIfUnused() {
        guard self.exitsWhenUnused else {
            return
        }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + self.unusedGrace) { [weak self] in
            guard let self else {
                return
            }
            self.lock.lock()
            let unused = self.connections.isEmpty
            self.lock.unlock()
            if unused {
                self.terminate()
            }
        }
    }
}
