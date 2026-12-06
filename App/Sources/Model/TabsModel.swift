import AppKit
import Combine
import PdfDodoCore

/// Die Tabs des Lesefensters. Jeder Tab ist ein eigenes `ReaderModel` mit eigener PDF-Ansicht, also mit eigener Seite,
/// eigenem Zoom, Layout, Verlauf und eigener Suche. Hintergrund, Seitenleiste und Lesemodus gelten für das Fenster und
/// wandern beim Wechsel mit.
@MainActor
final class TabsModel: ObservableObject {
    @Published private var order: TabList<UUID>
    private var models: [UUID: ReaderModel]
    private var forwarding: AnyCancellable?
    private var keyMonitor: Any?

    init() {
        let first = ReaderModel()
        order = TabList(first.id)
        models = [first.id: first]
        connect(first)
        observeSelected()
        installKeyMonitor()
    }

    var tabs: [ReaderModel] { order.ids.compactMap { models[$0] } }

    var selected: ReaderModel { models[order.selected]! }

    var count: Int { order.count }

    /// Solange ein Blatt oder Hinweis am aktuellen Tab hängt, wird nicht per Befehl gewechselt.
    var canSwitch: Bool {
        count > 1 && selected.passwordRequest == nil && !selected.isGoToPageVisible && selected.alert == nil
    }

    // MARK: - Öffnen

    /// Alle Wege zum Öffnen (Menü, Finder, Ziehen, Liste „Zuletzt geöffnet“) laufen hier durch: Ein schon offenes PDF
    /// wird nur ausgewählt, ein leerer Tab wird benutzt, sonst entsteht ein neuer.
    func open(_ urls: [URL]) {
        for url in urls {
            open(url)
        }
    }

    private func open(_ url: URL) {
        guard url.isFileURL else { return }
        let standardized = url.standardizedFileURL

        if let existing = tabs.first(where: { $0.representedURL == standardized }) {
            select(existing.id)
            return
        }
        if selected.isEmpty {
            selected.open(standardized)
            return
        }

        let previous = selected
        let model = ReaderModel()
        connect(model)
        models[model.id] = model
        order.append(model.id)
        handOver(from: previous)
        model.open(standardized)
    }

    // MARK: - Wechseln und Schließen

    func select(_ id: UUID) {
        guard id != order.selected, models[id] != nil else { return }
        let previous = selected
        order.select(id)
        handOver(from: previous)
    }

    func selectNext() {
        guard canSwitch else { return }
        let previous = selected
        order.selectNext()
        handOver(from: previous)
    }

    func selectPrevious() {
        guard canSwitch else { return }
        let previous = selected
        order.selectPrevious()
        handOver(from: previous)
    }

    func close(_ id: UUID) {
        let previous = selected
        guard order.close(id) else { return }
        models.removeValue(forKey: id)?.discard()
        if previous.id == id {
            handOver(from: previous)
        }
    }

    func closeOthers(keeping id: UUID) {
        select(id)
        for other in order.ids where other != id {
            close(other)
        }
    }

    /// ⌘W bei mehreren Tabs: schließt den Tab, wenn das Lesefenster vorn ist, sonst das vordere Fenster
    /// (Hilfe, Lizenzen, Einstellungen).
    func closeFrontmost() {
        guard let key = NSApp.keyWindow else { return }
        if key === WindowRegistry.shared.mainWindow {
            close(order.selected)
        } else {
            key.performClose(nil)
        }
    }

    // MARK: - Tastatur

    /// ⌘W, ⌃⇥ und ⌃⇧⇥ nimmt die App selbst entgegen, noch vor den Menüs: SwiftUI zieht Menüpunkte und ihre Kürzel
    /// nicht verlässlich nach, sobald sich die Zahl der Tabs ändert – ⌘W täte dann bei mehreren Tabs nichts.
    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            var handled = false
            MainActor.assumeIsolated {
                handled = self?.handleKey(event) ?? false
            }
            return handled ? nil : event
        }
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        guard count > 1, let window = WindowRegistry.shared.mainWindow, event.window === window else { return false }
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        if flags == .command, event.charactersIgnoringModifiers?.lowercased() == "w" {
            close(order.selected)
            return true
        }
        // Tabulatortaste (48); mit Umschalttaste liefert sie ein anderes Zeichen, deshalb der Tastencode.
        if event.keyCode == 48, flags == .control {
            selectNext()
            return true
        }
        if event.keyCode == 48, flags == [.control, .shift] {
            selectPrevious()
            return true
        }
        return false
    }

    // MARK: - Intern

    private func connect(_ model: ReaderModel) {
        model.onOpenRequest = { [weak self] urls in
            self?.open(urls)
        }
        // Lässt sich eine Datei in einem eigens angelegten Tab nicht öffnen, verschwindet der Tab wieder.
        model.onOpenFailed = { [weak self] failed, alert in
            guard let self, self.count > 1 else { return false }
            self.close(failed.id)
            self.selected.alert = alert
            return true
        }
        model.onPasswordCancelled = { [weak self] cancelled in
            self?.close(cancelled.id)
        }
    }

    private func handOver(from previous: ReaderModel) {
        let current = selected
        if current !== previous {
            current.adoptWindowSettings(from: previous)
            current.reloadRecents()
            previous.isDropTargeted = false
        }
        observeSelected()
        objectWillChange.send()
    }

    /// Menüs und Fenster beobachten nur dieses Objekt; Änderungen des ausgewählten Tabs werden weitergereicht.
    private func observeSelected() {
        forwarding = selected.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }
}
