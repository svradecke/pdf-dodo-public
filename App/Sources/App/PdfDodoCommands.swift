import SwiftUI
import PdfDodoCore

/// Menübefehle der App. Alles, was das Dokument verändert, gibt es hier nicht –
/// pdf-dodo liest nur.
struct PdfDodoCommands: Commands {
    @ObservedObject var tabs: TabsModel
    @Environment(\.openWindow) private var openWindow

    /// Alle Befehle wirken auf den ausgewählten Tab.
    private var model: ReaderModel { tabs.selected }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("PDF öffnen…") {
                model.showOpenPanel()
            }
            .keyboardShortcut("o", modifiers: .command)

            Menu("Zuletzt geöffnet") {
                if model.recents.isEmpty {
                    Button("Keine Dokumente") {}
                        .disabled(true)
                } else {
                    ForEach(model.recents) { recent in
                        Button(recent.title) {
                            tabs.open([recent.url])
                        }
                    }
                    Divider()
                    Button("Liste leeren") {
                        model.clearRecents()
                    }
                }
            }
            .disabled(model.recents.isEmpty)

            // Nur bei mehreren Tabs: Der Befehl steht vor „Schließen“ und übernimmt dann ⌘W.
            if tabs.count > 1 {
                Divider()
                Button(L("Tab schließen", "Close Tab")) { tabs.closeFrontmost() }
                    .keyboardShortcut("w", modifiers: .command)
            }
        }

        CommandGroup(after: .windowArrangement) {
            Button(L("Nächster Tab", "Show Next Tab")) { tabs.selectNext() }
                .keyboardShortcut(.tab, modifiers: .control)
                .disabled(tabs.count < 2)
            Button(L("Vorheriger Tab", "Show Previous Tab")) { tabs.selectPrevious() }
                .keyboardShortcut(.tab, modifiers: [.control, .shift])
                .disabled(tabs.count < 2)
        }

        CommandMenu("Darstellung") {
            Button("Einzelseite") { model.layout = .single }
                .keyboardShortcut("1", modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Doppelseite") { model.layout = .double }
                .keyboardShortcut("2", modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Doppelseite mit Titelblatt") { model.layout = .doubleWithCover }
                .keyboardShortcut("3", modifiers: .command)
                .disabled(!model.hasDocument)

            Divider()

            Button("Seite einpassen") { model.setZoomMode(.fitPage) }
                .keyboardShortcut("9", modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Breite einpassen") { model.setZoomMode(.fitWidth) }
                .keyboardShortcut("9", modifiers: [.command, .option])
                .disabled(!model.hasDocument)
            Button("Originalgröße") { model.setZoomMode(.actualSize) }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(!model.hasDocument)

            Divider()

            Button("Vergrößern") { model.zoomIn() }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Verkleinern") { model.zoomOut() }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(!model.hasDocument)

            Divider()

            Button("Seitenleiste ein-/ausblenden") { model.toggleSidebar() }
                .keyboardShortcut("s", modifiers: [.command, .option])
                .disabled(!model.hasDocument)

            Picker("Hintergrund", selection: Binding(get: { model.background }, set: { model.background = $0 })) {
                ForEach(ReaderBackground.allCases) { background in
                    Text(background.title).tag(background)
                }
            }

            Divider()

            Button("Lesemodus") { model.toggleReadingMode() }
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .disabled(!model.hasDocument)
        }

        CommandMenu("Seite") {
            Button("Nächste Seite") { model.goToNextPage() }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Vorherige Seite") { model.goToPreviousPage() }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Erste Seite") { model.goToFirstPage() }
                .keyboardShortcut(.upArrow, modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Letzte Seite") { model.goToLastPage() }
                .keyboardShortcut(.downArrow, modifiers: .command)
                .disabled(!model.hasDocument)

            Divider()

            Button("Gehe zu Seite…") {
                model.isGoToPageVisible = true
            }
            .keyboardShortcut("g", modifiers: [.command, .option])
            .disabled(!model.hasDocument)

            Divider()

            Button("Zurück") { model.goBack() }
                .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
                .disabled(!model.canGoBack)
            Button("Vorwärts") { model.goForward() }
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
                .disabled(!model.canGoForward)
        }

        // Drucken ja, Export nein: pdf-dodo ändert und speichert keine Dokumente.
        CommandGroup(replacing: .printItem) {
            Button(L("Drucken …", "Print…")) { model.printDocument() }
                .keyboardShortcut("p", modifiers: .command)
                .disabled(!model.hasDocument)
        }

        CommandGroup(replacing: .appInfo) {
            Button(L("Über pdf-dodo", "About pdf-dodo")) { AppInfo.showAbout() }
            UpdateMenuButton()
        }

        CommandGroup(replacing: .help) {
            Button("pdf-dodo Hilfe") {
                openWindow(id: "help")
            }
            .keyboardShortcut("?", modifiers: .command)
            Button(L("Lizenzen", "Licenses")) { openWindow(id: "licenses") }
        }

        CommandMenu("Lesen") {
            Button("Im Dokument suchen") { model.showSearch() }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(!model.hasDocument)
            Button("Nächster Treffer") { model.nextSearchResult() }
                .keyboardShortcut("g", modifiers: .command)
                .disabled(model.searchResults.isEmpty)
            Button("Vorheriger Treffer") { model.previousSearchResult() }
                .keyboardShortcut("g", modifiers: [.command, .shift])
                .disabled(model.searchResults.isEmpty)
        }
    }
}
