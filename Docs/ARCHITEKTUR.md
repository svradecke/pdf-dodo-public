# pdf-dodo – Aufbau und Entscheidungen

## Bausteine

| Ort | Inhalt |
|---|---|
| `Sources/PdfDodoCore/PageLayout.swift` | Seitenlayout (Einzel, Doppel, Doppel mit Titelblatt): welche Seiten gehören zu einer Ansicht |
| `Sources/PdfDodoCore/ZoomMath.swift` | Rechenhilfen für den Zoom (Breite einpassen, Begrenzung, Prozentanzeige) |
| `Sources/PdfDodoCore/RecentDocuments.swift` | Liste „Zuletzt geöffnet“ in den Benutzereinstellungen |
| `Sources/PdfDodoCore/ReadingPositionStore.swift` | Letzte Seite je Dokument |
| `Sources/PdfDodoCore/TabList.swift` | Reihenfolge und Auswahl der Tabs (Schließen, Weiterschalten) |
| `Sources/PdfDodoCore/FormLock.swift` | Formularfelder schreibgeschützt setzen (nur im Speicher) |
| `App/Sources/App/` | Einstiegspunkt (`PdfDodoApp`), Menübefehle, `AppDelegate`, `WindowRegistry` (Fenstergröße merken) |
| `App/Sources/Model/ReaderModel.swift` | Zustand eines Tabs: Dokument, Darstellung, Navigation, Suche |
| `App/Sources/Model/TabsModel.swift` | Die Tabs: Öffnen, Wechseln, Schließen, Tastenkürzel |
| `App/Sources/Views/TabBar.swift` | Tab-Leiste |
| `App/Sources/PDF/PDFViewAdapter.swift` | Anbindung von PDFKit (`PDFView`): Layout, Zoom, Tasten, Hintergrund |
| `App/Sources/Views/` | Fenster, Bedienleiste, Seitenleiste, Lesemodus, Suche, Hilfe, Lizenzen, Einstellungen |
| `App/Sources/Support/Updater.swift` | Updater (Sparkle): Menüpunkt, Abschnitt in den Einstellungen |
| `App/Sources/Support/AppInfo.swift` | Name, Version, Build, Copyright, „Über pdf-dodo“ |
| `App/Sources/Support/L10n.swift` | Texte: `L("de", "en")` für neue, `Localizable.strings` für ältere |
| `Scripts/` | Build-Nummer, Icon, Installation, Test-PDF |

Das Swift-Paket `PdfDodoKit` (Bibliothek `PdfDodoCore`) enthält alles ohne Oberfläche und wird mit `swift test`
geprüft. Die App (XcodeGen, `project.yml`) bindet es ein. Die Darstellung übernimmt PDFKit; PDFKit und AppKit sind
Systembausteine, keine fremden Pakete.

## Entscheidungen

- **Nur Lesen.** Kein Speichern, keine Annotationen, kein eigener Export. Das Kontextmenü bietet nur Kopieren
  und Alles auswählen. pdf-dodo schreibt selbst nie in ein Dokument.
- **Drucken** (bis 1.2.3 bewusst nicht vorhanden). `ReaderModel.printDocument` nutzt den
  Druckauftrag von PDFKit (`PDFDocument.printOperation`, auf Papiergröße verkleinern, automatisch drehen) als Blatt am
  Lesefenster. `allowsPrinting` wird beachtet; eine Abfrage des Berechtigungs-Kennworts gibt es bewusst nicht. Der Druckdialog ist der von macOS; sein Menü „PDF“ kann auch eine neue
  Datei sichern – eine vorhandene Datei ersetzt macOS dabei nur nach Rückfrage.
- **Formularfelder nur lesbar (Dezember 2026).** PDFKit ließ Formularfelder ausfüllen; die Eingaben gingen beim Schließen
  ohne Warnung verloren, denn pdf-dodo speichert nie. `FormLock` setzt die Felder der sichtbaren Seiten vor dem
  Anzeigen auf „nur lesen“ (`PDFViewAdapter`: beim Laden, Blättern, Layoutwechsel). Nur Seiten, die gezeigt werden –
  das Sperren aller Seiten beim Öffnen kostete bei dicken PDFs Zeit. Ausnahme von der Regel „Logik ohne PDFKit“:
  `FormLock` braucht PDFKit, damit es testbar im Paket liegt.
