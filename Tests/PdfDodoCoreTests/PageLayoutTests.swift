import XCTest
@testable import PdfDodoCore

final class PageLayoutTests: XCTestCase {
    func testSinglePageAlwaysOnePage() {
        XCTAssertEqual(PageLayout.single.spread(containing: 3, pageCount: 10), [3])
        XCTAssertEqual(PageLayout.single.spread(containing: 0, pageCount: 10), [0])
        XCTAssertEqual(PageLayout.single.spreadStart(containing: 7), 7)
    }

    func testDoublePagePairs() {
        XCTAssertEqual(PageLayout.double.spread(containing: 0, pageCount: 10), [0, 1])
        XCTAssertEqual(PageLayout.double.spread(containing: 1, pageCount: 10), [0, 1])
        XCTAssertEqual(PageLayout.double.spread(containing: 4, pageCount: 10), [4, 5])
        XCTAssertEqual(PageLayout.double.spreadStart(containing: 5), 4)
    }

    func testBookLayoutKeepsCoverAlone() {
        XCTAssertEqual(PageLayout.doubleWithCover.spread(containing: 0, pageCount: 10), [0])
        XCTAssertEqual(PageLayout.doubleWithCover.spread(containing: 1, pageCount: 10), [1, 2])
        XCTAssertEqual(PageLayout.doubleWithCover.spread(containing: 2, pageCount: 10), [1, 2])
        XCTAssertEqual(PageLayout.doubleWithCover.spread(containing: 3, pageCount: 10), [3, 4])
    }

    func testOddLastPageIsAlone() {
        XCTAssertEqual(PageLayout.double.spread(containing: 4, pageCount: 5), [4])
        XCTAssertEqual(PageLayout.doubleWithCover.spread(containing: 4, pageCount: 5), [3, 4])
    }

    func testNextAndPreviousSpread() {
        XCTAssertEqual(PageLayout.double.nextSpreadStart(after: 0, pageCount: 10), 2)
        XCTAssertEqual(PageLayout.double.nextSpreadStart(after: 1, pageCount: 10), 2)
        XCTAssertEqual(PageLayout.double.previousSpreadStart(before: 4, pageCount: 10), 2)
        XCTAssertEqual(PageLayout.double.previousSpreadStart(before: 0, pageCount: 10), 0)
        XCTAssertEqual(PageLayout.double.nextSpreadStart(after: 8, pageCount: 10), 8)
    }

    func testBookNavigationSkipsCoverGap() {
        XCTAssertEqual(PageLayout.doubleWithCover.nextSpreadStart(after: 0, pageCount: 10), 1)
        XCTAssertEqual(PageLayout.doubleWithCover.nextSpreadStart(after: 1, pageCount: 10), 3)
        XCTAssertEqual(PageLayout.doubleWithCover.previousSpreadStart(before: 3, pageCount: 10), 1)
        XCTAssertEqual(PageLayout.doubleWithCover.previousSpreadStart(before: 1, pageCount: 10), 0)
    }

    func testNavigationStaysAtEdges() {
        XCTAssertEqual(PageLayout.single.nextSpreadStart(after: 9, pageCount: 10), 9)
        XCTAssertEqual(PageLayout.single.previousSpreadStart(before: 0, pageCount: 10), 0)
    }

    func testPositionDescription() {
        XCTAssertEqual(
            PageLayout.double.positionDescription(pageIndex: 4, pageCount: 10),
            "Seiten 5–6 von 10"
        )
        XCTAssertEqual(
            PageLayout.single.positionDescription(pageIndex: 0, pageCount: 1),
            "Seite 1 von 1"
        )
    }

    func testEmptyDocumentIsSafe() {
        XCTAssertEqual(PageLayout.double.spread(containing: 0, pageCount: 0), [])
        XCTAssertEqual(PageLayout.double.nextSpreadStart(after: 0, pageCount: 0), 0)
        XCTAssertEqual(PageLayout.double.positionDescription(pageIndex: 0, pageCount: 0), "Keine Seiten")
    }
}
