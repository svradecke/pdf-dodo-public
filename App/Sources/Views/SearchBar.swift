import SwiftUI

struct SearchBar: View {
    @EnvironmentObject private var model: ReaderModel
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Im Dokument suchen", text: $model.searchText)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .font(.body)
                .focused($isFocused)
                .onSubmit { model.nextSearchResult() }
                .onExitCommand { model.closeSearch() }

            if model.isSearching {
                ProgressView()
                    .controlSize(.small)
            } else if let description = model.searchResultDescription {
                Text(description)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            } else if !model.searchText.isEmpty {
                Text("Keine Treffer")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            BarButton(systemImage: "chevron.up", help: "Vorheriger Treffer (⇧⌘G)") {
                model.previousSearchResult()
            }
            .disabled(model.searchResults.isEmpty)

            BarButton(systemImage: "chevron.down", help: "Nächster Treffer (⌘G)") {
                model.nextSearchResult()
            }
            .disabled(model.searchResults.isEmpty)

            Divider().frame(height: 16)

            Button {
                model.closeSearch()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.borderless)
            .help("Suche schließen (Esc)")
        }
        .padding(.horizontal, 16)
        .frame(height: 38)
        .background(.bar)
        .onAppear { isFocused = true }
        .onChange(of: model.searchFocusRequest) { _, _ in
            isFocused = true
        }
    }
}
