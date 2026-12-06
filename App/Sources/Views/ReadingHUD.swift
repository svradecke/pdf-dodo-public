import SwiftUI

/// Dezente Bedienleiste, die im Lesemodus über der Seite schwebt.
struct ReadingHUD: View {
    @EnvironmentObject private var model: ReaderModel
    @State private var isHovering = false

    var body: some View {
        VStack {
            Spacer()

            HStack(spacing: 18) {
                Button {
                    model.goToPreviousPage()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(!model.canGoToPreviousPage)

                Text(verbatim: "\(model.currentPageIndex + 1) / \(model.pageCount)")
                    .font(.callout.monospacedDigit())

                Button {
                    model.goToNextPage()
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(!model.canGoToNextPage)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white.opacity(0.92))
            .padding(.horizontal, 20)
            .padding(.vertical, 9)
            .background(Color.black.opacity(0.55), in: Capsule())
            .overlay(
                Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
            .opacity(isHovering ? 1 : 0.7)
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.15)) {
                    isHovering = hovering
                }
            }
            .padding(.bottom, 24)
        }
    }
}

struct ReadingProgressBar: View {
    @EnvironmentObject private var model: ReaderModel

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                Rectangle()
                    .fill(Color.accentColor.opacity(0.7))
                    .frame(width: max(2, proxy.size.width * CGFloat(model.readingProgress)))
            }
        }
        .frame(height: 3)
    }
}
