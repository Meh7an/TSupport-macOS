import XCTest
import SupportMode

final class SupportTagsSelectionTests: XCTestCase {
    private let hashtags = ["#one", "#two", "#three"]

    private func layout(_ kinds: [SupportTagsPillKind]) -> SupportTagsLayout {
        let pills = kinds.enumerated().map { index, kind in
            SupportTagsPill(kind: kind, frame: CGRect(x: CGFloat(index) * 60.0, y: 0.0, width: 50.0, height: 20.0))
        }
        return SupportTagsLayout(pills: pills, size: CGSize(width: CGFloat(kinds.count) * 60.0 - 10.0, height: 20.0))
    }

    private var targets: [SupportTagsSelectionTarget] {
        supportTagsSelectionText(hashtags: hashtags, layout: layout([.tag(0), .tag(1), .tag(2)]), top: 100.0).targets
    }

    func testTheTextJoinsTheVisibleHashtagsWithSpaces() {
        let selection = supportTagsSelectionText(hashtags: hashtags, layout: layout([.tag(0), .tag(1), .tag(2)]), top: 100.0)
        XCTAssertEqual(selection.text, "#one #two #three")
        XCTAssertEqual(selection.targets.map(\.range), [NSRange(location: 0, length: 4), NSRange(location: 5, length: 4), NSRange(location: 10, length: 6)])
        XCTAssertEqual(selection.targets[1].frame, CGRect(x: 60.0, y: 100.0, width: 50.0, height: 20.0))
    }

    func testACollapsedRowSkipsTheToggleAndTheHiddenHashtags() {
        let selection = supportTagsSelectionText(hashtags: hashtags + ["#four"], layout: layout([.tag(0), .tag(1), .toggle(.more(2))]), top: 7.0)
        XCTAssertEqual(selection.text, "#one #two")
        XCTAssertEqual(selection.targets.count, 2)
    }

    func testAPointSnapsToTheNearestPillBoundary() {
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: CGPoint(x: 70.0, y: 110.0)), 5)
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: CGPoint(x: 90.0, y: 110.0)), 9)
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: CGPoint(x: 500.0, y: 400.0)), 16)
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: CGPoint(x: -40.0, y: 110.0)), 0)
        XCTAssertNil(supportTagsSelectionOffset(targets: [], point: .zero))
    }

    func testTheSelectionEdgePointsMapToTheFirstAndLastHashtag() {
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: .zero), 0)
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: CGPoint(x: 170.0, y: .greatestFiniteMagnitude)), 16)
    }

    func testVerticalDistanceWeighsFourTimesTheHorizontal() {
        let targets = [
            SupportTagsSelectionTarget(range: NSRange(location: 10, length: 4), frame: CGRect(x: 0.0, y: 0.0, width: 50.0, height: 20.0)),
            SupportTagsSelectionTarget(range: NSRange(location: 20, length: 4), frame: CGRect(x: 100.0, y: 40.0, width: 50.0, height: 20.0))
        ]
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: CGPoint(x: 80.0, y: 25.0)), 14)
        XCTAssertEqual(supportTagsSelectionOffset(targets: targets, point: CGPoint(x: 80.0, y: 38.0)), 20)
    }

    func testARangeGrowsToWholeHashtags() {
        XCTAssertEqual(supportTagsExpandedRange(targets: targets, range: NSRange(location: 6, length: 3)), NSRange(location: 5, length: 4))
        XCTAssertEqual(supportTagsExpandedRange(targets: targets, range: NSRange(location: 1, length: 6)), NSRange(location: 0, length: 9))
        XCTAssertNil(supportTagsExpandedRange(targets: targets, range: NSRange(location: 4, length: 1)))
        XCTAssertNil(supportTagsExpandedRange(targets: targets, range: NSRange(location: 5, length: 0)))
    }

    func testADragSelectsWholeHashtagsBetweenItsEnds() {
        XCTAssertEqual(supportTagsSelectedRange(targets: targets, start: .zero, end: CGPoint(x: 90.0, y: 110.0)), NSRange(location: 0, length: 9))
        XCTAssertEqual(supportTagsSelectedRange(targets: targets, start: CGPoint(x: 150.0, y: 110.0), end: CGPoint(x: 70.0, y: 105.0)), NSRange(location: 5, length: 11))
        XCTAssertEqual(supportTagsSelectedRange(targets: targets, start: CGPoint(x: 62.0, y: 110.0), end: CGPoint(x: 100.0, y: 110.0)), NSRange(location: 5, length: 4))
        XCTAssertNil(supportTagsSelectedRange(targets: targets, start: CGPoint(x: 62.0, y: 110.0), end: CGPoint(x: 70.0, y: 110.0)))
    }

    func testTheSelectedFramesAreThePillsOfTheSelectedHashtags() {
        XCTAssertEqual(supportTagsSelectedFrames(targets: targets, range: NSRange(location: 5, length: 11)), [
            CGRect(x: 60.0, y: 100.0, width: 50.0, height: 20.0),
            CGRect(x: 120.0, y: 100.0, width: 50.0, height: 20.0)
        ])
        XCTAssertEqual(supportTagsSelectionTarget(targets: targets, at: CGPoint(x: 130.0, y: 110.0))?.range, NSRange(location: 10, length: 6))
        XCTAssertNil(supportTagsSelectionTarget(targets: targets, at: CGPoint(x: 55.0, y: 110.0)))
    }
}
