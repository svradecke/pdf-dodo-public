import PDFKit

/// pdf-dodo liest nur. Formularfelder (Widget-Anmerkungen) wären in PDFKit sonst ausfüllbar: Eingaben landeten nur im
/// Speicher und gingen beim Schließen ohne Warnung verloren. Deshalb werden sie vor dem Anzeigen schreibgeschützt.
/// Das ändert nur das Dokument im Speicher, nie die Datei.
public enum FormLock {
    /// Setzt alle Formularfelder der Seite auf „nur lesen“. Liefert die Zahl der geänderten Felder.
    @discardableResult
    public static func lock(_ page: PDFPage) -> Int {
        var count = 0
        for annotation in page.annotations where annotation.type == "Widget" && !annotation.isReadOnly {
            annotation.isReadOnly = true
            count += 1
        }
        return count
    }

    /// Schützt die Seiten mit den angegebenen Indizes (z. B. die gerade sichtbare Doppelseite).
    public static func lock(_ document: PDFDocument, pages indices: [Int]) {
        for index in indices {
            if let page = document.page(at: index) { lock(page) }
        }
    }
}
