import AppKit
import PdfDodoCore
import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)

            header

            dropZone
                .padding(.top, 30)
                .frame(maxWidth: 520)

            if !model.recents.isEmpty {
                recentSection
                    .padding(.top, 26)
                    .frame(maxWidth: 560)
            }

            Spacer(minLength: 20)

            VStack(spacing: 4) {
                Text("⌘O öffnet eine PDF · Dateien einfach ins Fenster ziehen")
                Text(verbatim: AppInfo.line)
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(
                colors: [Color(nsColor: .windowBackgroundColor), Color.accentColor.opacity(0.05)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .pdfDropTarget(isTargeted: $model.isDropTargeted) { url in
            model.handleDroppedURLs([url])
        }
        .overlay {
            if model.isDropTargeted {
                DropOverlay()
            }
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 84, height: 84)
                .shadow(color: .black.opacity(0.18), radius: 10, y: 4)

            VStack(spacing: 4) {
                Text(verbatim: AppInfo.name)
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                Text("Nur lesen. Nichts verändern.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var dropZone: some View {
        VStack(spacing: 12) {
            Image(systemName: "arrow.down.doc")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.secondary)
            Text("PDF hierher ziehen")
                .font(.headline)
            Button("PDF auswählen…") {
                model.showOpenPanel()
            }
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(.regularMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(
                    style: StrokeStyle(lineWidth: 1.5, dash: [7, 5])
                )
                .foregroundStyle(model.isDropTargeted ? Color.accentColor : Color.secondary.opacity(0.35))
        )
        .scaleEffect(model.isDropTargeted ? 1.01 : 1)
        .animation(.easeOut(duration: 0.15), value: model.isDropTargeted)
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Zuletzt geöffnet")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Spacer()
                Button("Leeren") {
                    model.clearRecents()
                }
                .buttonStyle(.link)
                .font(.caption)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 4) {
                ForEach(model.recents.prefix(6)) { recent in
                    RecentDocumentRow(recent: recent)
                }
            }
        }
    }
}

struct RecentDocumentRow: View {
    @EnvironmentObject private var model: ReaderModel
    let recent: RecentDocument

    @State private var isHovering = false

    var body: some View {
        Button {
            model.open(recent.url)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "doc.text")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(recent.fileName)
                        .font(.callout)
                        .lineLimit(1)
                    Text(recent.folderName)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.quaternary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .contentShape(RoundedRectangle(cornerRadius: 8))
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.primary.opacity(isHovering ? 0.07 : 0.03))
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
        .contextMenu {
            Button("Im Finder zeigen") {
                NSWorkspace.shared.activateFileViewerSelecting([recent.url])
            }
            Button("Aus „Zuletzt geöffnet“ entfernen") {
                model.removeRecent(recent)
            }
        }
    }
}
