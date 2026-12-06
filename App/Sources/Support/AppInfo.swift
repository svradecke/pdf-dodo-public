import AppKit

/// Name, Version und Hinweise zur Weitergabe. Version, Build und Copyright stehen unten im Startfenster,
/// in den Einstellungen, in der Hilfe und unter „Über pdf-dodo“.
enum AppInfo {
    static let name = "pdf-dodo"
    static var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–" }
    static var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–" }
    static var copyright: String { Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String ?? "" }
    /// „pdf-dodo 1.2 (Build 16) · © 2026 …“
    static var line: String { "\(name) \(version) (Build \(build)) · \(copyright)" }

    /// Quelltext (Open Source, MIT).
    static let sourceURL = URL(string: "https://github.com/svradecke/pdf-dodo-public")!

    /// Seite mit Download, Hilfe, Datenschutz und Nutzungsbedingungen.
    static var website: URL { URL(string: L("https://fu-sion.info/pdf-dodo/", "https://fu-sion.info/pdf-dodo/en/"))! }

    /// „Über pdf-dodo“: das übliche Fenster, ergänzt um den Hinweis, dass das Programm kostenlos ist.
    @MainActor static func showAbout() {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: style,
        ]
        let credits = NSMutableAttributedString(
            string: L("Kostenlose Software. pdf-dodo ist Open Source unter der MIT-Lizenz; Nutzung, Änderung und Weitergabe sind nach dieser Lizenz erlaubt. Nutzungsbedingungen:\n",
                      "Free software, provided at no charge. pdf-dodo is open source under the MIT License; use, modification and redistribution are permitted under that license. Terms of use:\n"), attributes: base)
        var link = base
        link[.link] = website
        credits.append(NSAttributedString(string: website.absoluteString.replacingOccurrences(of: "https://", with: ""),
                                          attributes: link))
        credits.append(NSAttributedString(string: L("\nQuelltext auf GitHub: ", "\nSource code on GitHub: "), attributes: base))
        var sourceLink = base
        sourceLink[.link] = sourceURL
        credits.append(NSAttributedString(string: "github.com/svradecke/pdf-dodo-public", attributes: sourceLink))
        credits.append(NSAttributedString(
            string: L("\nLizenzen enthaltener Software: Menü „Hilfe“ ▸ „Lizenzen“.",
                      "\nLicenses of included software: menu “Help” ▸ “Licenses”."), attributes: base))
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate(ignoringOtherApps: true)
    }
}