- **Gespeicherte Listen lesen jeden Eintrag einzeln.** „Zuletzt geöffnet“ und Lesepositionen sind JSON in den
  Benutzereinstellungen. Ein unlesbarer Eintrag ließ früher die ganze Liste verschwinden, und das nächste Speichern
  überschrieb sie. Jetzt fällt nur dieser Eintrag weg; fehlende Felder bekommen Vorgaben (`init(from:)`).
- **Installationsskript bricht bei Build-Fehlern ab.** `install.sh` zählt den Rückgabewert von `xcodebuild` und kopiert die
  neue App erst neben die alte, dann wird getauscht.
- **Eine Logikschicht ohne PDFKit.** Welche Seiten zusammengehören und wie weitergeblättert wird, liegt in
  `PdfDodoCore` und ist ohne PDFKit getestet. Bis 1.1 war das ein Framework-Ziel des Xcode-Projekts; seit 1.2 ist es
  ein Swift-Paket (`swift test`).
- **Keine App-Sandbox.** Beliebige Dateien lassen sich ohne Security-Scoped-Bookmarks öffnen; die App wird direkt
  vertrieben, nicht über den Mac App Store.
- **Lokale Signatur im Projekt.** Im Projekt bleibt die lokale Signatur (`-`), damit jeder Build ohne Zertifikat läuft. Die App braucht
  keine Berechtigungen (Entitlements).
- **Nur Apple Silicon.** `ARCHS: arm64`, macOS 14 oder neuer (bis 1.1: macOS 15). Intel-Macs werden nicht unterstützt
  und nicht getestet.
- **Aktualisierung über Sparkle, abschaltbar durch Weglassen der Adresse.** Sparkle 2 ist das einzige fremde Paket und
  nur am App-Ziel eingebunden, nicht in `PdfDodoCore`; die Tests bleiben frei davon. `Updater.swift` startet den
  Updater nur, wenn die Info.plist `SUFeedURL` und `SUPublicEDKey` trägt. Ob regelmäßig gesucht wird, fragt Sparkle
  beim zweiten Start; ein Systemprofil wird nicht gesendet. **Der Updater startet erst im `onAppear` des
  Hauptfensters** (`UpdaterModel.start()`, `startingUpdater: false`): Käme Sparkles Nachfrage vor dem Hauptfenster,
  öffnete SwiftUI es nicht mehr, und mit dem Schließen der Nachfrage endete die App.
  Der öffentliche Schlüssel zur Prüfung der Updates steht in `project.yml`; der private liegt nicht im Projekt.
- **Kostenlos und Open Source.** Kein Preis, keine Registrierung, keine E-Mail-Abfrage, kein Spenden-Knopf, keine
  Nutzungsstatistik, keine Werbung. Der Quelltext steht unter der MIT-Lizenz (`LICENSE`, fremde Software in
  `THIRD-PARTY-NOTICES.md`); Nutzung, Änderung und Weitergabe sind nach dieser Lizenz erlaubt. Die Nutzungsbedingungen
  stehen auf der Website, die App verweist darauf (Über pdf-dodo, Einstellungen, Hilfe). Einen Zustimmungsdialog gibt es
  bewusst nicht.
- **Lizenzen Dritter liegen der App bei.** Sparkle und seine Bausteine verlangen, dass ihr Lizenztext mitgeliefert wird:
  `App/Resources/Lizenz-Sparkle.txt`, angezeigt unter Hilfe ▸ Lizenzen (`LicensesView`).
- **Keine Telemetrie.** Netzwerkverkehr entsteht nur beim Abruf der Versionsliste und der Updates.
- **Zwei Sprachen.** Neue Texte stehen über `L("deutsch", "english")` im Code; ältere liegen in
  `Localizable.strings` (de/en) und werden über `Text("…")`/`L10n.t` aufgelöst. `L` folgt derselben Sprache
  (`Bundle.main.preferredLocalizations`). Eine vollständige Umstellung der älteren Texte auf `L` steht noch aus.
- **Fensterwiederherstellung abgeschaltet.** `restorationBehavior` der Szenen gibt es erst ab macOS 15, die App läuft ab
  14. Deshalb steht `NSQuitAlwaysKeepsWindows = false` in den Vorgaben (`AppDelegate`), damit Hilfe und Lizenzen nach
  einem Neustart nicht wieder aufgehen. Größe und Position des Lesefensters merkt `WindowRegistry` selbst.
