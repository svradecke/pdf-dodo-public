import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        // Die frühere AppKit-Fensterablage wird durch die eigene ersetzt.
        UserDefaults.standard.removeObject(forKey: WindowRegistry.legacyFrameDefaultsKey)
        // Hilfe und Lizenzen sollen nach einem Neustart nicht wieder aufgehen. `restorationBehavior` der Szenen gibt es
        // erst ab macOS 15 (das Programm läuft ab 14); die Fensterwiederherstellung wird deshalb ganz abgeschaltet.
        // Größe und Position des Lesefensters merkt sich `WindowRegistry` selbst.
        UserDefaults.standard.register(defaults: ["NSQuitAlwaysKeepsWindows": false])

        // Textfelder und das Vorschlagsfenster von macOS (es hängt an einem aktiven Textfeld): Kommt ein anderes
        // Fenster des Programms mit Titelleiste nach vorn (Nachfrage des Updaters, Hilfe, Einstellungen), gibt das
        // Lesefenster die Eingabe ab. Sonst bliebe ein leeres Vorschlagsfenster über dem neuen Fenster stehen.
        // Fenster ohne Titelleiste zählen nicht: Das Vorschlagsfenster ist selbst eines. Beim Start ist ohnehin kein
        // Textfeld aktiv – die Suche öffnet erst auf Befehl (⌘F).
        NotificationCenter.default.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { note in
            guard let window = note.object as? NSWindow, window.styleMask.contains(.titled) else { return }
            MainActor.assumeIsolated {
                guard let main = WindowRegistry.shared.mainWindow, main !== window, main.firstResponder is NSText else { return }
                main.makeFirstResponder(nil)
            }
        }
    }

    #if DEBUG
    /// Nur in der Debug-Version, zum Prüfen der Oberfläche ohne Bildschirmzugriff:
    ///   pdf-dodo --snapshot bild.png [--file dokument.pdf] [--delay sekunden]
    /// öffnet auf Wunsch die PDFs (`--file` auch mehrfach), drückt mit `--keys` Tab-Kürzel, schreibt nach der Wartezeit (Vorgabe 2 s) ein Bild des Fensterinhalts und beendet sich.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let arguments = CommandLine.arguments
        guard let flag = arguments.firstIndex(of: "--snapshot"), arguments.indices.contains(flag + 1) else { return }
        let target = URL(fileURLWithPath: arguments[flag + 1])
        // `--file` darf mehrfach vorkommen; jede Datei bekommt ihren Tab.
        let files = arguments.indices.dropLast().filter { arguments[$0] == "--file" }
            .map { URL(fileURLWithPath: arguments[$0 + 1]) }
        OpenRequests.shared.enqueue(files)
        Task { @MainActor in
            var delay = 2.0
            if let flag = arguments.firstIndex(of: "--delay"), arguments.indices.contains(flag + 1), let value = Double(arguments[flag + 1]) {
                delay = value
            }
            try? await Task.sleep(for: .seconds(delay))
            if let window = NSApp.windows.first(where: { $0.styleMask.contains(.titled) && $0.title != "" }) {
                FileHandle.standardError.write(Data("Fenster-Alpha: \(window.alphaValue)\n".utf8))
            }
            // `--keys w,tab,backtab`: Tastenkürzel (⌘W, ⌃⇥, ⌃⇧⇥) nacheinander wie von der Tastatur schicken.
            if let flag = arguments.firstIndex(of: "--keys"), arguments.indices.contains(flag + 1),
               let window = WindowRegistry.shared.mainWindow {
                // Menükürzel wie „Schließen“ wirken nur im vordersten Fenster der aktiven App.
                NSApp.activate()
                window.makeKeyAndOrderFront(nil)
                try? await Task.sleep(for: .seconds(0.5))
                for key in arguments[flag + 1].split(separator: ",") {
                    let (characters, code, modifiers): (String, UInt16, NSEvent.ModifierFlags) =
                        key == "w" ? ("w", 13, .command) : ("\t", 48, key == "tab" ? .control : [.control, .shift])
                    if let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers,
                                                    timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                                    characters: characters, charactersIgnoringModifiers: characters,
                                                    isARepeat: false, keyCode: code) {
                        NSApp.sendEvent(event)
                    }
                    try? await Task.sleep(for: .seconds(0.7))
                    let line = "nach \(key): sichtbar=\(window.isVisible) Titel=\(window.title)\n"
                    FileHandle.standardError.write(Data(line.utf8))
                }
            }
            if let view = NSApp.windows.first(where: { $0.isVisible && $0.styleMask.contains(.titled) })?.contentView,
               let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: image)
                try? image.representation(using: .png, properties: [:])?.write(to: target)
            }
            NSApp.terminate(nil)
        }
    }
    #endif

    func application(_ application: NSApplication, open urls: [URL]) {
        OpenRequests.shared.enqueue(urls)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        WindowRegistry.shared.saveCurrentFrame()
        return .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        WindowRegistry.shared.saveCurrentFrame()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

/// Puffert Datei-Öffnen-Aufträge, die eintreffen, bevor die Oberfläche bereit ist.
final class OpenRequests {
    static let shared = OpenRequests()
    static let didChange = Notification.Name("de.vanradecke.pdf-dodo.openRequestsDidChange")

    private let lock = NSLock()
    private var pending: [URL] = []

    func enqueue(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        lock.lock()
        pending.append(contentsOf: urls)
        lock.unlock()
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: Self.didChange, object: nil)
        }
    }

    func drain() -> [URL] {
        lock.lock()
        defer { lock.unlock() }
        let urls = pending
        pending.removeAll()
        return urls
    }
}
