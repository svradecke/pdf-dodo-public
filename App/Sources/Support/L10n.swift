import Foundation
import PdfDodoCore

/// Neue Oberflächentexte: deutsch, wenn die App auf Deutsch läuft, sonst englisch. Folgt derselben Sprache wie die
/// Strings-Dateien (`Bundle.main.preferredLocalizations`). Ältere Texte stehen noch in `Localizable.strings`.
let isGerman = (Bundle.main.preferredLocalizations.first ?? "de").hasPrefix("de")
func L(_ de: String, _ en: String) -> String { isGerman ? de : en }

enum L10n {
    static func t(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    static func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), arguments: args)
    }
}

extension PageLayout {
    var localizedTitle: String {
        switch self {
        case .single:
            return L10n.t("Einzelseite")
        case .double:
            return L10n.t("Doppelseite")
        case .doubleWithCover:
            return L10n.t("Doppelseite mit Titelblatt")
        }
    }

    func localizedPositionDescription(pageIndex: Int, pageCount: Int) -> String {
        guard pageCount > 0 else { return L10n.t("Keine Seiten") }
        let pages = spread(containing: pageIndex, pageCount: pageCount)
        guard let first = pages.first else { return L10n.t("Keine Seiten") }
        if pages.count > 1, let last = pages.last {
            return L10n.f("Seiten %d–%d von %d", first + 1, last + 1, pageCount)
        }
        return L10n.f("Seite %d von %d", first + 1, pageCount)
    }
}
