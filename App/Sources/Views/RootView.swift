import AppKit
import SwiftUI

/// Das Lesefenster: Tab-Leiste (ab zwei Tabs) und darunter der ausgewählte Tab.
struct RootView: View {
    @EnvironmentObject private var tabs: TabsModel

    var body: some View {
        let model = tabs.selected
        VStack(spacing: 0) {
            if tabs.count > 1 && !model.isReadingMode {
                TabBar()
                Divider()
            }
            DocumentView()
                .environmentObject(model)
                .id(model.id)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .background(WindowConfigurator(title: model.windowTitle, background: model.background,
                                       isReady: model.hasDocument || !model.suppressWelcome))
        .navigationTitle(model.windowTitle)
        .onAppear { consumeOpenRequests() }
        .onReceive(NotificationCenter.default.publisher(for: OpenRequests.didChange)) { _ in
            consumeOpenRequests()
        }
    }

    private func consumeOpenRequests() {
        tabs.open(OpenRequests.shared.drain())
    }
}

/// Inhalt eines Tabs: Willkommensseite oder Dokument, samt Hinweisen und Blättern.
struct DocumentView: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        ZStack {
            if model.hasDocument {
                ReaderView()
            } else if !model.suppressWelcome && model.passwordRequest == nil {
                WelcomeView()
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeIn(duration: 0.18), value: model.suppressWelcome)
        .alert(item: $model.alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
        .sheet(item: $model.passwordRequest) { request in
            PasswordPromptView(request: request)
                .environmentObject(model)
        }
        .sheet(isPresented: $model.isGoToPageVisible) {
            GoToPageView()
                .environmentObject(model)
        }
    }

}

/// Meldet, sobald die Ansicht in einem Fenster hängt – noch bevor das Fenster sichtbar wird.
final class WindowAttachView: NSView {
    var onAttach: ((NSWindow) -> Void)?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window { onAttach?(window) }
    }
}

/// Setzt Fenstertitel, Erscheinungsbild und merkt sich Größe und Position.
/// Das Fenster bleibt unsichtbar, bis seine gemerkte Größe und Position gesetzt sind und der Inhalt feststeht
/// (`isReady`). Sonst erschiene beim Start per Doppelklick auf ein PDF kurz ein leeres Fenster an der falschen Stelle.
struct WindowConfigurator: NSViewRepresentable {
    let title: String
    let background: ReaderBackground
    let isReady: Bool

    final class Coordinator: NSObject {
        weak var window: NSWindow?
        var didConfigure = false
        var isReady = false
        private var frameApplied = false
        private var isRevealed = false
        private var isHidden = false

