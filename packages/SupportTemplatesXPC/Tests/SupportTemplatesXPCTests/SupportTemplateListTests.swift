import XCTest
import SupportTemplates
import SupportTemplatesXPC
import SupportTemplatesServer

private let persian = String(String.UnicodeScalarView([0x0641, 0x0627, 0x0631, 0x0633, 0x06CC].compactMap(Unicode.Scalar.init)))

private let listText = """
{
  "version": "2026-12-15",
  "base_url": "https://templates.example.com/",
  "default_locale": "en",
  "meta": {
    "tutorial": { "name": "Tutorial", "url": "https://templates.example.com/tl_about_templates.txt" },
    "redirect": { "name": "Redirect", "url": "https://templates.example.com/tl_redirect.txt" },
    "note": "not an object"
  },
  "languages": [
    { "code": "en", "name": "English", "native_name": "English", "rtl": false, "url": "https://templates.example.com/tl_general_en.txt" },
    { "code": "fa-IR", "name": "Persian (Farsi)", "native_name": "\(persian)", "rtl": true, "url": "tl_general_fa_IR.txt" },
    "not an object",
    { "code": 5, "name": ["x"], "rtl": "true", "url": 7 }
  ]
}
"""

private func records(_ text: String) -> SupportTemplateListRecords? {
    return supportTemplateListRecords(Data(text.utf8))
}

final class SupportTemplateListDecodingTests: XCTestCase {
    func testDecodesTheListFieldsAsPlainRecords() throws {
        let list = try XCTUnwrap(records(listText))
        XCTAssertEqual(list.version, "2026-12-15")
        XCTAssertEqual(list.baseUrl, "https://templates.example.com/")
        XCTAssertEqual(list.defaultLocale, "en")
        XCTAssertEqual(list.languages.count, 3)
        XCTAssertEqual(list.languages[1], SupportTemplateListItem(code: "fa-IR", name: "Persian (Farsi)", nativeName: persian, rtl: true, url: "tl_general_fa_IR.txt"))
        XCTAssertFalse(list.languages[0].rtl)
    }

    func testFieldsOfTheWrongTypeAreEmpty() throws {
        let list = try XCTUnwrap(records(listText))
        XCTAssertEqual(list.languages[2], SupportTemplateListItem())
    }

    func testExtrasComeFromMetaObjectsSortedByKey() throws {
        let list = try XCTUnwrap(records(listText))
        XCTAssertEqual(list.extras.map(\.code), ["redirect", "tutorial"])
        XCTAssertEqual(list.extras[1].name, "Tutorial")
        XCTAssertEqual(try XCTUnwrap(records("{\"meta\": [1], \"languages\": []}")).extras, [])
    }

    func testRejectsWhatIsNotAnObjectOfJson() {
        XCTAssertNil(records("not json at all {"))
        XCTAssertNil(records("[1, 2]"))
        XCTAssertNil(records("\"text\""))
        XCTAssertNil(records(""))
        XCTAssertNil(records("{URL}\nhttps://x.org/tl_en.txt\n\n{QUESTION}\nHi\n{VALUE}\nHello"))
        XCTAssertNil(supportTemplateListRecords(Data([0xC3, 0x28])))
        XCTAssertNil(supportTemplateListRecords(Data("{\"languages\": []}".utf16.flatMap { [UInt8($0 & 0xFF), UInt8($0 >> 8)] })))
    }

    func testCapsTheItemsAndDropsOversizedFields() throws {
        let item = "{\"code\": \"x\", \"url\": \"https://x.org/tl_x.txt\"}"
        let many = try XCTUnwrap(records("{\"languages\": [" + Array(repeating: item, count: SupportTemplatesLimits.maximumListItems + 20).joined(separator: ",") + "], \"meta\": {\"a\": {}}}"))
        XCTAssertEqual(many.languages.count, SupportTemplatesLimits.maximumListItems)
        XCTAssertEqual(many.extras.count, 0)
        let long = String(repeating: "a", count: SupportTemplatesLimits.maximumListFieldBytes + 1)
        let oversized = try XCTUnwrap(records("{\"version\": \"\(long)\", \"languages\": [{\"name\": \"\(long)\", \"url\": \"https://x.org/tl_x.txt\"}]}"))
        XCTAssertEqual(oversized.version, "")
        XCTAssertEqual(oversized.languages[0].name, "")
        XCTAssertEqual(oversized.languages[0].url, "https://x.org/tl_x.txt")
    }

    func testDownloadsMapToBoundedReplies() {
        let (fields, code, _) = supportTemplateListReply(.data(Data(listText.utf8)))
        XCTAssertEqual(code, .success)
        XCTAssertEqual(fields.flatMap(SupportTemplateListRecords.init(fields:)), records(listText))
        XCTAssertEqual(supportTemplateListReply(.data(Data("[1]".utf8))).1, .notList)
        XCTAssertEqual(supportTemplateListReply(.http(404)).1, .http)
        XCTAssertEqual(supportTemplateListReply(.http(404)).2, "404")
        XCTAssertEqual(supportTemplateListReply(.tooLarge).1, .tooLarge)
        XCTAssertEqual(supportTemplateListReply(.noData).1, .noData)
    }
}

final class SupportTemplateListRecordsTests: XCTestCase {
    func testFieldsRoundTrip() throws {
        let list = try XCTUnwrap(records(listText))
        XCTAssertEqual(SupportTemplateListRecords(fields: list.fields), list)
        XCTAssertEqual(SupportTemplateListRecords(fields: SupportTemplateListRecords().fields), SupportTemplateListRecords())
    }

