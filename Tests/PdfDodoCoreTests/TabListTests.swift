import XCTest
@testable import PdfDodoCore

final class TabListTests: XCTestCase {
    private func list(_ count: Int) -> TabList<Int> {
        var list = TabList(1)
        for id in 2...max(count, 2) where id <= count { list.append(id) }
        return list
    }

    func testStartsWithOneSelectedTab() {
        let tabs = TabList(1)
        XCTAssertEqual(tabs.ids, [1])
        XCTAssertEqual(tabs.selected, 1)
    }

    func testAppendAddsAtEndAndSelects() {
        let tabs = list(3)
        XCTAssertEqual(tabs.ids, [1, 2, 3])
        XCTAssertEqual(tabs.selected, 3)
    }

    func testAppendingExistingOnlySelects() {
        var tabs = list(3)
        tabs.append(1)
        XCTAssertEqual(tabs.ids, [1, 2, 3])
        XCTAssertEqual(tabs.selected, 1)
    }

    func testSelectUnknownIsIgnored() {
        var tabs = list(2)
        tabs.select(9)
        XCTAssertEqual(tabs.selected, 2)
    }

    func testNextAndPreviousWrapAround() {
        var tabs = list(3)
        tabs.selectNext()
        XCTAssertEqual(tabs.selected, 1)
        tabs.selectPrevious()
        XCTAssertEqual(tabs.selected, 3)
        tabs.selectPrevious()
        XCTAssertEqual(tabs.selected, 2)
    }

    func testClosingSelectedSelectsRightNeighbor() {
        var tabs = list(3)
        tabs.select(2)
        XCTAssertTrue(tabs.close(2))
        XCTAssertEqual(tabs.ids, [1, 3])
        XCTAssertEqual(tabs.selected, 3)
    }

    func testClosingSelectedLastSelectsLeftNeighbor() {
        var tabs = list(3)
        XCTAssertTrue(tabs.close(3))
        XCTAssertEqual(tabs.selected, 2)
    }

    func testClosingOtherKeepsSelection() {
        var tabs = list(3)
        XCTAssertTrue(tabs.close(1))
        XCTAssertEqual(tabs.ids, [2, 3])
        XCTAssertEqual(tabs.selected, 3)
    }

    func testOnlyTabStays() {
        var tabs = TabList(1)
        XCTAssertFalse(tabs.close(1))
        XCTAssertEqual(tabs.ids, [1])
    }

    func testClosingUnknownDoesNothing() {
        var tabs = list(2)
        XCTAssertFalse(tabs.close(9))
        XCTAssertEqual(tabs.count, 2)
    }
}