        /// Macht das Fenster unsichtbar. Als Rückfall erscheint es nach 2,5 s in jedem Fall.
        func hide(_ window: NSWindow) {
            guard !isHidden, !isRevealed else { return }
            isHidden = true
            window.alphaValue = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self, weak window] in
                guard let self, let window else { return }
                self.reveal(window)
            }
        }

        func frameDidApply() {
            frameApplied = true
            revealIfReady()
        }

        func revealIfReady() {
            guard frameApplied, isReady, let window else { return }
            reveal(window)
        }

        private func reveal(_ window: NSWindow) {
            guard !isRevealed else { return }
            isRevealed = true
            window.alphaValue = 1
        }
        var isRestoringFrame = true
        private var saveWorkItem: DispatchWorkItem?

        @objc func windowDidResize(_ notification: Notification) {
            scheduleSave()
        }

        @objc func windowDidMove(_ notification: Notification) {
            scheduleSave()
        }

        @objc func windowWillClose(_ notification: Notification) {
            saveNow()
        }

        private func saveNow() {
            guard WindowRegistry.remembersFrame, let window else { return }
            UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: PreferenceKey.windowFrame)
            UserDefaults.standard.synchronize()
        }

        private func scheduleSave() {
            guard !isRestoringFrame, WindowRegistry.remembersFrame else { return }
            saveWorkItem?.cancel()
            let item = DispatchWorkItem { [weak self] in
                guard let window = self?.window else { return }
                UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: PreferenceKey.windowFrame)
            }
            saveWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = WindowAttachView(frame: .zero)
        view.onAttach = { [weak coordinator = context.coordinator] window in
            coordinator?.hide(window)
        }
        DispatchQueue.main.async {
            configure(view, coordinator: context.coordinator)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.isReady = isReady
        context.coordinator.revealIfReady()
        DispatchQueue.main.async {
            configure(nsView, coordinator: context.coordinator)
        }
    }

    private func configure(_ view: NSView, coordinator: Coordinator) {
        guard let window = view.window else { return }
        WindowRegistry.shared.mainWindow = window

        if window.title != title {
            window.title = title
        }
        window.tabbingMode = .disallowed
        window.isDocumentEdited = false

        // Dunkler Seitenhintergrund soll auch Titelleiste und Bedienelemente
        // mitnehmen, sonst bleibt der Fenstertitel unlesbar.
        let appearance = background == .dark ? NSAppearance(named: .darkAqua) : nil
        if window.appearance !== appearance {
            window.appearance = appearance
        }
        if NSApplication.shared.appearance !== appearance {
            NSApplication.shared.appearance = appearance
        }

        guard !coordinator.didConfigure else { return }
        coordinator.didConfigure = true
        coordinator.window = window
        coordinator.isRestoringFrame = true

        // Wir merken uns die Fenstergröße selbst; die alte AppKit-Ablage
        // würde sonst dazwischenfunken.
        _ = window.setFrameAutosaveName("")
        UserDefaults.standard.removeObject(forKey: WindowRegistry.legacyFrameDefaultsKey)

        let targetFrame = preferredFrame()
        DispatchQueue.main.async { [weak window] in
            guard let window else { return }
            window.setFrame(targetFrame, display: true)
            window.makeKeyAndOrderFront(nil)
            coordinator.frameDidApply()

            // SwiftUI passt die Fenstergröße beim ersten Layout gelegentlich
            // noch einmal an den Inhalt an; danach gilt unsere Größe.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                window.setFrame(targetFrame, display: true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                    coordinator.isRestoringFrame = false
                }
            }
        }

        NotificationCenter.default.addObserver(
            coordinator,
            selector: #selector(Coordinator.windowDidResize(_:)),
            name: NSWindow.didResizeNotification,
            object: window
        )
        NotificationCenter.default.addObserver(
            coordinator,
            selector: #selector(Coordinator.windowDidMove(_:)),
            name: NSWindow.didMoveNotification,
            object: window
        )
        NotificationCenter.default.addObserver(
            coordinator,
            selector: #selector(Coordinator.windowWillClose(_:)),
            name: NSWindow.willCloseNotification,
            object: window
        )
    }

    private func preferredFrame() -> NSRect {
        if WindowRegistry.remembersFrame,
           let saved = UserDefaults.standard.string(forKey: PreferenceKey.windowFrame) {
            let frame = NSRectFromString(saved)
            if frame.width >= 400, frame.height >= 300, intersectsAnyScreen(frame) {
                return frame
            }
        }

        let contentRect = NSRect(origin: .zero, size: WindowRegistry.defaultContentSize)
        var frame = NSWindow.frameRect(
            forContentRect: contentRect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable]
        )
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouseLocation) } ?? NSScreen.main
        if let screen {
            frame.origin.x = screen.visibleFrame.midX - frame.width / 2
            frame.origin.y = screen.visibleFrame.midY - frame.height / 2
        }
        return frame
    }

    private func intersectsAnyScreen(_ frame: NSRect) -> Bool {
        NSScreen.screens.contains { screen in
            let intersection = screen.visibleFrame.intersection(frame)
            return intersection.width > 80 && intersection.height > 80
        }
    }
}
