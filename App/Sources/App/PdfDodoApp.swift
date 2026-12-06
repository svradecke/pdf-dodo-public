import SwiftUI

@main
struct PdfDodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var tabs = TabsModel()

    var body: some Scene {
        Window(AppInfo.name, id: "reader") {
            RootView()
                .environmentObject(tabs)
                .frame(minWidth: 780, minHeight: 540)
                .onOpenURL { url in
                    tabs.open([url])
                }
                // Sparkle erst starten, wenn das Hauptfenster da ist (sonst öffnet SwiftUI es nach der Nachfrage nicht mehr).
                .onAppear { UpdaterModel.shared.start() }
        }
        .defaultSize(width: 1180, height: 800)
        .windowResizability(.contentMinSize)
        .commands {
            PdfDodoCommands(tabs: tabs)
        }

        WindowGroup("Hilfe", id: "help") {
            HelpView()
        }
        .defaultSize(width: 780, height: 700)
        .windowResizability(.contentMinSize)

        Window(L("Lizenzen", "Licenses"), id: "licenses") {
            LicensesView()
        }
        .defaultSize(width: 620, height: 560)
        .windowResizability(.contentMinSize)

        Settings {
            SettingsHost(tabs: tabs)
        }
    }
}

/// Die Einstellungen wirken auf den gerade ausgewählten Tab (Fenster-Einstellungen wandern beim Wechsel mit).
private struct SettingsHost: View {
    @ObservedObject var tabs: TabsModel

    var body: some View {
        SettingsView()
            .environmentObject(tabs.selected)
            .id(tabs.selected.id)
    }
}