- **Textfelder:** Beim Start ist kein Textfeld aktiv (die Suche öffnet erst mit ⌘F). Kommt ein anderes Fenster mit
  Titelleiste nach vorn (Update-Nachfrage, Hilfe, Einstellungen), gibt das Lesefenster die Eingabe im Textfeld ab
  (`AppDelegate`): sonst bliebe das Vorschlagsfenster von macOS leer über dem neuen Fenster stehen. Fenster ohne Titelleiste zählen nicht – das Vorschlagsfenster ist selbst eines.
- **Bundle-ID `de.vanradecke.pdf-dodo`** (seit 1.2; bis 1.1 `de.vanradecke.pdfdodo`). Gemerkte Einstellungen der früheren, nur lokal gebauten Fassungen werden nicht übernommen.
- **Startfenster erst nach einer kurzen Frist (1.2.1).** Startet die App per Doppelklick auf ein PDF, trifft der
  Öffnen-Auftrag erst nach dem Fenster ein; die Willkommensseite blitzte kurz auf. `ReaderModel.suppressWelcome`
  hält sie in den ersten 450 ms zurück und, solange ein beim Start angeforderter PDF lädt; ein Start ohne PDF zeigt sie
  mit kurzem Einblenden. Geprüft mit `--snapshot … --delay`.
- **Fenster unsichtbar, bis es fertig ist (1.2.2).** Auch das leere Fenster selbst blitzte beim Start auf, und zwar
  an der Standardstelle, bevor die gemerkte Größe und Position gesetzt wurden. `WindowConfigurator` setzt
  `alphaValue = 0`, sobald die Ansicht im Fenster hängt (`WindowAttachView.viewDidMoveToWindow`), und blendet es ein,
  wenn der Rahmen gesetzt ist und der Inhalt feststeht (PDF da oder Startfrist vorbei). Rückfall: nach 2,5 s in
  jedem Fall sichtbar. Die Debug-Fassung schreibt dazu bei `--snapshot` den Alpha-Wert des Fensters auf stderr.
- **Icon aus der gemeinsamen Vorlage (DodoMarke 1.0).** Alle Dodo-Apps zeichnen denselben Dodo; er steht in
  `Scripts/DodoMarke.swift` (Kopie aus dem Repo `dodo-marke`, nie hier ändern). Je App ändern sich nur Palette und Zeichen
  im Feld unten rechts. pdf-dodo: Rot (`FB7185` → `E11D48` → `881337`) und eine
  PDF-Seite mit Eselsohr, vier Zeilen. Das Icon der Fassung 1.2.2 war noch der frühere eigene Dodo in Petrol.
- **Tabs in einem Fenster (1.4), nicht die Fenster-Tabs von macOS.** Native Tabs hießen ein Fenster je Dokument
  (`WindowGroup`) – mit Fenstern, die erst erscheinen und dann einsortiert werden, also genau dem Aufblitzen, das 1.2.1
  und 1.2.2 beseitigt haben. Stattdessen hält `TabsModel` je Tab ein `ReaderModel` samt eigener PDF-Ansicht; die
  Ansicht wird mit `.id(model.id)` getauscht. Alle Wege zum Öffnen laufen durch `TabsModel.open`. Ein Tab, dessen Datei
  sich nicht öffnen lässt oder dessen Passwortabfrage abgebrochen wird, verschwindet wieder. Verzichtet ist auf
  Herausziehen, Umsortieren und Wiederherstellen der Tabs.
- **⌘W und ⌃⇥ nimmt `TabsModel` selbst entgegen** (Tastaturabfrage vor den Menüs). SwiftUI zieht Menüpunkte und Kürzel
  nicht verlässlich nach, wenn sich die Zahl der Tabs ändert; im Test tat ⌘W bei drei Tabs nichts. Mit nur einem Tab
  bleibt ⌘W das „Schließen“ des Systems.
- **Oberfläche ohne Bildschirmzugriff prüfen:** Die Debug-Fassung schreibt mit `--snapshot` ein Bild des Fensterinhalts
  (`#if DEBUG` im `AppDelegate`). PDFKit lässt sich so nicht abbilden; die Seite bleibt auf dem Bild weiß.
