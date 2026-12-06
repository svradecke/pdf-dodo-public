import SwiftUI

/// Lizenztexte der enthaltenen freien Software (Hilfe ▸ Lizenzen). Die Lizenzen verlangen, dass ihr Text der App
/// beiliegt. `App/Resources/Lizenz-Sparkle.txt` ist die Datei LICENSE aus dem Sparkle-Paket.
struct LicensesView: View {
    private var text: String {
        guard let url = Bundle.main.url(forResource: "Lizenz-Sparkle", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        return text
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: L("pdf-dodo enthält freie Software: Sparkle (Suche nach Updates) samt den darin verwendeten Bausteinen. Hier stehen ihre Lizenzen im Wortlaut.",
                                 "pdf-dodo contains free software: Sparkle (update check) including the components it uses. Their licenses are reproduced here."))
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: "Sparkle").font(.title3.weight(.semibold))
                Text(verbatim: text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 480, minHeight: 320)
    }
}
