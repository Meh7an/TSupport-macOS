import XCTest
import SwiftSignalKit
import SupportMode

final class SupportModeLostTests: XCTestCase {
    private var phone: ValuePromise<String?>!
    private var isPrimary: ValuePromise<Bool>!
    private var events = 0
    private var disposable: Disposable?

    override func setUp() {
        super.setUp()
        phone = ValuePromise<String?>(nil, ignoreRepeated: false)
        isPrimary = ValuePromise<Bool>(false, ignoreRepeated: false)
        events = 0
    }

    override func tearDown() {
        disposable?.dispose()
        disposable = nil
        super.tearDown()
    }

    private func watch(isSupportUser: Bool) {
        disposable = supportModeLostSignal(isSupportUser: isSupportUser, ownPhone: phone.get(), isPrimary: isPrimary.get()).start(next: { [weak self] in
            self?.events += 1
        })
    }

    func testSupportPhoneOnPrimaryAccountFires() {
        watch(isSupportUser: false)
        phone.set("4241234567")
        XCTAssertEqual(events, 0)
        isPrimary.set(true)
        XCTAssertEqual(events, 1)
    }

    func testFiresOnceWhenPrimaryRepeats() {
        isPrimary.set(true)
        watch(isSupportUser: false)
        phone.set("424")
        isPrimary.set(false)
        isPrimary.set(true)
        XCTAssertEqual(events, 1)
    }

    func testSupportUserNeverFires() {
        isPrimary.set(true)
        watch(isSupportUser: true)
        phone.set("4241234567")
        XCTAssertEqual(events, 0)
    }

    func testNonSupportPhonesNeverFire() {
        for value in ["42", "420123", "421123", "423123", "42777", "14241234567"] {
            var fired = false
            let disposable = supportModeLostSignal(isSupportUser: false, ownPhone: .single(value), isPrimary: .single(true)).start(next: {
                fired = true
            })
            disposable.dispose()
            XCTAssertFalse(fired, value)
        }
    }

    func testOnlyFirstKnownPhoneDecides() {
        isPrimary.set(true)
        watch(isSupportUser: false)
        phone.set("15551234567")
        phone.set("4241234567")
        XCTAssertEqual(events, 0)
    }

    func testWaitsUntilPhoneIsKnown() {
        isPrimary.set(true)
        watch(isSupportUser: false)
        phone.set(nil)
        XCTAssertEqual(events, 0)
        phone.set("42412")
        XCTAssertEqual(events, 1)
    }

    func testOfferIsClaimedOnce() {
        let offer = SupportModeLostOffer()
        XCTAssertTrue(offer.claim())
        XCTAssertFalse(offer.claim())
        XCTAssertFalse(offer.claim())
    }
}
