# pdf-dodo

Ein macOS-Lesegerät für PDFs. Öffnen, lesen, blättern, drucken – sonst nichts.
Keine Bearbeitung, keine Annotationen, keine Cloud, kein KI-Kram.

![Einzelseite](Docs/einzelseite.png)

## Was die App kann

- **PDF öffnen** per Menü (⌘O), über „Öffnen mit“ im Finder oder per Drag & Drop ins Fenster – auch mehrere auf einmal.
- **Tabs**: Jedes weitere PDF bekommt seinen Tab; ein schon offenes wird nur ausgewählt. Die Leiste erscheint ab zwei Tabs. ⌃⇥ / ⌃⇧⇥ wechseln, ⌘W oder das Kreuz schließen (beim letzten Dokument schließt ⌘W das Fenster). Seite, Zoom, Layout und Suche gelten je Tab, Hintergrund, Seitenleiste und Lesemodus für das Fenster.
- **Seitenansicht**: Einzelseite, Doppelseite oder Buch-Layout mit einzelnem Titelblatt (⌘1 / ⌘2 / ⌘3).
- **Zoom**: Seite einpassen, Breite einpassen, Originalgröße, frei vergrößern/verkleinern, Pinch-Geste. Die aktuelle Stufe steht im Bedienfeld.
- **Navigation**: Pfeiltasten, Leertaste, Bild↑/↓, Pos1/Ende, Klick auf Miniaturen, Inhaltsverzeichnis, „Gehe zu Seite …“ (⌥⌘G) und ein Verlauf mit Zurück/Vorwärts (⌥⌘← / ⌥⌘→).
- **Seitenleiste** mit Miniaturen aller Seiten und – falls vorhanden – dem Inhaltsverzeichnis des PDFs (⌘⌥S).
- **Suche** im Dokument (⌘F) mit Trefferzählung und farbiger Markierung aller Fundstellen (⌘G / ⇧⌘G).
- **Lesemodus** (⇧⌘R): Bedienleiste und Seitenleiste verschwinden, die Seite wird groß und mittig gezeigt, unten schwebt eine dezente Seitenanzeige mit Fortschrittsbalken. Esc beendet den Modus.
- **Hintergründe**: System, Hell, Papier (Sepia), Dunkel. Bei „Dunkel“ wird auch das Fenster dunkel.
- **Erinnert sich** an die letzte Seite pro Dokument, an die zuletzt geöffneten Dateien, an Layout, Zoomstufe, Hintergrund, Seitenleiste sowie an Fenstergröße und -position. In den Einstellungen (⌘,) lässt sich das Merken des Fensters abschalten und zurücksetzen.
- **Geschützte PDFs**: Passwortabfrage beim Öffnen.
- **Hilfe in der App**: Ein eigenes Hilfe-Fenster erklärt Lesen, Navigieren, Zoomen, Suche, Lesemodus und alle Tastenkürzel. Erreichbar über **Hilfe → pdf-dodo Hilfe** (⌘?) oder das Fragezeichen in der Bedienleiste.
- **Deutsch und Englisch**: Die Oberfläche und die Hilfe liegen in beiden Sprachen bei. Die Sprache folgt der App-Sprache in macOS (Systemeinstellungen → Allgemein → Sprache & Region → Programme).
- **Drucken** (⌘P): der Druckdialog von macOS mit Vorschau, Seitenbereich, Papierformat, Ausrichtung und Skalierung. Große Seiten werden auf das Papier verkleinert; verbietet ein geschütztes PDF den Druck, bleibt es bei einem Hinweis.
- **Nur Lesen**: Es gibt keinen Speichern-Befehl, keine Kommentar-, Markier- oder Formularwerkzeuge; Formularfelder werden angezeigt, lassen sich aber nicht ausfüllen. Das Kontextmenü bietet nur Kopieren und Alles auswählen. Prüfbericht zur Datensicherheit: `Docs/Reports/2026-12-Datensicherheit.md`.

![Doppelseite mit Titelblatt](Docs/doppelseite.png)

## Englische Oberfläche

