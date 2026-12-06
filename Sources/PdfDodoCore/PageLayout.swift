import Foundation

/// Wie die Seiten im Fenster angeordnet werden.
///
/// Die App nutzt PDFKit für die eigentliche Darstellung; diese Aufzählung
/// beschreibt nur die Seitenlogik (Einzelseite, Doppelseite, Buch mit Titelblatt)
/// und wird auch für die Navigation und die Seitenanzeige verwendet.
public enum PageLayout: String, CaseIterable, Identifiable, Codable {
    case single
    case double
    case doubleWithCover

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .single: return "Einzelseite"
        case .double: return "Doppelseite"
        case .doubleWithCover: return "Doppelseite mit Titelblatt"
        }
    }

    public var shortTitle: String {
        switch self {
        case .single: return "Einzeln"
        case .double: return "Doppelt"
        case .doubleWithCover: return "Buch"
        }
    }

    public var systemImage: String {
        switch self {
        case .single: return "rectangle.portrait"
        case .double: return "book"
        case .doubleWithCover: return "book.closed"
        }
    }

    public var pagesPerSpread: Int { self == .single ? 1 : 2 }

    public var isDoublePage: Bool { self != .single }

    /// Index der ersten Seite des Doppelseiten-Paares, zu dem `index` gehört.
    public func spreadStart(containing index: Int) -> Int {
        let index = max(0, index)
        switch self {
        case .single:
            return index
        case .double:
            return index - (index % 2)
        case .doubleWithCover:
            if index == 0 { return 0 }
            return 1 + ((index - 1) / 2) * 2
        }
    }

    /// Alle Seiten, die zusammen mit `index` auf dem Schirm stehen.
    public func spread(containing index: Int, pageCount: Int) -> [Int] {
        guard pageCount > 0 else { return [] }
        let clamped = min(max(index, 0), pageCount - 1)
        let start = spreadStart(containing: clamped)
        if self == .doubleWithCover && start == 0 {
            return [0]
        }
        let end = min(start + pagesPerSpread, pageCount)
        guard start < end else { return [] }
        return Array(start..<end)
    }

    /// Erste Seite des nächsten Doppelseiten-Paares (bleibt am Ende stehen).
    public func nextSpreadStart(after index: Int, pageCount: Int) -> Int {
        guard pageCount > 0 else { return 0 }
        let clamped = min(max(index, 0), pageCount - 1)
        let start = spreadStart(containing: clamped)
        let step = (self == .doubleWithCover && start == 0) ? 1 : pagesPerSpread
        let candidate = start + step
        return candidate < pageCount ? candidate : start
    }

    /// Erste Seite des vorherigen Doppelseiten-Paares (bleibt am Anfang stehen).
    public func previousSpreadStart(before index: Int, pageCount: Int) -> Int {
        guard pageCount > 0 else { return 0 }
        let clamped = min(max(index, 0), pageCount - 1)
        let start = spreadStart(containing: clamped)
        return max(0, start - pagesPerSpread)
    }

    /// Beschriftung einer Seitenposition, z. B. „Seiten 4–5 von 120“.
    public func positionDescription(pageIndex: Int, pageCount: Int) -> String {
        guard pageCount > 0 else { return "Keine Seiten" }
        let pages = spread(containing: pageIndex, pageCount: pageCount)
        guard let first = pages.first else { return "Keine Seiten" }
        if pages.count > 1, let last = pages.last {
            return "Seiten \(first + 1)–\(last + 1) von \(pageCount)"
        }
        return "Seite \(first + 1) von \(pageCount)"
    }
}
