import AppKit
import PDFKit
import SwiftUI

struct SidebarView: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if model.outlineRows.isEmpty {
                    Text("Seiten")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Spacer()
                    Text(verbatim: "\(model.pageCount)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.tertiary)
                } else {
                    Picker("", selection: $model.sidebarTab) {
                        ForEach(SidebarTab.allCases) { tab in
                            Text(tab.title).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            Divider()

            if model.sidebarTab == .contents && !model.outlineRows.isEmpty {
                OutlineList()
            } else {
                ThumbnailList()
            }
        }
        .frame(maxHeight: .infinity)
        .background(.bar)
    }
}

struct ThumbnailList: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(0..<model.pageCount, id: \.self) { index in
                        PageThumbnailRow(index: index)
                            .id(index)
                            .onTapGesture {
                                model.goToPage(index)
                            }
                    }
                }
                .padding(12)
            }
            .onChange(of: model.currentPageIndex) { _, newValue in
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
            // Nach einem Tab-Wechsel wieder bei der aktuellen Seite stehen.
            .onAppear { proxy.scrollTo(model.currentPageIndex, anchor: .center) }
        }
    }
}

struct PageThumbnailRow: View {
    @EnvironmentObject private var model: ReaderModel
    let index: Int

    @State private var image: NSImage?

    private var isCurrent: Bool {
        model.currentSpread.contains(index)
    }

    private var pageLabel: String {
        guard let document = model.document,
              let page = document.page(at: index) else {
            return "\(index + 1)"
        }
        let label = page.label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return label.isEmpty ? "\(index + 1)" : label
    }

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(nsColor: .controlBackgroundColor))

                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                } else {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            .frame(width: 150, height: 168)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(
                        isCurrent ? Color.accentColor : Color.primary.opacity(0.12),
                        lineWidth: isCurrent ? 2 : 1
                    )
            )
            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)

            Text(pageLabel)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(isCurrent ? Color.accentColor : Color.secondary)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .help(L10n.f("Seite %d", index + 1))
        .task(id: model.fileURL) {
            await loadThumbnail()
        }
    }

    private func loadThumbnail() async {
        image = nil
        guard let document = model.document else { return }
        let thumbnail = await ThumbnailLoader.thumbnail(
            for: document,
            pageIndex: index,
            size: NSSize(width: 300, height: 336)
        )
        guard !Task.isCancelled else { return }
        image = thumbnail
    }
}

struct OutlineList: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        if model.outlineRows.isEmpty {
            ContentUnavailableView(
                "Kein Inhaltsverzeichnis",
                systemImage: "list.bullet.indent",
                description: Text("Dieses PDF bringt keine Gliederung mit.")
            )
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(model.outlineRows) { row in
                        OutlineRowView(row: row)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
            }
        }
    }
}

struct OutlineRowView: View {
    @EnvironmentObject private var model: ReaderModel
    let row: OutlineRow

    private var isCurrent: Bool {
        guard let index = row.pageIndex else { return false }
        return model.currentSpread.contains(index)
    }

    var body: some View {
        Button {
            if let index = row.pageIndex {
                model.goToPage(index)
            }
        } label: {
            HStack(spacing: 4) {
                Text(row.title)
                    .font(.callout)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 5)
            .padding(.leading, CGFloat(row.depth) * 12 + 6)
            .padding(.trailing, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(isCurrent ? Color.accentColor.opacity(0.15) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .disabled(row.pageIndex == nil)
        .opacity(row.pageIndex == nil ? 0.55 : 1)
    }
}

/// Erzeugt Seitenminiaturen abseits des Hauptthreads und cached sie.
@MainActor
enum ThumbnailLoader {
    private static let cache = NSCache<NSString, NSImage>()
    private static let queue = DispatchQueue(label: "de.vanradecke.pdf-dodo.thumbnails", qos: .userInitiated)

    static func thumbnail(for document: PDFDocument, pageIndex: Int, size: NSSize) async -> NSImage? {
        guard pageIndex >= 0, pageIndex < document.pageCount else { return nil }

        let key = "\(document.documentURL?.path ?? "")-\(ObjectIdentifier(document).hashValue)-\(pageIndex)-\(Int(size.width))x\(Int(size.height))" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        let box = UncheckedSendable(document)
        let result = await withCheckedContinuation { (continuation: CheckedContinuation<UncheckedSendable<NSImage?>, Never>) in
            queue.async {
                let image = box.value.page(at: pageIndex)?.thumbnail(of: size, for: .cropBox)
                continuation.resume(returning: UncheckedSendable(image))
            }
        }

        if let image = result.value {
            cache.setObject(image, forKey: key)
        }
        return result.value
    }
}
