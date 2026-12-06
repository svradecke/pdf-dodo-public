// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "PdfDodoKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "PdfDodoCore", targets: ["PdfDodoCore"]),
    ],
    targets: [
        // Seitenlayout, Zoom, zuletzt geöffnete Dokumente, Leseposition – ohne Oberfläche, vollständig testbar.
        .target(name: "PdfDodoCore"),
        .testTarget(name: "PdfDodoCoreTests", dependencies: ["PdfDodoCore"]),
    ]
)
