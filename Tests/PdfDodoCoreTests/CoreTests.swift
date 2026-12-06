import XCTest
@testable import PdfDodoCore

final class RecentDocumentsStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName = ""

    override func setUp() {
        super.setUp()
        suiteName = "PdfDodoTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testEmptyStore() {
        let store = RecentDocumentsStore(defaults: defaults)
        XCTAssertTrue(store.load().isEmpty)
    }

    func testAddPutsNewestFirst() {
        let store = RecentDocumentsStore(defaults: defaults)
        _ = store.add(URL(fileURLWithPath: "/tmp/A.pdf"), title: "A")
        let documents = store.add(URL(fileURLWithPath: "/tmp/B.pdf"), title: "B")

        XCTAssertEqual(documents.map(\.title), ["B", "A"])
        XCTAssertEqual(store.load().map(\.fileName), ["B.pdf", "A.pdf"])
    }

    func testAddingSameDocumentMovesItToFrontWithoutDuplicates() {
        let store = RecentDocumentsStore(defaults: defaults)
        _ = store.add(URL(fileURLWithPath: "/tmp/A.pdf"), title: "A")
        _ = store.add(URL(fileURLWithPath: "/tmp/B.pdf"), title: "B")
        let documents = store.add(URL(fileURLWithPath: "/tmp/A.pdf"), title: "A neu")

        XCTAssertEqual(documents.map(\.title), ["A neu", "B"])
        XCTAssertEqual(documents.count, 2)
    }

    func testMaximumCountIsRespected() {
        let store = RecentDocumentsStore(defaults: defaults, maximumCount: 2)
        _ = store.add(URL(fileURLWithPath: "/tmp/A.pdf"), title: "A")
        _ = store.add(URL(fileURLWithPath: "/tmp/B.pdf"), title: "B")
        let documents = store.add(URL(fileURLWithPath: "/tmp/C.pdf"), title: "C")

        XCTAssertEqual(documents.map(\.title), ["C", "B"])
    }

    func testRemoveAndClear() {
        let store = RecentDocumentsStore(defaults: defaults)
        _ = store.add(URL(fileURLWithPath: "/tmp/A.pdf"), title: "A")
        _ = store.add(URL(fileURLWithPath: "/tmp/B.pdf"), title: "B")

        XCTAssertEqual(store.remove(path: URL(fileURLWithPath: "/tmp/A.pdf").path).map(\.title), ["B"])
        XCTAssertTrue(store.clear().isEmpty)
        XCTAssertTrue(store.load().isEmpty)
    }

    func testTitleFallsBackToFileName() {
        let store = RecentDocumentsStore(defaults: defaults)
        let documents = store.add(URL(fileURLWithPath: "/tmp/Bericht 2026.pdf"), title: "   ")
        XCTAssertEqual(documents.first?.title, "Bericht 2026")
    }
}

final class ReadingPositionStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName = ""

    override func setUp() {
        super.setUp()
        suiteName = "PdfDodoTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testUnknownDocumentHasNoPosition() {
        let store = ReadingPositionStore(defaults: defaults)
        XCTAssertNil(store.page(for: URL(fileURLWithPath: "/tmp/A.pdf")))
    }

    func testPositionRoundTrip() {
        let store = ReadingPositionStore(defaults: defaults)
        let url = URL(fileURLWithPath: "/tmp/A.pdf")
        store.setPage(42, for: url)
        XCTAssertEqual(store.page(for: url), 42)
        store.setPage(7, for: url)
        XCTAssertEqual(store.page(for: url), 7)
    }

    func testPositionsAreSeparatePerDocument() {
        let store = ReadingPositionStore(defaults: defaults)
        store.setPage(1, for: URL(fileURLWithPath: "/tmp/A.pdf"))
        store.setPage(2, for: URL(fileURLWithPath: "/tmp/B.pdf"))
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/tmp/A.pdf")), 1)
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/tmp/B.pdf")), 2)
    }

    func testOldestPositionsArePruned() {
        let store = ReadingPositionStore(defaults: defaults, maximumCount: 2)
        let base = Date(timeIntervalSinceReferenceDate: 0)
        store.setPage(1, for: URL(fileURLWithPath: "/tmp/A.pdf"), date: base)
        store.setPage(2, for: URL(fileURLWithPath: "/tmp/B.pdf"), date: base.addingTimeInterval(10))
        store.setPage(3, for: URL(fileURLWithPath: "/tmp/C.pdf"), date: base.addingTimeInterval(20))

        XCTAssertNil(store.page(for: URL(fileURLWithPath: "/tmp/A.pdf")))
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/tmp/B.pdf")), 2)
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/tmp/C.pdf")), 3)
    }

    func testRemovePage() {
        let store = ReadingPositionStore(defaults: defaults)
        let url = URL(fileURLWithPath: "/tmp/A.pdf")
        store.setPage(3, for: url)
        store.removePage(for: url)
        XCTAssertNil(store.page(for: url))
    }
}

final class ZoomMathTests: XCTestCase {
    func testFitWidthScale() {
        XCTAssertEqual(ZoomMath.fitWidthScale(contentWidth: 600, availableWidth: 1200), 2)
        XCTAssertEqual(ZoomMath.fitWidthScale(contentWidth: 1200, availableWidth: 600), 0.5)
    }

    func testFitWidthScaleRejectsInvalidInput() {
        XCTAssertNil(ZoomMath.fitWidthScale(contentWidth: 0, availableWidth: 1200))
        XCTAssertNil(ZoomMath.fitWidthScale(contentWidth: 600, availableWidth: 0))
        XCTAssertNil(ZoomMath.fitWidthScale(contentWidth: .nan, availableWidth: 1200))
    }

    func testClamping() {
        XCTAssertEqual(ZoomMath.clamped(1000), ZoomMath.maximumScale)
        XCTAssertEqual(ZoomMath.clamped(0.0001), ZoomMath.minimumScale)
        XCTAssertEqual(ZoomMath.clamped(1.5), 1.5)
    }

    func testPercent() {
        XCTAssertEqual(ZoomMath.percent(from: 1), 100)
        XCTAssertEqual(ZoomMath.percent(from: 0.755), 76)
    }
}
