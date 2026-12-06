import AppKit
import Foundation
import PDFKit
import PdfDodoCore

// MARK: - Zoom

enum ZoomMode: String, CaseIterable, Identifiable {
    case fitPage
    case fitWidth
    case actualSize
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fitPage: return L10n.t("Seite einpassen")
        case .fitWidth: return L10n.t("Breite einpassen")
        case .actualSize: return L10n.t("Originalgröße")
        case .custom: return L10n.t("Eigener Zoom")
        }
    }

    var systemImage: String {
        switch self {
        case .fitPage: return "rectangle.arrowtriangle.2.inward"
        case .fitWidth: return "arrow.left.and.right"
        case .actualSize: return "1.square"
        case .custom: return "magnifyingglass"
        }
    }
}

// MARK: - Hintergrund

enum ReaderBackground: String, CaseIterable, Identifiable {
    case system
    case light
    case sepia
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L10n.t("System")
        case .light: return L10n.t("Hell")
        case .sepia: return L10n.t("Papier")
        case .dark: return L10n.t("Dunkel")
        }
    }

    var color: NSColor {
        switch self {
        case .system: return .underPageBackgroundColor
        case .light: return NSColor(calibratedWhite: 0.86, alpha: 1)
        case .sepia: return NSColor(calibratedRed: 0.91, green: 0.87, blue: 0.78, alpha: 1)
        case .dark: return NSColor(calibratedWhite: 0.12, alpha: 1)
        }
    }
}

// MARK: - Seitenleiste

enum SidebarTab: String, CaseIterable, Identifiable {
    case pages
    case contents

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pages: return L10n.t("Seiten")
        case .contents: return L10n.t("Inhalt")
        }
    }
}

// MARK: - Inhaltsverzeichnis

struct OutlineRow: Identifiable, Hashable {
    let id: String
    let title: String
    let pageIndex: Int?
    let depth: Int

    static func rows(from document: PDFDocument) -> [OutlineRow] {
        guard let root = document.outlineRoot else { return [] }
        var rows: [OutlineRow] = []

        func walk(_ node: PDFOutline, depth: Int, path: String) {
            for childIndex in 0..<node.numberOfChildren {
                guard let child = node.child(at: childIndex) else { continue }
                let childPath = path.isEmpty ? "\(childIndex)" : "\(path).\(childIndex)"
                let title = child.label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                var pageIndex: Int?
                let destination = child.destination ?? (child.action as? PDFActionGoTo)?.destination
                if let page = destination?.page {
                    let index = document.index(for: page)
                    pageIndex = index == NSNotFound ? nil : index
                }

                if !title.isEmpty {
                    rows.append(OutlineRow(id: childPath, title: title, pageIndex: pageIndex, depth: depth))
                }
                walk(child, depth: depth + 1, path: childPath)
            }
        }

        walk(root, depth: 0, path: "")
        return rows
    }
}

// MARK: - Hinweise

struct ReaderAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

struct PasswordRequest: Identifiable {
    let id = UUID()
    let document: PDFDocument
    let url: URL
    let title: String
}

// MARK: - Einstellungen

enum PreferenceKey {
    static let layout = "reader.layout"
    static let zoomMode = "reader.zoomMode"
    static let sidebarVisible = "reader.sidebarVisible"
    static let background = "reader.background"
    static let rememberWindowFrame = "window.rememberFrame"
    static let windowFrame = "window.frame"
}

// MARK: - Hilfstypen

/// Wrapper für Werte, die zwischen Threads wandern, deren Typ aber nicht
/// als `Sendable` markiert ist (z. B. PDFKit-Objekte).
struct UncheckedSendable<Value>: @unchecked Sendable {
    let value: Value

    init(_ value: Value) {
        self.value = value
    }
}
