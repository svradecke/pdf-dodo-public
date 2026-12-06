#!/usr/bin/env swift
// Erzeugt ein kleines, durchsuchbares Test-PDF für PDF Dodo.
import AppKit
import CoreGraphics
import CoreText
import Foundation
import PDFKit

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Testdokument.pdf"
let pageSize = CGSize(width: 595, height: 842)
let pageCount = 14
let title = "Der Dodo und die Seiten"

func draw(_ text: String, font: CTFont, color: CGColor, in rect: CGRect, context: CGContext) {
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
    ]
    let attributed = NSAttributedString(string: text, attributes: attributes)
    let framesetter = CTFramesetterCreateWithAttributedString(attributed)
    let path = CGPath(rect: rect, transform: nil)
    let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(0, 0), path, nil)
    CTFrameDraw(frame, context)
}

let data = NSMutableData()
guard let consumer = CGDataConsumer(data: data as CFMutableData) else { exit(1) }
var mediaBox = CGRect(origin: .zero, size: pageSize)
let info: [String: Any] = [
    kCGPDFContextTitle as String: title,
    kCGPDFContextAuthor as String: "PDF Dodo Testsuite",
]
guard let context = CGContext(consumer: consumer, mediaBox: &mediaBox, info as CFDictionary) else { exit(1) }

let bodyFont = CTFontCreateWithName("Helvetica" as CFString, 11.5, nil)
let headingFont = CTFontCreateWithName("Helvetica-Bold" as CFString, 23, nil)
let smallFont = CTFontCreateWithName("Helvetica" as CFString, 9, nil)

let paragraphs = [
    "Der Dodo war ein schwerfälliger Vogel, der auf der Insel Mauritius lebte. " +
    "Er konnte nicht fliegen, dafür aber sehr gut verdauen. In diesem Dokument geht es " +
    "nicht um Aussterben, sondern um das Lesen: um Seiten, Doppelseiten, Zoom und Ruhe.",
    "PDF Dodo ist ein reiner Leser. Er öffnet ein Dokument, zeigt es an und hält sich " +
    "ansonsten zurück. Keine Werkzeuge, keine Kommentare, keine roten Striche am Rand. " +
    "Wer etwas verändern möchte, nimmt ein anderes Programm.",
    "Ein gutes Leseprogramm verschwindet. Man merkt es nur daran, dass die Seite genau " +
    "dort steht, wo man sie erwartet, dass die Schrift klar bleibt und dass die nächste " +
    "Seite nicht ruckelt. Alles andere ist Beiwerk.",
    "Doppelseiten lohnen sich bei Büchern, Magazinen und Katalogen. Mit Titelblatt liegt " +
    "die erste Seite allein, danach geht es paarweise weiter: Seite zwei und drei, " +
    "Seite vier und fünf. So wie man ein gedrucktes Buch aufschlägt.",
    "Die Suche findet Wörter auch dann, wenn sie mitten im Absatz stehen. Ein Klick auf " +
    "den Pfeil springt zum nächsten Treffer. Die gefundenen Stellen bleiben markiert, " +
    "bis man die Suche schließt.",
    "Der Lesemodus blendet alles aus, was nicht zur Seite gehört. Übrig bleiben Papier, " +
    "Schrift und ein schmaler Fortschrittsbalken. Mit der Leertaste geht es vorwärts, " +
    "mit Umschalt und Leertaste zurück.",
    "Zoomstufen: Seite einpassen, Breite einpassen, Originalgröße. Dazu ein freier Zoom " +
    "mit Plus und Minus. Wer ein Tablet benutzt, kann auch mit zwei Fingern zoomen.",
    "Der Dodo sitzt inzwischen im Museum. Sein Leseprogramm sitzt auf dem Schreibtisch " +
    "und tut dort nichts Außergewöhnliches. Das ist ein Kompliment.",
]

context.beginPDFPage(nil)
context.setFillColor(NSColor.white.cgColor)
context.fill(CGRect(origin: .zero, size: pageSize))
context.setFillColor(NSColor(calibratedRed: 0.16, green: 0.42, blue: 0.40, alpha: 1).cgColor)
context.fill(CGRect(x: 0, y: pageSize.height - 128, width: pageSize.width, height: 128))
draw(title, font: CTFontCreateWithName("Helvetica-Bold" as CFString, 34, nil), color: NSColor.white.cgColor,
     in: CGRect(x: 60, y: pageSize.height - 104, width: 470, height: 62), context: context)
