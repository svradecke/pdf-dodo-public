import PDFKit
import SwiftUI

struct ReaderView: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        VStack(spacing: 0) {
            if !model.isReadingMode {
                ControlBar()
                if model.isSearchVisible {
                    Divider()
                    SearchBar()
                }
                Divider()
            }

            HStack(spacing: 0) {
                if model.showsSidebar && !model.isReadingMode {
                    SidebarView()
                        .frame(width: 236)
                        .transition(.move(edge: .leading).combined(with: .opacity))
                    Divider()
                }

                ZStack(alignment: .bottom) {
                    PDFKitView(adapter: model.adapter)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if model.isReadingMode {
                        ReadingHUD()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if model.isReadingMode {
                ReadingProgressBar()
            }
        }
        .background(Color(nsColor: model.background.color))
        .pdfDropTarget(isTargeted: $model.isDropTargeted) { url in
            model.handleDroppedURLs([url])
        }
        .overlay {
            if model.isDropTargeted {
                DropOverlay()
            }
        }
        .animation(.easeInOut(duration: 0.18), value: model.showsSidebar)
        .animation(.easeInOut(duration: 0.2), value: model.isReadingMode)
        .animation(.easeInOut(duration: 0.15), value: model.isSearchVisible)
    }
}

struct PDFKitView: NSViewRepresentable {
    let adapter: PDFViewAdapter

    func makeNSView(context: Context) -> PDFView {
        adapter.pdfView
    }

    func updateNSView(_ nsView: PDFView, context: Context) {}
}
