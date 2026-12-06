import CryptoKit
import PDFKit
import XCTest
@testable import PdfDodoCore

/// Fehlerfälle aus der Prüfung „Datensicherheit“ (Docs/Reports/2026-12-Datensicherheit.md).
final class DataSafetyTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName = ""
    private var folder: URL!

    override func setUpWithError() throws {
        suiteName = "PdfDodoSafety.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(suiteName)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Gespeicherte Listen

    func testDamagedRecentEntryDoesNotEraseTheOthers() throws {
        let json = #"[{"path":"/a.pdf","title":"A","lastOpened":0},{"kaputt":true},{"path":"/b.pdf","title":"B","lastOpened":0}]"#
        defaults.set(Data(json.utf8), forKey: RecentDocumentsStore.defaultKey)
        let store = RecentDocumentsStore(defaults: defaults)
        XCTAssertEqual(store.load().map(\.path), ["/a.pdf", "/b.pdf"])
        // Das nächste Speichern darf die lesbaren Einträge nicht verlieren.
        let after = store.add(URL(fileURLWithPath: "/c.pdf"), title: "C")
        XCTAssertEqual(after.map(\.path), ["/c.pdf", "/a.pdf", "/b.pdf"])
    }

    func testRecentEntryWithMissingFieldsIsKept() {
        defaults.set(Data(#"[{"path":"/Ordner/Bericht.pdf"}]"#.utf8), forKey: RecentDocumentsStore.defaultKey)
        let documents = RecentDocumentsStore(defaults: defaults).load()
        XCTAssertEqual(documents.first?.title, "Bericht")
    }

    func testDamagedPositionDoesNotEraseTheOthers() {
        let json = #"{"/a.pdf":{"page":4,"date":0},"/b.pdf":{"seite":"x"},"/c.pdf":{"page":7}}"#
        defaults.set(Data(json.utf8), forKey: ReadingPositionStore.defaultKey)
        let store = ReadingPositionStore(defaults: defaults)
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/a.pdf")), 4)
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/c.pdf")), 7)
        store.setPage(1, for: URL(fileURLWithPath: "/d.pdf"))
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/a.pdf")), 4)
        XCTAssertEqual(store.page(for: URL(fileURLWithPath: "/c.pdf")), 7)
    }

    // MARK: PDF-Dateien

    func testFormFieldsBecomeReadOnlyAndFileStaysUntouched() throws {
        let url = try makeForm()
        let before = try hash(url)
        let document = try XCTUnwrap(PDFDocument(url: url))
        let page = try XCTUnwrap(document.page(at: 0))
        XCTAssertTrue(page.annotations.contains { !$0.isReadOnly })
        XCTAssertEqual(FormLock.lock(page), 2)
        XCTAssertTrue(page.annotations.allSatisfy(\.isReadOnly))
        XCTAssertEqual(FormLock.lock(page), 0, "zweites Mal: nichts mehr zu tun")
        XCTAssertEqual(try hash(url), before, "die Datei auf der Platte bleibt unverändert")
    }

    func testDamagedFileIsRejectedAndLeftAlone() throws {
        let url = folder.appendingPathComponent("Kaputt.pdf")
        try Data("%PDF-1.7 abgebrochen".utf8).write(to: url)
        let before = try hash(url)
        XCTAssertNil(PDFDocument(url: url))
        XCTAssertEqual(try hash(url), before)
    }

    func testEncryptedFileStaysEncryptedOnDisk() throws {
        let url = try makeForm(password: "probe")
        let before = try hash(url)
        let document = try XCTUnwrap(PDFDocument(url: url))
        XCTAssertTrue(document.isLocked)
        XCTAssertTrue(document.unlock(withPassword: "probe"))
        if let page = document.page(at: 0) { FormLock.lock(page) }
        XCTAssertEqual(try hash(url), before)
    }

    // MARK: Hilfen

    private func makeForm(password: String? = nil) throws -> URL {
        let blank = folder.appendingPathComponent("leer-\(UUID().uuidString).pdf")
        var box = CGRect(x: 0, y: 0, width: 300, height: 300)
        let context = try XCTUnwrap(CGContext(blank as CFURL, mediaBox: &box, nil))
        context.beginPDFPage(nil)
        context.endPDFPage()
        context.closePDF()
        let document = try XCTUnwrap(PDFDocument(url: blank))
        let page = try XCTUnwrap(document.page(at: 0))
        let text = PDFAnnotation(bounds: CGRect(x: 20, y: 200, width: 200, height: 30), forType: .widget, withProperties: nil)
        text.widgetFieldType = .text
        text.fieldName = "name"
        page.addAnnotation(text)
        let check = PDFAnnotation(bounds: CGRect(x: 20, y: 150, width: 20, height: 20), forType: .widget, withProperties: nil)
        check.widgetFieldType = .button
        check.widgetControlType = .checkBoxControl
        check.fieldName = "haken"
        page.addAnnotation(check)
        let url = folder.appendingPathComponent("Formular-\(UUID().uuidString).pdf")
        var options: [PDFDocumentWriteOption: Any] = [:]
        if let password {
            options[.userPasswordOption] = password
            options[.ownerPasswordOption] = password + "-besitzer"
        }
        XCTAssertTrue(document.write(to: url, withOptions: options))
        return url
    }

    private func hash(_ url: URL) throws -> String {
        SHA256.hash(data: try Data(contentsOf: url)).map { String(format: "%02x", $0) }.joined()
    }
}
