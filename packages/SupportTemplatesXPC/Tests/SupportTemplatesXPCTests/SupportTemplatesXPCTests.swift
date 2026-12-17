import XCTest
import SupportTemplates
import SupportTemplatesXPC
import SupportTemplatesServer

private let sample = "{URL}\nhttps://example.com/tl_a.txt\n\n{QUESTION}\nPayment failed\n{KEYS}\npay\npayment\n{VALUE}\n  Please try another card.\n\n{QUESTION}\nAbout\n{VALUE}\nHello\n\nworld\n"

final class SupportTemplatesCanonicalTests: XCTestCase {
    func testCanonicalTextKeepsEveryTemplateAndDropsTheRest() throws {
        guard case let .text(text) = supportTemplatesCanonicalText(Data(sample.utf8)) else {
            return XCTFail()
        }
        XCTAssertEqual(String(data: text, encoding: .utf8), "{QUESTION}\nAbout\n{VALUE}\nHello\n\nworld\n\n{QUESTION}\nPayment failed\n{KEYS}\npay\npayment\n{VALUE}\nPlease try another card.\n\n")
        let original = parseSupportTemplatesFile(Data(sample.utf8))
        let reparsed = parseSupportTemplatesFile(text)
        XCTAssertEqual(reparsed.questions, original.questions)
        XCTAssertEqual(reparsed.url, "")
    }

    func testCanonicalTextIsStable() throws {
        guard case let .text(first) = supportTemplatesCanonicalText(Data(sample.utf8)), case let .text(second) = supportTemplatesCanonicalText(first) else {
            return XCTFail()
        }
        XCTAssertEqual(first, second)
    }

    func testRejectsWhatTheAppMustNotSee() {
        XCTAssertEqual(supportTemplatesCanonicalText(Data([0xFF, 0xFE, 0x00])), .notText)
        XCTAssertEqual(supportTemplatesCanonicalText(Data("{URL}\nhttps://x\n".utf8)), .noTemplates)
        XCTAssertEqual(supportTemplatesCanonicalText(Data()), .noTemplates)
        XCTAssertEqual(supportTemplatesCanonicalText(Data(count: SupportTemplatesLimits.maximumFileBytes + 1)), .tooLarge)
    }

    func testDownloadsMapToBoundedReplies() {
        let (data, code, _) = supportTemplatesReply(.data(Data(sample.utf8)))
        XCTAssertEqual(code, .success)
        XCTAssertNotNil(data)
        XCTAssertEqual(supportTemplatesReply(.http(404)).1, .http)
        XCTAssertEqual(supportTemplatesReply(.http(404)).2, "404")
        XCTAssertEqual(supportTemplatesReply(.tooLarge).1, .tooLarge)
        XCTAssertEqual(supportTemplatesReply(.noData).1, .noData)
        XCTAssertEqual(supportTemplatesReply(.data(Data([0xFF]))).1, .notText)
        let long = String(repeating: "x", count: 4000)
        XCTAssertEqual(supportTemplatesReply(.network(long)).2.utf8.count, SupportTemplatesLimits.maximumDetailBytes)
    }
}

final class SupportTemplatesClientMappingTests: XCTestCase {
    func testSuccessNeedsBoundedText() {
        XCTAssertEqual(supportTemplatesFetchResult(data: Data("{QUESTION}\nA\n{VALUE}\nB\n".utf8), code: 0, detail: ""), .success(Data("{QUESTION}\nA\n{VALUE}\nB\n".utf8)))
        XCTAssertEqual(supportTemplatesFetchResult(data: Data([0xFF]), code: 0, detail: ""), .failure(.noData))
        XCTAssertEqual(supportTemplatesFetchResult(data: nil, code: 0, detail: ""), .failure(.noData))
        XCTAssertEqual(supportTemplatesFetchResult(data: Data(count: SupportTemplatesLimits.maximumFileBytes + 1), code: 0, detail: ""), .failure(.noData))
    }

    func testFailuresKeepTheirMeaning() {
        XCTAssertEqual(supportTemplatesFetchResult(data: nil, code: 1, detail: "offline"), .failure(.network("offline")))
        XCTAssertEqual(supportTemplatesFetchResult(data: nil, code: 2, detail: ""), .failure(.noData))
        XCTAssertEqual(supportTemplatesFetchResult(data: nil, code: 3, detail: "503"), .failure(.http(503)))
        XCTAssertEqual(supportTemplatesFetchResult(data: nil, code: 4, detail: ""), .failure(.tooLarge))
        XCTAssertEqual(supportTemplatesFetchResult(data: nil, code: 99, detail: "x"), .failure(.network("x")))
    }

    func testRejectedContentReachesTheManagerAsItsOwnProblem() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: root)
        }
        try Data("{URL}\nhttps://a.example/x\n\n{QUESTION}\nA\n{VALUE}\nB\n".utf8).write(to: root.appendingPathComponent("tl_a.txt"))
        try Data("{URL}\nhttps://b.example/x\n\n{QUESTION}\nC\n{VALUE}\nD\n".utf8).write(to: root.appendingPathComponent("tl_b.txt"))
        let manager = SupportTemplatesManager(folderPath: root.path, fetch: { url, completion in
            completion(supportTemplatesFetchResult(data: nil, code: url.host == "a.example" ? 5 : 6, detail: ""))
        }, notify: { _, _ in }, log: { _ in })
        let done = self.expectation(description: "reload")
        var result: SupportTemplatesReloadResult?
        manager.reload(completion: {
            result = $0
            done.fulfill()
        })
        self.wait(for: [done], timeout: 10)
        XCTAssertEqual(result?.errors, [.updateFailed(name: "tl_a.txt", url: "https://a.example/x", problem: .notText), .updateFailed(name: "tl_b.txt", url: "https://b.example/x", problem: .noTemplates)])
        XCTAssertEqual(result?.updatedFiles, [])
    }
}

