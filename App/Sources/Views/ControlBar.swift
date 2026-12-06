import SwiftUI
import PdfDodoCore

struct ControlBar: View {
    @EnvironmentObject private var model: ReaderModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        HStack(spacing: 10) {
            BarButton(systemImage: "sidebar.left", help: "Seitenleiste ein-/ausblenden (⌘⌥S)") {
                model.toggleSidebar()
            }
            BarButton(systemImage: "folder", help: "PDF öffnen (⌘O)") {
                model.showOpenPanel()
            }

            Divider().frame(height: 20)

            pageControls

            Spacer(minLength: 10)

            layoutPicker
            ZoomMenu()

            BarButton(systemImage: "magnifyingglass",
                      help: "Im Dokument suchen (⌘F)",
                      isActive: model.isSearchVisible) {
                model.toggleSearch()
            }
            BarButton(systemImage: "book",
                      help: "Lesemodus (⇧⌘R)",
                      isActive: model.isReadingMode) {
                model.toggleReadingMode()
            }
            BarButton(systemImage: "questionmark.circle", help: "Hilfe") {
                openWindow(id: "help")
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 46)
        .background(.bar)
    }

    private var pageControls: some View {
        HStack(spacing: 6) {
            BarButton(systemImage: "chevron.left", help: "Vorherige Seite") {
                model.goToPreviousPage()
            }
            .disabled(!model.canGoToPreviousPage)

            PageNumberField()

            Text(L10n.f("von %d", model.pageCount))
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)

            BarButton(systemImage: "chevron.right", help: "Nächste Seite") {
                model.goToNextPage()
            }
            .disabled(!model.canGoToNextPage)
        }
    }

    private var layoutPicker: some View {
        Picker("Seitenlayout", selection: $model.layout) {
            ForEach(PageLayout.allCases) { layout in
                Image(systemName: layout.systemImage)
                    .tag(layout)
                    .accessibilityLabel(layout.localizedTitle)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 116)
        .help("Seitenlayout")
    }
}

struct BarButton: View {
    let systemImage: String
    var help: String = ""
    var isActive = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 24, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .foregroundStyle(isActive ? Color.accentColor : Color.primary)
        .help(help)
    }
}

struct PageNumberField: View {
    @EnvironmentObject private var model: ReaderModel
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("Seite", text: $text)
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()
            .multilineTextAlignment(.center)
            .font(.callout.monospacedDigit())
            .frame(width: 46)
            .focused($isFocused)
            .onSubmit { commit() }
            .onExitCommand {
                text = "\(model.currentPageIndex + 1)"
                isFocused = false
            }
            .onAppear { text = "\(model.currentPageIndex + 1)" }
            .onChange(of: model.currentPageIndex) { _, newValue in
                if !isFocused { text = "\(newValue + 1)" }
            }
            .help("Zu Seite springen")
    }

    private func commit() {
        if let number = Int(text.trimmingCharacters(in: .whitespaces)), model.pageCount > 0 {
            model.goToPage(number - 1)
        }
        text = "\(model.currentPageIndex + 1)"
        isFocused = false
    }
}

struct ZoomMenu: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        Menu {
            Button {
                model.setZoomMode(.fitPage)
            } label: {
                Label("Seite einpassen", systemImage: "arrow.up.left.and.arrow.down.right")
            }

            Button {
                model.setZoomMode(.fitWidth)
            } label: {
                Label("Breite einpassen", systemImage: "arrow.left.and.right")
            }

            Button {
                model.setZoomMode(.actualSize)
            } label: {
                Label("Originalgröße", systemImage: "1.square")
            }

            Divider()

            Button {
                model.zoomIn()
            } label: {
                Label("Vergrößern", systemImage: "plus.magnifyingglass")
            }

            Button {
                model.zoomOut()
            } label: {
                Label("Verkleinern", systemImage: "minus.magnifyingglass")
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "magnifyingglass")
                Text(verbatim: "\(model.zoomPercent) %")
                    .monospacedDigit()
            }
            .font(.callout)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Zoom")
    }
}