Die englische Fassung nutzt dieselbe App, nur mit englischen Texten und Hilfe:

![Englische Oberfläche](Docs/einzelseite-en.png)

## Startfenster

Beim Start ohne Dokument zeigt die App die zuletzt geöffneten PDFs und nimmt Dateien per Drag & Drop an.

![Startfenster](Docs/start.png)

## Lesemodus

![Lesemodus](Docs/lesemodus.png)

## Suche

![Suche](Docs/suche.png)

## Hilfe

![Hilfe-Fenster](Docs/hilfe.png)

Die Hilfe öffnet sich über das Hilfe-Menü (⌘?) oder das Fragezeichen in der Bedienleiste. Auf einem englischen System erscheint sie auf Englisch:

![Hilfe auf Englisch](Docs/help-en.png)

## Einstellungen

Unter **pdf-dodo → Einstellungen …** (⌘,) lassen sich Hintergrund, Seitenlayout und Seitenleiste einstellen, das Merken von Fenstergröße/-position steuern, die Suche nach Updates einstellen und das Fenster zurücksetzen. Version, Build und Copyright stehen dort ebenfalls.

![Einstellungen](Docs/einstellungen.png)

## Systemvoraussetzungen

- Mac mit Apple-Chip (nur arm64; Intel-Macs werden nicht unterstützt)
- macOS 14 oder neuer
- Zum Bauen: Xcode 16 oder neuer (gebaut und geprüft mit Xcode 27.2) und [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Bauen und starten

```bash
xcodegen generate     # nach Änderungen an project.yml oder neuen Dateien
xcodebuild -project pdf-dodo.xcodeproj -scheme pdf-dodo -derivedDataPath .build/xcode build
```

Oder `pdf-dodo.xcodeproj` in Xcode öffnen, Schema **pdf-dodo** und „My Mac“ wählen, dann ⌘R. Beim ersten Start fragt
macOS nicht nach Sonderrechten – die App liest nur Dateien, die du ihr gibst.

Zum Ausprobieren liegt ein kleiner Testband bei: `Samples/Testdokument.pdf` (14 Seiten, durchsuchbar; erzeugt von
`Scripts/make-test-pdf.swift`).

Die **Buildnummer** zählt `Scripts/set-build-number.sh` bei jedem Build um eins hoch (Zähler `.build-number`, nicht im
Repository) und trägt sie in die gebaute `Info.plist` ein. Die Version steht in `project.yml`. Version, Build und
Copyright stehen unten im Startfenster, in den Einstellungen, in der Hilfe und unter „Über pdf-dodo“.

**Oberfläche prüfen:** Die Debug-Version schreibt mit `--snapshot` ein Bild ihres Fensters und beendet sich:
`.build/xcode/Build/Products/Debug/pdf-dodo.app/Contents/MacOS/pdf-dodo --snapshot bild.png [--file dokument.pdf] [--delay sekunden] [--keys tab,backtab,w]`
(`--file` darf mehrfach vorkommen).
(Die PDF-Seite selbst erscheint auf dem Bild weiß – PDFKit lässt sich so nicht abbilden.)

### Installieren

```bash
Scripts/install.sh                           # baut Release und installiert nach /Applications/pdf-dodo.app
Scripts/install.sh .build/dist/pdf-dodo.app  # installiert eine fertige App, z. B. die beglaubigte
```

### Weitergabe (Developer ID, Beglaubigung)

```bash
WEB_DIR="<lokale Kopie der Website>/pdf-dodo" Scripts/release.sh
```

Das Skript baut die Release-Version, kopiert sie nach `.build/dist/` (`DIST_DIR` überschreibbar), signiert dort von
innen nach außen mit „Developer ID Application“ (auch die Helfer in `Sparkle.framework`), lässt die App von Apple
beglaubigen, heftet den Beleg an, prüft mit `spctl` und legt `pdf-dodo-<Version>-<Build>.zip` ab. Zertifikat und
Notar-Profil `notary` liegen im Schlüsselbund, nicht im Projekt. `SKIP_NOTARIZE=1` signiert nur (zum Probieren).

### Kostenlose Abgabe und Lizenzen

pdf-dodo wird kostenlos abgegeben, ohne Registrierung, ohne Spenden-Knopf und ohne Nutzungsstatistik (Gründe in
`Docs/ARCHITEKTUR.md`). Der Hinweis steht unter „Über pdf-dodo“, in den Einstellungen, in der Hilfe und auf der
Website; dort stehen auch die Nutzungsbedingungen. Der Quelltext steht unter der MIT-Lizenz (`LICENSE`).

Die Lizenz von Sparkle verlangt, dass ihr Text der App beiliegt: `App/Resources/Lizenz-Sparkle.txt` ist die Datei
`LICENSE` aus dem Sparkle-Paket und erscheint unter Hilfe ▸ Lizenzen. Wechselt die Sparkle-Version, die Datei neu
kopieren: `cp .build/xcode/SourcePackages/checkouts/Sparkle/LICENSE App/Resources/Lizenz-Sparkle.txt`.

### GitHub-Release

Nach jeder Veröffentlichung, sobald alles committet und gepusht ist: `Scripts/github-release.sh` (Tag
`v<Version>-<Build>`, Release mit dem beglaubigten ZIP, Text aus dem deutschen Teil von `Docs/NEUERUNGEN.html`).

### Updates (Sparkle)

Für den Direktvertrieb ist der Updater [Sparkle](https://sparkle-project.org) eingebaut: Menü „pdf-dodo“ ▸ „Nach
Updates suchen …“ und in den Einstellungen (⌘,) der Abschnitt „Aktualisierung“. Die Versionsliste liegt unter
`https://fu-sion.info/pdf-dodo/updates/appcast.xml` (`SPARKLE_FEED_URL` in `project.yml`); diese Adresse steckt in jeder
ausgelieferten App und darf sich nicht mehr ändern. Ein Systemprofil wird nicht gesendet; ob regelmäßig gesucht wird,
fragt Sparkle beim zweiten Start. Der öffentliche Update-Schlüssel (`SPARKLE_PUBLIC_KEY`) steht in `project.yml`; der
private liegt nur im Schlüsselbund und gilt für alle Apps.

`Scripts/release.sh` legt das ZIP zusätzlich nach `.build/dist/updates/` und schreibt dort `appcast.xml`. Mit `WEB_DIR`
kopiert es die Update-Dateien in die lokale Kopie der Website und setzt auf den Seiten Download-Link und Version.
Das Skript lädt nichts hoch; Hochladen, Prüfen und Sichern der Website folgen danach (`CLAUDE.md`, „Website“).
Die Hinweise im Update-Fenster stehen in `Docs/NEUERUNGEN.html` (deutsch und englisch,
neueste oben); `generate_appcast` behält nur die drei neuesten Einträge.

Probelauf ohne Netz: `SKIP_NOTARIZE=1 DIST_DIR=/tmp/pdf-probe SPARKLE_FEED_URL=http://localhost:8765/appcast.xml
Scripts/release.sh`, den Ordner `updates/` mit `python3 -m http.server 8765` ausliefern und in der App nach Updates
suchen. Danach die `SU…`-Einträge aus den Einstellungen der App entfernen (`defaults read de.vanradecke.pdf-dodo`).

### Projekt neu erzeugen

Die `.xcodeproj` wird aus `project.yml` erzeugt (`xcodegen generate`) und ist im Repository.

### Tests

Die Logik ohne Oberfläche liegt im Swift-Paket `PdfDodoKit` (Bibliothek `PdfDodoCore`) und wird mit `swift test`
geprüft: Seitenlogik (Einzelseite/Doppelseite/Titelblatt), Zoom-Berechnung, zuletzt geöffnete Dokumente und
Lesepositionen, Tabs sowie die Fehlerfälle der Datensicherheit (beschädigte Einträge, Formularfelder, beschädigte und
verschlüsselte PDFs bleiben unverändert). Stand 03.12.2026: 40 Tests.

```bash
swift test
```

## Tastenkürzel

| Aktion | Kürzel |
| --- | --- |
| PDF öffnen | ⌘O |
| Drucken | ⌘P |
| Tab schließen | ⌘W |
| Nächster / vorheriger Tab | ⌃⇥ / ⌃⇧⇥ |
| Einstellungen | ⌘, |
| Hilfe | ⌘? |
| Suchen | ⌘F |
| Nächster / vorheriger Treffer | ⌘G / ⇧⌘G |
| Nächste / vorherige Seite | → / ←, Leertaste / ⇧Leertaste, Bild↓ / Bild↑ |
| Erste / letzte Seite | Pos1 / Ende (⌘↑ / ⌘↓) |
| Gehe zu Seite … | ⌥⌘G |
| Zurück / vorwärts (Verlauf) | ⌥⌘← / ⌥⌘→ |
| Einzelseite / Doppelseite / Buch | ⌘1 / ⌘2 / ⌘3 |
| Seite einpassen | ⌘9 |
| Breite einpassen | ⌥⌘9 |
| Originalgröße | ⌘0 |
| Vergrößern / verkleinern | ⌘+ / ⌘− |
| Seitenleiste ein-/ausblenden | ⌘⌥S |
| Lesemodus | ⇧⌘R |
| Lesemodus/Suche verlassen | Esc |
| Vollbild | ⌃⌘F |

## Aufbau

```
App/
  Sources/
    App/                 Einstiegspunkt, Menübefehle, Datei-Öffnen-Aufträge, Fensterablage
    Model/               ReaderModel (Zustand), Typen
    PDF/                 PDFKit-Anbindung: Ansicht, Zoom, Tasten
    Support/             Texte (L10n, L), Updater (Sparkle), AppInfo
    Views/               Fenster, Bedienleiste, Seitenleiste, Lesemodus, Hilfe, Lizenzen, Einstellungen
  Resources/             Icon, Strings (de/en), Lizenz-Sparkle.txt
Sources/PdfDodoCore/     Reine Logik ohne UI (Swift-Paket, testbar)
Tests/PdfDodoCoreTests/  Unit-Tests
Scripts/                 Build-Nummer, Icon, Installation, Weitergabe, GitHub-Release, Test-PDF
Docs/                    Screenshots, Aufbau (ARCHITEKTUR.md), Hinweise zur Version (NEUERUNGEN.html)
Samples/                 Testdokument
```

Die eigentliche Darstellung übernimmt **PDFKit** (`PDFView`). Darüber liegt eine dünne SwiftUI-Schicht für Bedienung, Seitenleiste, Suche und Lesemodus. Die Seitenlogik (welche Seiten gehören zusammen, wie blättert man weiter) liegt bewusst in `PdfDodoCore` und ist unabhängig von PDFKit getestet. Entscheidungen: `Docs/ARCHITEKTUR.md`.

## Bewusste Grenzen

- Ein Fenster mit Tabs. Keine Tabs zum Herausziehen oder Umsortieren, keine Wiederherstellung der Tabs nach dem Beenden, keine Lesezeichenverwaltung.
- Keine Bearbeitung: keine Notizen, Markierungen, Formulare, Seitenoperationen. Text lässt sich aber auswählen und kopieren.
- Die App läuft ohne App-Sandbox, damit beliebige Dateien ohne Security-Scoped-Bookmarks geöffnet werden können (Direktvertrieb, kein Mac App Store).
- Suche und Miniaturen laufen im Hintergrund; bei sehr großen PDFs kann die erste Suche einen Moment dauern.

## Lizenz

© 2026 Stephan van Radecke. pdf-dodo ist kostenlos und Open Source unter der MIT-Lizenz (siehe `LICENSE`);
Nutzung, Änderung und Weitergabe sind nach dieser Lizenz erlaubt. Fremde Software: `THIRD-PARTY-NOTICES.md`. Download, Hilfe, Datenschutz und
Nutzungsbedingungen: https://fu-sion.info/pdf-dodo/. Enthaltene freie Software (Sparkle): Hilfe ▸ Lizenzen.
Der Dodo ist ausgestorben, das Lesen nicht.
