import XCTest
import SwiftSignalKit
import SupportMode

final class SupportClaimReleaseTests: XCTestCase {
    private func completes(_ signal: Signal<Never, NoError>) -> Bool {
        var completed = false
        let _ = signal.start(completed: {
            completed = true
        })
        return completed
    }

    func testNothingToReleaseCompletesAtOnce() {
        XCTAssertTrue(self.completes(supportReleaseClaims([], queue: Queue())))
    }

    func testWaitsForEveryRelease() {
        let first = ValuePipe<Void>()
        let second = ValuePipe<Void>()
        let releases: [Signal<Never, NoError>] = [first, second].map { pipe in
            return pipe.signal() |> take(1) |> ignoreValues
        }
        var completed = false
        let disposable = supportReleaseClaims(releases, timeout: 60.0, queue: Queue()).start(completed: {
            completed = true
        })
        first.putNext(Void())
        XCTAssertFalse(completed)
        second.putNext(Void())
        XCTAssertTrue(completed)
        disposable.dispose()
    }

    func testGivesUpAfterTheTimeout() {
        let done = self.expectation(description: "released")
        let disposable = supportReleaseClaims([.never()], timeout: 0.1, queue: Queue()).start(completed: {
            done.fulfill()
        })
        self.wait(for: [done], timeout: 2.0)
        disposable.dispose()
    }
}
