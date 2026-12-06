import AppKit
import SwiftUI

/// Leiste mit den offenen PDFs. Sie erscheint erst ab zwei Tabs.
struct TabBar: View {
    @EnvironmentObject private var tabs: TabsModel

    var body: some View {
        HStack(spacing: 4) {
            ForEach(tabs.tabs) { model in
                TabItem(model: model, isSelected: model.id == tabs.selected.id)
            }
            BarButton(systemImage: "plus", help: L("PDF in neuem Tab öffnen (⌘O)", "Open PDF in New Tab (⌘O)")) {
                tabs.selected.showOpenPanel()
            }
            .accessibilityLabel(L("PDF in neuem Tab öffnen", "Open PDF in New Tab"))
        }
        .padding(.horizontal, 8)
        .frame(height: 34)
        .background(.bar)
    }
}

private struct TabItem: View {
    @EnvironmentObject private var tabs: TabsModel
    @ObservedObject var model: ReaderModel
    let isSelected: Bool

    @State private var isHovering = false

    var body: some View {
        Button {
            tabs.select(model.id)
        } label: {
            Text(verbatim: model.tabTitle)
                .font(.callout)
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
                .frame(height: 26)
                .contentShape(RoundedRectangle(cornerRadius: 7))
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color.primary.opacity(isSelected ? 0.12 : (isHovering ? 0.07 : 0.03)))
                )
        }
        .buttonStyle(.plain)
        .help(model.representedURL?.path ?? "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .overlay(alignment: .leading) {
            Button {
                tabs.close(model.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .padding(.leading, 4)
            .opacity(isHovering || isSelected ? 1 : 0)
            .help(L("Tab schließen", "Close Tab"))
            .accessibilityLabel(L("Tab schließen: \(model.tabTitle)", "Close Tab: \(model.tabTitle)"))
        }
        .onHover { isHovering = $0 }
        .contextMenu {
            Button(L("Tab schließen", "Close Tab")) { tabs.close(model.id) }
            Button(L("Andere Tabs schließen", "Close Other Tabs")) { tabs.closeOthers(keeping: model.id) }
            if let url = model.representedURL {
                Divider()
                Button(L("Im Finder zeigen", "Show in Finder")) {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            }
        }
    }
}
