import AppKit
import SwiftUI

struct HelpView: View {
    private let shortcuts: [(LocalizedStringKey, String)] = [
        ("PDF öffnen", "⌘O"),
        (LocalizedStringKey(L("Drucken", "Print")), "⌘P"),
        (LocalizedStringKey(L("Tab schließen", "Close Tab")), "⌘W"),
        (LocalizedStringKey(L("Nächster / vorheriger Tab", "Next / previous tab")), "⌃⇥ / ⌃⇧⇥"),
        ("Einstellungen", "⌘,"),
        ("pdf-dodo Hilfe", "⌘?"),
        ("Suchen", "⌘F"),
        ("Nächster / vorheriger Treffer", "⌘G / ⇧⌘G"),
        ("Nächste / vorherige Seite", L10n.t("→ / ←, Leertaste")),
        ("Erste / letzte Seite", L10n.t("Pos1 / Ende")),
        ("Gehe zu Seite", "⌥⌘G"),
        ("Zurück / vorwärts", "⌥⌘← / ⌥⌘→"),
        ("Einzelseite / Doppelseite / Buch", "⌘1 / ⌘2 / ⌘3"),
        ("Seite / Breite einpassen", "⌘9 / ⌥⌘9"),
        ("Originalgröße", "⌘0"),
        ("Vergrößern / verkleinern", "⌘+ / ⌘−"),
        ("Seitenleiste", "⌘⌥S"),
        ("Lesemodus", "⇧⌘R"),
        ("Lesemodus/Suche verlassen", "Esc"),
        ("Vollbild", "⌃⌘F"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header

                section("Dateien öffnen", systemImage: "folder", lines: [
                    "PDF per ⌘O, über „Öffnen mit“ im Finder oder per Drag & Drop ins Fenster öffnen.",
                    "Die zuletzt geöffneten Dateien stehen im Menü „Ablage → Zuletzt geöffnet“ und auf dem Startfenster.",
                ])

                textSection(
                    L("Tabs", "Tabs"), systemImage: "rectangle.on.rectangle",
                    L("""
                      Jedes weitere PDF öffnet sich in einem eigenen Tab – mit ⌘O (auch mehrere auf einmal), aus dem \
                      Finder, durch Ziehen ins Fenster, aus „Zuletzt geöffnet“ oder mit dem Plus in der Tab-Leiste. Ein \
                      schon offenes PDF wird nur ausgewählt. Die Leiste erscheint ab zwei Tabs.

                      ⌃⇥ und ⌃⇧⇥ wechseln den Tab, ⌘W oder das Kreuz schließen ihn; beim letzten Dokument schließt ⌘W \
                      das Fenster. Seite, Zoom, Layout und Suche gelten je Tab; Hintergrund, Seitenleiste und Lesemodus \
                      für das ganze Fenster. Im Lesemodus ist die Leiste ausgeblendet. Beim Beenden werden die Tabs \
                      nicht aufbewahrt.
                      """,
                      """
                      Every further PDF opens in its own tab – with ⌘O (several at once, too), from the Finder, by \
                      dragging it into the window, from “Open Recent” or with the plus button in the tab bar. A PDF \
                      that is already open is just selected. The bar appears from two tabs on.

                      ⌃⇥ and ⌃⇧⇥ switch tabs, ⌘W or the cross closes one; with the last document ⌘W closes the \
                      window. Page, zoom, layout and search are per tab; background, sidebar and Reading Mode apply to \
                      the whole window. In Reading Mode the bar is hidden. Tabs are not kept when you quit.
                      """))

                section("Seiten", systemImage: "rectangle.portrait", lines: [
                    "Einzelseite, Doppelseite oder Buch-Layout mit einzelnem Titelblatt.",
                    "Umschalten über die Leiste oder mit ⌘1, ⌘2 und ⌘3.",
                    "Die Seitenleiste zeigt Miniaturen und das Inhaltsverzeichnis; die letzte Seite wird pro Dokument gemerkt.",
                ])

                section("Navigieren", systemImage: "arrow.left.and.right", lines: [
                    "Pfeiltasten, Leertaste, Bild↑/↓ und Pos1/Ende blättern durch das Dokument.",
                    "„Gehe zu Seite …“ (⌥⌘G) springt direkt; ⌥⌘← und ⌥⌘→ gehen im Verlauf zurück und vorwärts.",
                ])

                section("Zoomen", systemImage: "plus.magnifyingglass", lines: [
                    "Seite einpassen (⌘9), Breite einpassen (⌥⌘9) oder Originalgröße (⌘0).",
                    "Mit ⌘+ und ⌘− oder einer Pinch-Geste frei zoomen.",
                ])

                section("Suchen", systemImage: "magnifyingglass", lines: [
                    "⌘F öffnet die Suche; alle Treffer werden markiert.",
                    "⌘G und ⇧⌘G springen zum nächsten oder vorherigen Treffer.",
                ])

                section("Lesemodus", systemImage: "book", lines: [
                    "⇧⌘R blendet Bedienleiste und Seitenleiste aus.",
                    "Esc beendet den Lesemodus; unten bleiben Seitenzahl und Fortschritt sichtbar.",
                ])

                section("Einstellungen", systemImage: "gearshape", lines: [
                    "⌘, öffnet die Einstellungen.",
                    "Dort lassen sich Hintergrund, Seitenlayout, Seitenleiste und Fenstergröße einstellen.",
                ])

                textSection(
                    L("Drucken", "Printing"), systemImage: "printer",
                    L("""
                      ⌘P oder „Ablage ▸ Drucken …“ öffnet den Druckdialog von macOS mit Vorschau. Dort wählst du \
                      Drucker, Seitenbereich, Papierformat, Ausrichtung und Skalierung. Große Seiten werden auf das \
                      Papier verkleinert. Erlaubt ein geschütztes PDF den Druck nicht, sagt pdf-dodo das.
                      """,
                      """
                      ⌘P or “File ▸ Print…” opens the macOS print dialog with a preview. There you choose printer, \
                      page range, paper size, orientation and scaling. Large pages are scaled down to fit the paper. \
                      If a protected PDF does not allow printing, pdf-dodo tells you.
                      """))

                section("Nur Lesen", systemImage: "lock.doc", lines: [
                    "pdf-dodo speichert keine Änderungen, setzt keine Notizen und lädt nichts hoch.",
                    "Text lässt sich auswählen und kopieren.",
                ])

                shortcutsSection

                if UpdaterModel.isConfigured {
                    textSection(
                        L("Updates", "Updates"), systemImage: "arrow.triangle.2.circlepath",
                        L("""
                          Im Menü „pdf-dodo“ sucht „Nach Updates suchen …“ nach einer neueren Version. Ob pdf-dodo das \
                          regelmäßig selbst tut, fragt es beim zweiten Start; dort lässt sich auch wählen, dass Updates \
                          von selbst geladen und installiert werden. Die regelmäßige Suche schaltest du in den \
                          Einstellungen (⌘,) unter „Aktualisierung“ ein und aus.

                          Dabei wird nur die Versionsliste des Herstellers abgerufen; über dich, deinen Mac oder deine \
                          Dateien wird nichts gesendet. Jedes Update wird vor der Installation auf seine Signatur \
                          geprüft. Schlägt die Suche fehl: Internetverbindung prüfen und später erneut versuchen – die \
                          aktuelle Version gibt es auch auf der Website.
                          """,
                          """
                          In the “pdf-dodo” menu, “Check for Updates…” looks for a newer version. Whether pdf-dodo does \
                          this regularly by itself is asked on the second launch; there you can also choose to have \
                          updates downloaded and installed automatically. Turn the regular check on and off in \
                          Settings (⌘,) under “Updates”.

                          Only the developer’s version list is fetched; nothing about you, your Mac or your files is \
                          sent. Every update’s signature is verified before it is installed. If the check fails: check \
                          your internet connection and try again later – the current version is also available on the \
                          website.
                          """))
                }

                textSection(
                    L("Voraussetzungen und Kontakt", "Requirements and contact"), systemImage: "info.circle",
                    L("""
                      pdf-dodo braucht einen Mac mit Apple-Chip (M1 oder neuer) und macOS 14 oder neuer. Auf Macs mit \
                      Intel-Prozessor läuft es nicht.

                      pdf-dodo ist kostenlos und Open Source unter der MIT-Lizenz; Nutzung, Änderung und Weitergabe sind nach dieser \
                      Lizenz erlaubt. Die Nutzungsbedingungen stehen auf fu-sion.info/pdf-dodo. Die \
                      Lizenzen der enthaltenen freien Software stehen im Menü „Hilfe“ unter „Lizenzen“. Quelltext auf GitHub: github.com/svradecke/pdf-dodo-public

                      Hilfe und Kontakt: fu-sion.info/pdf-dodo · info@fu-sion.info
                      """,
                      """
                      pdf-dodo needs a Mac with Apple silicon (M1 or later) and macOS 14 or later. It does not run on \
                      Macs with an Intel processor.

                      pdf-dodo is free of charge and open source under the MIT License; use, modification and redistribution are \
                      permitted under that license. The terms of use are at fu-sion.info/pdf-dodo/en. The licenses of \
                      the included free software are in the “Help” menu under “Licenses”. Source code on GitHub: github.com/svradecke/pdf-dodo-public

                      Help and contact: fu-sion.info/pdf-dodo/en · info@fu-sion.info
                      """))

                footer
            }
            .padding(36)
            .frame(maxWidth: 780, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: 680, minHeight: 560)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 18) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 76, height: 76)
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)

            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: AppInfo.name)
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                Text("Nur lesen. Nichts verändern.")
                    .foregroundStyle(.secondary)
                Text("Alles zum Lesen – und nichts darüber hinaus.")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func section(_ title: LocalizedStringKey, systemImage: String, lines: [LocalizedStringKey]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: systemImage)
                .font(.headline)

            VStack(alignment: .leading, spacing: 9) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Circle()
                            .fill(Color.accentColor.opacity(0.6))
                            .frame(width: 5, height: 5)
                        Text(line)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    /// Abschnitt mit einem Fließtext (neue Texte: deutsch und englisch über `L`).
    private func textSection(_ title: String, systemImage: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: systemImage)
                .font(.headline)

            Text(verbatim: text)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var shortcutsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Tastenkürzel", systemImage: "keyboard")
                .font(.headline)

            Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
                ForEach(Array(shortcuts.enumerated()), id: \.offset) { _, shortcut in
                    GridRow {
                        Text(shortcut.0)
                        Text(shortcut.1)
                            .font(.system(.caption, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 5))
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            HStack {
                Text(verbatim: AppInfo.copyright)
                Spacer()
                Text(verbatim: "Version \(AppInfo.version) · Build \(AppInfo.build)")
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
        }
    }
}