draw("Ein Testdokument für den PDF-Dodo-Leser", font: smallFont, color: NSColor.white.withAlphaComponent(0.88).cgColor,
     in: CGRect(x: 60, y: pageSize.height - 132, width: 470, height: 22), context: context)

draw(paragraphs[0], font: bodyFont, color: NSColor(calibratedWhite: 0.18, alpha: 1).cgColor,
     in: CGRect(x: 60, y: 470, width: 470, height: 200), context: context)
draw("14 Seiten  ·  Nur zum Lesen  ·  Kein Bearbeiten, kein KI.", font: smallFont, color: NSColor.gray.cgColor,
     in: CGRect(x: 60, y: 430, width: 470, height: 20), context: context)
draw("PDF Dodo", font: CTFontCreateWithName("Helvetica-Bold" as CFString, 16, nil), color: NSColor.black.cgColor,
     in: CGRect(x: 60, y: 60, width: 200, height: 24), context: context)
draw("Seite 1 von \(pageCount)", font: smallFont, color: NSColor.gray.cgColor,
     in: CGRect(x: 440, y: 62, width: 100, height: 20), context: context)
context.endPDFPage()

for page in 2...pageCount {
    context.beginPDFPage(nil)
    context.setFillColor(NSColor.white.cgColor)
    context.fill(CGRect(origin: .zero, size: pageSize))

    let chapter = (page - 2) / 3 + 1
    let heading = page % 3 == 2 ? "Kapitel \(chapter)" : "Der Dodo, Seite \(page)"
    draw(heading, font: headingFont, color: NSColor(calibratedRed: 0.13, green: 0.25, blue: 0.36, alpha: 1).cgColor,
         in: CGRect(x: 60, y: 730, width: 470, height: 40), context: context)
    context.setStrokeColor(NSColor(calibratedWhite: 0.8, alpha: 1).cgColor)
    context.setLineWidth(0.75)
    context.move(to: CGPoint(x: 60, y: 716))
    context.addLine(to: CGPoint(x: 535, y: 716))
    context.strokePath()

    let paragraph = paragraphs[(page - 2) % paragraphs.count]
    let text = String(repeating: paragraph + "\n\n", count: 3)
    draw(text, font: bodyFont, color: NSColor(calibratedWhite: 0.12, alpha: 1).cgColor,
         in: CGRect(x: 60, y: 250, width: 470, height: 445), context: context)

    // Eine kleine Grafik, damit Zoom und Layout sichtbar etwas zu tun haben.
    let rect = CGRect(x: 60, y: 110, width: 470, height: 100)
    context.setFillColor(NSColor(calibratedRed: 0.92, green: 0.95, blue: 0.94, alpha: 1).cgColor)
    context.fill(rect)
    context.setStrokeColor(NSColor(calibratedRed: 0.18, green: 0.45, blue: 0.43, alpha: 0.5).cgColor)
    context.stroke(rect)
    draw("Der Dodo liest mit. Seite \(page) von \(pageCount).",
         font: CTFontCreateWithName("Helvetica-Oblique" as CFString, 13, nil),
         color: NSColor(calibratedWhite: 0.3, alpha: 1).cgColor,
         in: CGRect(x: 78, y: 145, width: 434, height: 40), context: context)

    draw("PDF Dodo  ·  Testdokument", font: smallFont, color: NSColor.gray.cgColor,
         in: CGRect(x: 60, y: 62, width: 300, height: 20), context: context)
    draw("\(page)", font: smallFont, color: NSColor.gray.cgColor,
         in: CGRect(x: 500, y: 62, width: 40, height: 20), context: context)
    context.endPDFPage()
}

context.closePDF()

try data.write(to: URL(fileURLWithPath: outputPath), options: .atomic)

if let document = PDFDocument(url: URL(fileURLWithPath: outputPath)) {
    print("PDF geschrieben: \(outputPath)")
    print("Seiten: \(document.pageCount)")
    print("Titel: \(document.documentAttributes?[PDFDocumentAttribute.titleAttribute] ?? "–")")
    print("Treffer für „Dodo“: \(document.findString("Dodo", withOptions: [.caseInsensitive]).count)")
} else {
    print("PDF konnte nicht gelesen werden")
    exit(1)
}
