// Icon von pdf-dodo: Der Dodo kommt unverändert aus Scripts/DodoMarke.swift (gemeinsame Vorlage der Dodo-Apps,
// nie hier ändern). Diese Datei legt nur Palette und Zeichen fest. Das Zeichen ist eine PDF-Seite mit Eselsohr.
// Aufruf im Projektordner (schreibt nach App/Resources/Assets.xcassets/AppIcon.appiconset):
//   swiftc -O -parse-as-library Scripts/DodoMarke.swift Scripts/make-icon.swift -o /tmp/make-icon && /tmp/make-icon
import AppKit

/// Rot (Festlegung Stephan, 21.11.2026; Tabelle in dodo-marke/README.md).
let palette = DodoPalette(gradientTop: 0xFB7185, gradientMid: 0xE11D48, gradientBottom: 0x881337,
                          base: 0xBE123C, wingShade: 0xFFE4E6, eye: 0x881337)

/// Seite mit abgeknickter Ecke oben rechts und vier Zeilen. Wenige, dicke Formen, damit sie bei 16 px erkennbar bleibt.
func emblem(ctx: CGContext, field: CGRect) {
    let x0 = field.minX + 78, x1 = field.maxX - 78       // 214 breit, in der Mitte des Feldes
    let y0 = field.minY + 6, top = field.maxY - 4        // fast die ganze Höhe des Feldes
    let fold: CGFloat = 62

    // Seite mit weichem Schatten
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 22, color: dodoColor(0x000000, 0.28))
    ctx.beginPath()
    ctx.move(to: CGPoint(x: x0, y: y0))
    ctx.addLine(to: CGPoint(x: x1, y: y0))
    ctx.addLine(to: CGPoint(x: x1, y: top - fold))
    ctx.addLine(to: CGPoint(x: x1 - fold, y: top))
    ctx.addLine(to: CGPoint(x: x0, y: top))
    ctx.closePath()
    ctx.setFillColor(dodoColor(0xFFFFFF))
    ctx.fillPath()
    ctx.restoreGState()

    // Eselsohr
    ctx.beginPath()
    ctx.move(to: CGPoint(x: x1 - fold, y: top))
    ctx.addLine(to: CGPoint(x: x1 - fold, y: top - fold))
    ctx.addLine(to: CGPoint(x: x1, y: top - fold))
    ctx.closePath()
    ctx.setFillColor(dodoColor(0xFDA4AF))
    ctx.fillPath()

    // Titel und drei Textzeilen
    func bar(_ y: CGFloat, _ height: CGFloat, _ width: CGFloat, _ hex: UInt32) {
        let rect = CGRect(x: x0 + 30, y: y, width: width, height: height)
        ctx.addPath(CGPath(roundedRect: rect, cornerWidth: height / 2, cornerHeight: height / 2, transform: nil))
        ctx.setFillColor(dodoColor(hex))
        ctx.fillPath()
    }
    bar(452, 26, 96, 0xE11D48)
    bar(396, 20, 154, 0xFB7185)
    bar(344, 20, 154, 0xFB7185)
    bar(292, 20, 108, 0xFB7185)
}

@main struct MakeIcon {
    static func main() throws {
        try writeDodoAppIconSet(palette: palette, emblem: emblem)
    }
}
