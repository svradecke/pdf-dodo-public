import AppKit
import PDFKit
import PdfDodoCore

/// PDFView-Unterklasse, die Änderungen der Größe meldet (für „Breite einpassen“).
final class ReaderPDFView: PDFView {
    var onLayout: (() -> Void)?

    /// PDFKit liefert sonst die Seitengröße als ideale Größe – SwiftUI würde
    /// das Fenster danach vergrößern. Die Ansicht soll sich stattdessen immer
    /// dem verfügbaren Platz anpassen.
    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric)
    }

    override func layout() {
        super.layout()
        onLayout?()
    }

    /// Nur-Lesen-Kontextmenü: Kopieren und Auswählen, aber keine Annotationen.
    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.addItem(withTitle: L10n.t("Kopieren"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        menu.addItem(withTitle: L10n.t("Alles auswählen"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        return menu
    }
}

/// Kapselt die PDFKit-Ansicht und hält die SwiftUI-Seite frei von Imperativem.
@MainActor
final class PDFViewAdapter {
    enum KeyAction {
        case nextPage
        case previousPage
        case firstPage
        case lastPage
        case escape
        case back
        case forward
        case zoomIn
        case zoomOut
    }

    static let fitWidthPadding: CGFloat = 24

    let pdfView = ReaderPDFView()

    var onPageChanged: ((Int) -> Void)?
    /// (Skalierung, vom Benutzer ausgelöst)
    var onScaleChanged: ((CGFloat, Bool) -> Void)?
    var onKeyAction: ((KeyAction) -> Void)?

    private(set) var layout: PageLayout = .single
    private(set) var zoomMode: ZoomMode = .fitPage

    private var isApplyingZoom = false
    private var isApplyingFit = false
    private var pendingPositionReset = false
    private var keyMonitor: Any?

    init() {
        pdfView.displayMode = .singlePage
        pdfView.displayDirection = .horizontal
        pdfView.displayBox = .cropBox
        pdfView.autoScales = true
        pdfView.backgroundColor = ReaderBackground.system.color
        pdfView.pageShadowsEnabled = true
        pdfView.displaysPageBreaks = true
        pdfView.minScaleFactor = ZoomMath.minimumScale
        pdfView.maxScaleFactor = ZoomMath.maximumScale
        pdfView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        pdfView.setContentHuggingPriority(.defaultLow, for: .vertical)
        pdfView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        pdfView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)

        pdfView.onLayout = { [weak self] in
            self?.handleLayout()
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(pageDidChange(_:)),
            name: .PDFViewPageChanged,
            object: pdfView
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(scaleDidChange(_:)),
            name: .PDFViewScaleChanged,
            object: pdfView
        )

        installKeyMonitor()
    }

    deinit {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
        }
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Dokument

    func setDocument(_ document: PDFDocument?) {
        if let document {
            // Erste Ansicht schützen, bevor PDFKit sie zeigt (siehe FormLock).
            FormLock.lock(document, pages: layout.spread(containing: 0, pageCount: document.pageCount))
        }
        isApplyingZoom = true
        pdfView.document = document
        pdfView.autoScales = true
        isApplyingZoom = false
        applyCurrentZoom()
    }

    // MARK: - Darstellung

    func setLayout(_ newLayout: PageLayout) {
        layout = newLayout
        guard let document = pdfView.document else { return }
        if let page = pdfView.currentPage {
            let index = document.index(for: page)
            if index != NSNotFound {
                FormLock.lock(document, pages: newLayout.spread(containing: index, pageCount: document.pageCount))
            }
        }

        let previousScale = pdfView.scaleFactor
        let customZoom = zoomMode == .custom

        isApplyingZoom = true
        pdfView.displayMode = newLayout.isDoublePage ? .twoUp : .singlePage
        pdfView.displaysAsBook = newLayout == .doubleWithCover
        isApplyingZoom = false

        if customZoom {
            pdfView.autoScales = false
            pdfView.scaleFactor = previousScale
        } else {
            applyCurrentZoom()
        }
    }

    func setBackground(_ background: ReaderBackground) {
        pdfView.backgroundColor = background.color
    }

    func setZoomMode(_ mode: ZoomMode) {
        zoomMode = mode
        pendingPositionReset = (mode == .fitWidth || mode == .actualSize)
        applyCurrentZoom()
    }

    func zoom(by factor: CGFloat) {
        guard pdfView.document != nil else { return }
        zoomMode = .custom
        isApplyingZoom = true
        pdfView.autoScales = false
        let target = ZoomMath.clamped(pdfView.scaleFactor * factor)
        pdfView.scaleFactor = target
        isApplyingZoom = false
        onScaleChanged?(pdfView.scaleFactor, true)
    }

    // MARK: - Navigation

    func goToPage(_ index: Int) {
        guard let document = pdfView.document, document.pageCount > 0 else { return }
        let clamped = min(max(index, 0), document.pageCount - 1)
        FormLock.lock(document, pages: layout.spread(containing: clamped, pageCount: document.pageCount))
        guard let page = document.page(at: clamped) else { return }
        pdfView.go(to: page)
    }

    func go(to selection: PDFSelection) {
        pdfView.go(to: selection)
    }

    func setCurrentSelection(_ selection: PDFSelection?) {
        pdfView.setCurrentSelection(selection, animate: true)
    }

    func setHighlightedSelections(_ selections: [PDFSelection]) {
        pdfView.highlightedSelections = selections
    }

    // MARK: - Zoom intern

    private func applyCurrentZoom() {
        guard pdfView.document != nil else { return }

        isApplyingZoom = true
        defer { isApplyingZoom = false }

        switch zoomMode {
        case .fitPage:
            pdfView.autoScales = true
            pdfView.layoutDocumentView()
            publishScale()
        case .fitWidth:
            pdfView.autoScales = false
            fitWidth(resetPosition: true)
        case .actualSize:
            pdfView.autoScales = false
            pdfView.scaleFactor = 1
            revealPageTop()
            publishScale()
        case .custom:
            break
        }
    }

    private func fitWidth(resetPosition: Bool = false) {
        guard let contentWidth = currentSpreadWidth() else { return }
        let available = max(pdfView.bounds.width - Self.fitWidthPadding * 2, 80)
        guard let scale = ZoomMath.fitWidthScale(contentWidth: contentWidth, availableWidth: available) else { return }
        guard abs(pdfView.scaleFactor - scale) > 0.002 else { return }

        isApplyingFit = true
        pdfView.scaleFactor = scale
        isApplyingFit = false
        if resetPosition, revealPageTop() {
            pendingPositionReset = false
        }
        publishScale()
    }

    /// Nach einem Zoomsprung soll die Seite wieder oben beginnen, statt
    /// mitten im Text zu stehen. Gibt `false` zurück, solange die Ansicht noch
    /// keine Größe hat – dann wird der Reset beim nächsten Layout nachgeholt.
    @discardableResult
    private func revealPageTop() -> Bool {
        guard pdfView.bounds.width > 50, pdfView.bounds.height > 50,
              pdfView.document != nil,
              let page = pdfView.currentPage else {
            return false
        }
        let bounds = page.bounds(for: .cropBox)
        let top = NSPoint(x: bounds.midX, y: bounds.maxY)
        pdfView.go(to: PDFDestination(page: page, at: top))
        return true
    }

    private func handleLayout() {
        guard !isApplyingFit else { return }
        if zoomMode == .fitWidth {
            fitWidth()
        }
        if pendingPositionReset, revealPageTop() {
            pendingPositionReset = false
        }
        publishScale()
    }

    private func currentSpreadWidth() -> CGFloat? {
        guard let document = pdfView.document,
              document.pageCount > 0,
              let page = pdfView.currentPage else {
            return nil
        }
        let index = document.index(for: page)
        let pages = layout.spread(containing: index, pageCount: document.pageCount)
        let widths = pages.compactMap { document.page(at: $0)?.bounds(for: .cropBox).width }
        guard !widths.isEmpty, widths.count == pages.count else { return nil }
        return widths.reduce(0, +)
    }

    private func expectedScale() -> CGFloat? {
        switch zoomMode {
        case .fitPage:
            return pdfView.scaleFactorForSizeToFit
        case .fitWidth:
            guard let contentWidth = currentSpreadWidth() else { return nil }
            let available = max(pdfView.bounds.width - Self.fitWidthPadding * 2, 80)
            return ZoomMath.fitWidthScale(contentWidth: contentWidth, availableWidth: available)
        case .actualSize:
            return 1
        case .custom:
            return nil
        }
    }

    private func matchesCurrentZoomMode(_ scale: CGFloat) -> Bool {
        guard let expected = expectedScale(), expected > 0 else { return false }
        return abs(scale - expected) <= max(0.01, expected * 0.02)
    }

    private func publishScale() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.onScaleChanged?(self.pdfView.scaleFactor, false)
        }
    }

    // MARK: - Beobachtung

    @objc private func pageDidChange(_ notification: Notification) {
        guard let document = pdfView.document, let page = pdfView.currentPage else { return }
        let index = document.index(for: page)
        guard index != NSNotFound else { return }
        FormLock.lock(document, pages: layout.spread(containing: index, pageCount: document.pageCount))
        onPageChanged?(index)

        if zoomMode == .fitWidth {
            DispatchQueue.main.async { [weak self] in
                guard let self, self.zoomMode == .fitWidth else { return }
                self.fitWidth()
            }
        }
    }

    @objc private func scaleDidChange(_ notification: Notification) {
        guard !isApplyingZoom, !isApplyingFit else { return }
        let scale = pdfView.scaleFactor
        onScaleChanged?(scale, !matchesCurrentZoomMode(scale))
    }

    // MARK: - Tastatur

    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            var handled = false
            MainActor.assumeIsolated {
                handled = self?.handleKeyDown(event) ?? false
            }
            return handled ? nil : event
        }
    }

    private func handleKeyDown(_ event: NSEvent) -> Bool {
        guard let window = pdfView.window, event.window === window else { return false }
        if let responder = window.firstResponder, responder is NSTextView || responder is NSTextField {
            return false
        }

        var flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        // Pfeil- und Funktionstasten setzen .function/.numericPad; diese
        // Modifier dürfen die Navigation nicht blockieren.
        flags.subtract([.shift, .function, .numericPad, .capsLock])

        // Zoomen über die Zeichen statt über Menü-Kürzel: „+“ und „=“
        // liegen je nach Tastaturbelegung auf verschiedenen Tasten.
        if event.modifierFlags.contains(.command),
           flags.subtracting([.command]).isEmpty,
           let characters = event.charactersIgnoringModifiers {
            if characters == "+" || characters == "=" {
                onKeyAction?(.zoomIn)
                return true
            }
            if characters == "-" || characters == "_" {
                onKeyAction?(.zoomOut)
                return true
            }
        }

        // Zurück/Vorwärts unabhängig von der Tastaturbelegung (⌥⌘←/→).
        if event.modifierFlags.contains([.command, .option]) {
            let remaining = flags.subtracting([.command, .option])
            if remaining.isEmpty {
                switch event.specialKey {
                case .leftArrow:
                    onKeyAction?(.back)
                    return true
                case .rightArrow:
                    onKeyAction?(.forward)
                    return true
                default:
                    break
                }
            }
        }

        guard flags.isEmpty else { return false }

        switch event.specialKey {
        case .rightArrow:
            onKeyAction?(.nextPage)
            return true
        case .leftArrow:
            onKeyAction?(.previousPage)
            return true
        case .pageDown:
            onKeyAction?(.nextPage)
            return true
        case .pageUp:
            onKeyAction?(.previousPage)
            return true
        case .home:
            onKeyAction?(.firstPage)
            return true
        case .end:
            onKeyAction?(.lastPage)
            return true
        default:
            break
        }

        guard let characters = event.charactersIgnoringModifiers else { return false }
        if characters == " " {
            onKeyAction?(event.modifierFlags.contains(.shift) ? .previousPage : .nextPage)
            return true
        }
        if characters == "\u{1b}" {
            onKeyAction?(.escape)
            return true
        }
        return false
    }
}
