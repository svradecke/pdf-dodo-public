import AppKit
import SwiftUI
import UniformTypeIdentifiers

extension View {
    /// Nimmt PDF-Dateien per Drag & Drop an.
    func pdfDropTarget(isTargeted: Binding<Bool>, onOpen: @escaping (URL) -> Void) -> some View {
        onDrop(of: [.fileURL], isTargeted: isTargeted) { providers in
            guard !providers.isEmpty else { return false }
            // Mehrere Dateien auf einmal: jede bekommt ihren Tab.
            for provider in providers {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    var url: URL?
                    if let data = item as? Data {
                        url = URL(dataRepresentation: data, relativeTo: nil)
                    } else if let itemURL = item as? URL {
                        url = itemURL
                    } else if let nsURL = item as? NSURL {
                        url = nsURL as URL
                    }

                    guard let url, url.pathExtension.lowercased() == "pdf" else { return }
                    DispatchQueue.main.async {
                        onOpen(url)
                    }
                }
            }
            return true
        }
    }
}

struct DropOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.12)

            VStack(spacing: 10) {
                Image(systemName: "arrow.down.doc")
                    .font(.system(size: 34, weight: .light))
                Text("PDF hier ablegen")
                    .font(.title3.weight(.semibold))
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.accentColor.opacity(0.5), lineWidth: 1.5)
            )
        }
        .allowsHitTesting(false)
    }
}
