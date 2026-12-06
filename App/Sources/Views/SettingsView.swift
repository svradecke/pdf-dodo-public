import SwiftUI
import PdfDodoCore

struct SettingsView: View {
    @EnvironmentObject private var model: ReaderModel
    @AppStorage(PreferenceKey.rememberWindowFrame) private var rememberWindowFrame = true

    var body: some View {
        Form {
            Section("Aussehen") {
                Picker("Hintergrund", selection: $model.background) {
                    ForEach(ReaderBackground.allCases) { background in
                        Text(background.title).tag(background)
                    }
                }

                Picker("Seitenlayout", selection: $model.layout) {
                    ForEach(PageLayout.allCases) { layout in
                        Text(layout.localizedTitle).tag(layout)
                    }
                }

                Toggle("Seitenleiste anzeigen", isOn: $model.showsSidebar)
            }

            UpdateSettingsSection()

            Section("Fenster") {
                Toggle("Größe und Position merken", isOn: $rememberWindowFrame)
                    .onChange(of: rememberWindowFrame) { _, enabled in
                        if enabled {
                            WindowRegistry.shared.saveCurrentFrame()
                        } else {
                            WindowRegistry.shared.forgetSavedFrame()
                        }
                    }

                LabeledContent("Fenster zurücksetzen") {
                    Button("Zurücksetzen") {
                        WindowRegistry.shared.resetWindow()
                    }
                }
            }

            Section("Über pdf-dodo") {
                LabeledContent("Version", value: AppInfo.version)
                LabeledContent("Build", value: AppInfo.build)

                Text(verbatim: AppInfo.copyright)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(verbatim: L("Kostenlose Software, Open Source unter der MIT-Lizenz (Nutzung, Änderung und Weitergabe sind nach dieser Lizenz erlaubt). Nutzungsbedingungen: fu-sion.info/pdf-dodo. Lizenzen: Menü „Hilfe“ ▸ „Lizenzen“.",
                                 "Free software, open source under the MIT License (use, modification and redistribution are permitted under that license). Terms of use: fu-sion.info/pdf-dodo/en. Licenses: menu “Help” ▸ “Licenses”."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Link(L("Quelltext auf GitHub", "Source code on GitHub"), destination: AppInfo.sourceURL)
                    .font(.caption)
            }

            Section {
                Text("Einstellungen werden automatisch gespeichert.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
    }
}