    func testMalformedFieldsAreRefused() {
        XCTAssertNil(SupportTemplateListRecords(fields: []))
        XCTAssertNil(SupportTemplateListRecords(fields: ["1", "", "", "1"]))
        XCTAssertNil(SupportTemplateListRecords(fields: ["1", "", "", "x", "en", "", "", "0", "u"]))
        XCTAssertNil(SupportTemplateListRecords(fields: ["1", "", "", "2", "en", "", "", "0", "u"]))
        XCTAssertNil(SupportTemplateListRecords(fields: ["1", "", "", "1", "en", "", "", "yes", "u"]))
        XCTAssertNil(SupportTemplateListRecords(fields: ["1", "", "", "1", "en", "", "", "0"]))
        XCTAssertNil(SupportTemplateListRecords(fields: ["1", "", "", "1", "en", String(repeating: "a", count: SupportTemplatesLimits.maximumListFieldBytes + 1), "", "0", "u"]))
        let tooMany = ["", "", "", "0"] + Array(repeating: ["c", "", "", "0", "u"], count: SupportTemplatesLimits.maximumListItems + 1).flatMap { $0 }
        XCTAssertNil(SupportTemplateListRecords(fields: tooMany))
    }

    func testClientMapsReplies() {
        let list = SupportTemplateListRecords(version: "1", languages: [SupportTemplateListItem(code: "en", url: "u")])
        XCTAssertEqual(supportTemplateListResult(fields: list.fields, code: SupportTemplatesReplyCode.success.rawValue, detail: ""), .success(list))
        XCTAssertEqual(supportTemplateListResult(fields: ["broken"], code: SupportTemplatesReplyCode.success.rawValue, detail: ""), .failure(.fetch(.noData)))
        XCTAssertEqual(supportTemplateListResult(fields: nil, code: SupportTemplatesReplyCode.notList.rawValue, detail: ""), .failure(.notList))
        XCTAssertEqual(supportTemplateListResult(fields: nil, code: SupportTemplatesReplyCode.http.rawValue, detail: "500"), .failure(.fetch(.http(500))))
        XCTAssertEqual(supportTemplateListResult(fields: nil, code: SupportTemplatesReplyCode.network.rawValue, detail: "offline"), .failure(.fetch(.network("offline"))))
        XCTAssertEqual(supportTemplateListResult(fields: nil, code: SupportTemplatesReplyCode.tooLarge.rawValue, detail: ""), .failure(.fetch(.tooLarge)))
        XCTAssertEqual(supportTemplateListResult(fields: nil, code: 99, detail: "x"), .failure(.fetch(.network("x"))))
    }
}

final class SupportTemplateListConnectionTests: XCTestCase {
    private final class ListenerDelegate: NSObject, NSXPCListenerDelegate {
        let service: SupportTemplatesService

        init(service: SupportTemplatesService) {
            self.service = service
        }

        func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
            return self.service.listener(listener, shouldAcceptNewConnection: connection)
        }
    }

    func testClientFetchesAListOverXPC() {
        let service = SupportTemplatesService(sandboxed: true, download: { url, completion in
            completion(url.path == "/missing" ? .http(404) : url.path == "/text" ? .data(Data("{QUESTION}\nA\n{VALUE}\nB".utf8)) : .data(Data(listText.utf8)))
        })
        let delegate = ListenerDelegate(service: service)
        let listener = NSXPCListener.anonymous()
        listener.delegate = delegate
        listener.resume()
        let client = SupportTemplatesServiceClient(makeConnection: {
            return NSXPCConnection(listenerEndpoint: listener.endpoint)
        })

        let found = self.expectation(description: "found")
        client.fetchList(URL(string: "https://example.com/list.json")!) { result in
            XCTAssertEqual(result, records(listText).map { .success($0) })
            found.fulfill()
        }
        let missing = self.expectation(description: "missing")
        client.fetchList(URL(string: "https://example.com/missing")!) { result in
            XCTAssertEqual(result, .failure(.fetch(.http(404))))
            missing.fulfill()
        }
        let text = self.expectation(description: "text")
        client.fetchList(URL(string: "https://example.com/text")!) { result in
            XCTAssertEqual(result, .failure(.notList))
            text.fulfill()
        }
        self.wait(for: [found, missing, text], timeout: 10)
        listener.invalidate()
    }

    func testClientQueuesFetchesBeyondTheConnectionLimit() {
        let lock = NSLock()
        var running = 0
        var peak = 0
        let service = SupportTemplatesService(sandboxed: true, download: { _, completion in
            lock.lock()
            running += 1
            peak = max(peak, running)
            lock.unlock()
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.2) {
                lock.lock()
                running -= 1
                lock.unlock()
                completion(.data(Data("{QUESTION}\nA\n{VALUE}\nB".utf8)))
            }
        })
        let delegate = ListenerDelegate(service: service)
        let listener = NSXPCListener.anonymous()
        listener.delegate = delegate
        listener.resume()
        let client = SupportTemplatesServiceClient(makeConnection: {
            return NSXPCConnection(listenerEndpoint: listener.endpoint)
        })
        let count = SupportTemplatesLimits.maximumConnections + SupportTemplatesLimits.maximumClientFetches + 1
        var expectations: [XCTestExpectation] = []
        for index in 0 ..< count {
            let done = self.expectation(description: "fetch \(index)")
            expectations.append(done)
            client.fetch(URL(string: "https://example.com/tl_\(index).txt")!) { result in
                if case .failure = result {
                    XCTFail("\(result)")
                }
                done.fulfill()
            }
        }
        self.wait(for: expectations, timeout: 20)
        lock.lock()
        XCTAssertLessThanOrEqual(peak, SupportTemplatesLimits.maximumClientFetches)
        lock.unlock()
        listener.invalidate()
    }
}