final class SupportTemplatesSessionTests: XCTestCase {
    private func call(_ session: SupportTemplatesSession, _ url: String) -> (Data?, Int32, String) {
        let done = self.expectation(description: "reply")
        var result: (Data?, Int32, String) = (nil, -1, "")
        session.fetchTemplates(url) { data, code, detail in
            result = (data, code, detail)
            done.fulfill()
        }
        self.wait(for: [done], timeout: 5)
        return result
    }

    func testAnUnsandboxedServiceRefusesToFetch() {
        var fetched = false
        let session = SupportTemplatesSession(sandboxed: false, download: { _, completion in
            fetched = true
            completion(.data(Data(sample.utf8)))
        })
        XCTAssertEqual(self.call(session, "https://example.com/tl_a.txt").1, SupportTemplatesReplyCode.refused.rawValue)
        XCTAssertFalse(fetched)
    }

    func testOnlyHttpUrlsAreFetched() {
        let session = SupportTemplatesSession(sandboxed: true, download: { _, completion in
            completion(.data(Data(sample.utf8)))
        })
        XCTAssertEqual(self.call(session, "file:///etc/hosts").1, SupportTemplatesReplyCode.invalidUrl.rawValue)
        XCTAssertEqual(self.call(session, "ftp://example.com/x").1, SupportTemplatesReplyCode.invalidUrl.rawValue)
        XCTAssertEqual(self.call(session, "https://" + String(repeating: "a", count: 5000)).1, SupportTemplatesReplyCode.invalidUrl.rawValue)
        XCTAssertEqual(self.call(session, "https://example.com/tl_a.txt").1, SupportTemplatesReplyCode.success.rawValue)
    }

    func testConcurrentFetchesAreCapped() {
        var pending: [(SupportTemplatesDownload) -> Void] = []
        let session = SupportTemplatesSession(sandboxed: true, download: { _, completion in
            pending.append(completion)
        })
        for _ in 0 ..< SupportTemplatesLimits.maximumConcurrentFetches {
            session.fetchTemplates("https://example.com/x") { _, _, _ in }
        }
        XCTAssertEqual(self.call(session, "https://example.com/x").1, SupportTemplatesReplyCode.refused.rawValue)
        pending.removeFirst()(.noData)
        let done = self.expectation(description: "admitted")
        session.fetchTemplates("https://example.com/x") { _, _, _ in
            done.fulfill()
        }
        pending.last?(.noData)
        self.wait(for: [done], timeout: 5)
    }
}

final class SupportTemplatesServiceConnectionTests: XCTestCase {
    private final class ListenerDelegate: NSObject, NSXPCListenerDelegate {
        let service: SupportTemplatesService

        init(service: SupportTemplatesService) {
            self.service = service
        }

        func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
            return self.service.listener(listener, shouldAcceptNewConnection: connection)
        }
    }

    func testClientFetchesCanonicalTextOverXPC() {
        let service = SupportTemplatesService(sandboxed: true, download: { url, completion in
            completion(url.path == "/missing" ? .http(404) : .data(Data(sample.utf8)))
        })
        let delegate = ListenerDelegate(service: service)
        let listener = NSXPCListener.anonymous()
        listener.delegate = delegate
        listener.resume()
        let client = SupportTemplatesServiceClient(makeConnection: {
            return NSXPCConnection(listenerEndpoint: listener.endpoint)
        })

        let found = self.expectation(description: "found")
        client.fetch(URL(string: "https://example.com/tl_a.txt")!) { result in
            if case let .success(data) = result {
                XCTAssertEqual(parseSupportTemplatesFile(data).questions.count, 2)
            } else {
                XCTFail("\(result)")
            }
            found.fulfill()
        }
        let missing = self.expectation(description: "missing")
        client.fetch(URL(string: "https://example.com/missing")!) { result in
            XCTAssertEqual(result, .failure(.http(404)))
            missing.fulfill()
        }
        self.wait(for: [found, missing], timeout: 10)
        listener.invalidate()
    }

    func testAMissingServiceFailsWithoutParsingInProcess() {
        let client = SupportTemplatesServiceClient(makeConnection: { nil })
        let done = self.expectation(description: "done")
        client.fetch(URL(string: "https://example.com/tl_a.txt")!) { result in
            if case .failure(.network) = result {
            } else {
                XCTFail("\(result)")
            }
            done.fulfill()
        }
        self.wait(for: [done], timeout: 5)
    }

    func testASilentServiceTimesOut() {
        let service = SupportTemplatesService(sandboxed: true, download: { _, _ in })
        let delegate = ListenerDelegate(service: service)
        let listener = NSXPCListener.anonymous()
        listener.delegate = delegate
        listener.resume()
        let client = SupportTemplatesServiceClient(replyTimeout: 0.5, makeConnection: {
            return NSXPCConnection(listenerEndpoint: listener.endpoint)
        })
        let done = self.expectation(description: "done")
        client.fetch(URL(string: "https://example.com/tl_a.txt")!) { result in
            if case .failure(.network) = result {
            } else {
                XCTFail("\(result)")
            }
            done.fulfill()
        }
        self.wait(for: [done], timeout: 5)
        listener.invalidate()
    }
}
