import AppKit
import Combine
import PDFKit
import PdfDodoCore
import UniformTypeIdentifiers

/// Der Zustand eines Tabs im Lesefenster: Dokument, Darstellung, Navigation und Suche.
@MainActor
final class ReaderModel: ObservableObject, Identifiable {
    nonisolated let id = UUID()

    // MARK: Verbindung zu den Tabs (setzt `TabsModel`)

    /// Öffnen-Wunsch aus diesem Tab (Dialog, hineingezogene Dateien).
    var onOpenRequest: (([URL]) -> Void)?
    /// Eine Datei ließ sich nicht öffnen. `true`: Die Tabs haben sich um den Hinweis gekümmert.
    var onOpenFailed: ((ReaderModel, ReaderAlert) -> Bool)?
    var onPasswordCancelled: ((ReaderModel) -> Void)?
    /// Das zuletzt zum Öffnen verlangte PDF, solange es lädt oder auf sein Passwort wartet.
    private var requestedURL: URL?

    // MARK: Dokument

    @Published private(set) var document: PDFDocument?
    @Published private(set) var fileURL: URL?
    @Published private(set) var documentTitle = AppInfo.name
    @Published private(set) var pageCount = 0
    @Published private(set) var currentPageIndex = 0
    @Published private(set) var outlineRows: [OutlineRow] = []
    @Published private(set) var isLoading = false

    /// Das Startfenster (Willkommensseite) bleibt in den ersten Momenten nach dem Start verborgen: Startet die App
    /// mit einem Doppelklick auf ein PDF, trifft der Öffnen-Auftrag erst nach dem Fenster ein, und die Willkommensseite
    /// würde kurz aufblitzen. Sie erscheint nach `startupGrace`, es sei denn, ein PDF wird gerade geladen.
    @Published private(set) var suppressWelcome = true
    private var startupOpenPending = false
    private static let startupGrace: Duration = .milliseconds(450)

    @Published var alert: ReaderAlert?
    @Published var passwordRequest: PasswordRequest?
    @Published var passwordError: String?

    // MARK: Darstellung

    @Published var layout: PageLayout {
        didSet {
            guard oldValue != layout else { return }
            UserDefaults.standard.set(layout.rawValue, forKey: PreferenceKey.layout)
            adapter.setLayout(layout)
        }
    }

    @Published var zoomMode: ZoomMode {
        didSet {
            guard oldValue != zoomMode else { return }
            UserDefaults.standard.set(zoomMode.rawValue, forKey: PreferenceKey.zoomMode)
            adapter.setZoomMode(zoomMode)
        }
    }

    @Published private(set) var zoomPercent = 100

    @Published var showsSidebar: Bool {
        didSet {
            guard oldValue != showsSidebar else { return }
            UserDefaults.standard.set(showsSidebar, forKey: PreferenceKey.sidebarVisible)
        }
    }

    @Published var sidebarTab: SidebarTab = .pages

    @Published var background: ReaderBackground {
        didSet {
            guard oldValue != background else { return }
            UserDefaults.standard.set(background.rawValue, forKey: PreferenceKey.background)
            adapter.setBackground(background)
        }
    }

    // MARK: Oberfläche

    @Published var isReadingMode = false
    @Published var isSearchVisible = false
    @Published var isGoToPageVisible = false
    @Published var isDropTargeted = false

    // MARK: Suche

    @Published var searchText = "" {
        didSet {
            guard oldValue != searchText else { return }
            scheduleSearch()
        }
    }

    @Published private(set) var searchResults: [PDFSelection] = []
    @Published private(set) var searchResultIndex: Int?
    @Published private(set) var isSearching = false
    @Published var searchFocusRequest = 0

    // MARK: Zuletzt geöffnet

    @Published private(set) var recents: [RecentDocument] = []

    // MARK: Navigation

    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false

    // MARK: Intern

    let adapter = PDFViewAdapter()

    private let recentStore = RecentDocumentsStore()
    private let positionStore = ReadingPositionStore()
    private var history: [Int] = []
    private var historyIndex = -1
    private var searchGeneration = 0
    private var searchTask: Task<Void, Never>?
    private var lastSavedPage = -1

    init() {
        let defaults = UserDefaults.standard
        layout = PageLayout(rawValue: defaults.string(forKey: PreferenceKey.layout) ?? "") ?? .single
        zoomMode = .fitPage
        if let savedZoom = ZoomMode(rawValue: defaults.string(forKey: PreferenceKey.zoomMode) ?? ""),
           savedZoom != .custom {
            zoomMode = savedZoom
        }
        showsSidebar = defaults.object(forKey: PreferenceKey.sidebarVisible) as? Bool ?? true
        background = ReaderBackground(rawValue: defaults.string(forKey: PreferenceKey.background) ?? "") ?? .system
        recents = recentStore.load()

        adapter.setBackground(background)
        adapter.setLayout(layout)
        adapter.onPageChanged = { [weak self] index in
            self?.didChangePage(index)
        }
        adapter.onScaleChanged = { [weak self] scale, userInitiated in
            self?.didChangeScale(scale, userInitiated: userInitiated)
        }
        adapter.onKeyAction = { [weak self] action in
            self?.handleKeyAction(action)
        }

        Task { [weak self] in
            try? await Task.sleep(for: Self.startupGrace)
            guard let self, !self.startupOpenPending else { return }
            self.suppressWelcome = false
        }
    }

    // MARK: - Abgeleitete Werte

    var hasDocument: Bool { document != nil }

    var windowTitle: String { hasDocument ? documentTitle : AppInfo.name }

    /// Die Datei, für die dieser Tab steht (offen, im Laden oder vor der Passwortabfrage).
    var representedURL: URL? { requestedURL ?? fileURL?.standardizedFileURL }

    /// Ein leerer Tab kann ein PDF aufnehmen, ohne dass etwas verloren geht.
    var isEmpty: Bool { document == nil && !isLoading && passwordRequest == nil }

    var tabTitle: String { representedURL?.lastPathComponent ?? AppInfo.name }

    var pageDescription: String {
        layout.localizedPositionDescription(pageIndex: currentPageIndex, pageCount: pageCount)
    }

    var pageLabel: String {
        document?.page(at: currentPageIndex)?.label ?? "\(currentPageIndex + 1)"
    }

    var canGoToPreviousPage: Bool { currentPageIndex > 0 }

    var canGoToNextPage: Bool { currentPageIndex < pageCount - 1 }

    var currentSpread: [Int] {
        layout.spread(containing: currentPageIndex, pageCount: pageCount)
    }

    var readingProgress: Double {
        guard pageCount > 1 else { return 1 }
        return Double(currentPageIndex) / Double(pageCount - 1)
    }

    var searchResultDescription: String? {
        guard !searchResults.isEmpty else { return nil }
        let index = (searchResultIndex ?? 0) + 1
        return L10n.f("%d von %d", index, searchResults.count)
    }

    // MARK: - Öffnen

    func showOpenPanel() {
        NSApplication.shared.activate()
        let panel = NSOpenPanel()
        panel.title = L10n.t("PDF öffnen")
        panel.prompt = L10n.t("Öffnen")
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        if panel.runModal() == .OK, !panel.urls.isEmpty {
            onOpenRequest?(panel.urls)
        }
    }

    func open(_ url: URL) {
        guard url.isFileURL else { return }
        let standardized = url.standardizedFileURL
        if let fileURL, fileURL.standardizedFileURL == standardized, document != nil {
            return
        }

        requestedURL = standardized
        isLoading = true
        if suppressWelcome { startupOpenPending = true }
        Task {
            let loaded = await Self.loadDocument(at: standardized)
            isLoading = false
            defer {
                // Auch bei Fehler oder Passwortabfrage: Nach dem Start-Öffnen darf die Willkommensseite wieder erscheinen.
                startupOpenPending = false
                suppressWelcome = false
            }

            guard let loaded else {
                requestedURL = nil
                let failure = ReaderAlert(
                    title: L10n.t("PDF konnte nicht geöffnet werden"),
                    message: L10n.f("„%@“ ist keine gültige PDF-Datei oder kann nicht gelesen werden.", standardized.lastPathComponent)
                )
                if onOpenFailed?(self, failure) != true {
                    alert = failure
                }
                return
            }

            if loaded.isLocked {
                passwordError = nil
                passwordRequest = PasswordRequest(
                    document: loaded,
                    url: standardized,
                    title: Self.title(for: loaded, url: standardized)
                )
                return
            }

            install(loaded, at: standardized)
        }
    }

    func handleDroppedURLs(_ urls: [URL]) {
        let pdfs = urls.filter { $0.pathExtension.lowercased() == "pdf" }
        let wanted = pdfs.isEmpty ? Array(urls.prefix(1)) : pdfs
        guard !wanted.isEmpty else { return }
        onOpenRequest?(wanted)
    }

    private func install(_ document: PDFDocument, at url: URL) {
        self.document = document
        fileURL = url
        requestedURL = nil
        pageCount = document.pageCount
        documentTitle = Self.title(for: document, url: url)
        outlineRows = OutlineRow.rows(from: document)
        sidebarTab = .pages

        isReadingMode = false

        adapter.setDocument(document)
        adapter.setLayout(layout)
        adapter.setBackground(background)
        adapter.setZoomMode(zoomMode)
        adapter.setHighlightedSelections([])

        resetHistory()
        let startPage = min(max(positionStore.page(for: url) ?? 0, 0), max(document.pageCount - 1, 0))
        lastSavedPage = -1
        goToPage(startPage, recordHistory: false)
        lastSavedPage = startPage

        searchText = ""
        isSearchVisible = false
        recents = recentStore.add(url, title: documentTitle)

        let percent = ZoomMath.percent(from: adapter.pdfView.scaleFactor)
        zoomPercent = percent

    }

    // MARK: Drucken

    /// Zeigt den Druckdialog von macOS. Das Dokument wird dabei nur gelesen. Verbietet das PDF selbst den Druck
    /// (Kennwortschutz mit Einschränkungen), bleibt es bei einem Hinweis.
    func printDocument() {
        guard let document else { return }
        guard document.allowsPrinting else {
            alert = ReaderAlert(
                title: L("Drucken nicht erlaubt", "Printing Not Allowed"),
                message: L("Dieses PDF ist so geschützt, dass es nicht gedruckt werden darf.",
                           "This PDF is protected so that it may not be printed.")
            )
            return
        }
        let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
        guard let operation = document.printOperation(for: info, scalingMode: .pageScaleDownToFit, autoRotate: true) else {
            alert = ReaderAlert(
                title: L("Drucken nicht möglich", "Cannot Print"),
                message: L("Für dieses PDF ließ sich kein Druckauftrag anlegen.",
                           "No print job could be created for this PDF.")
            )
            return
        }
        operation.jobTitle = fileURL?.deletingPathExtension().lastPathComponent ?? documentTitle
        operation.printPanel.options.formUnion([.showsPaperSize, .showsOrientation, .showsScaling, .showsPreview])
        if let window = adapter.pdfView.window {
            operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
        } else {
            operation.run()
        }
    }

    func unlock(withPassword password: String) {
        guard let request = passwordRequest else { return }
        guard request.document.unlock(withPassword: password) else {
            passwordError = L10n.t("Das Passwort ist nicht korrekt.")
            return
        }
        passwordRequest = nil
        passwordError = nil
        install(request.document, at: request.url)
    }

    func cancelPasswordPrompt() {
        passwordRequest = nil
        passwordError = nil
        requestedURL = nil
        if document == nil {
            onPasswordCancelled?(self)
        }
    }

    // MARK: - Tabs

    /// Hintergrund, Seitenleiste und Lesemodus gelten für das ganze Fenster.
    func adoptWindowSettings(from other: ReaderModel) {
        background = other.background
        showsSidebar = other.showsSidebar
        isReadingMode = other.isReadingMode && hasDocument
    }

    /// Der Tab wird geschlossen: laufende Arbeit abbrechen.
    func discard() {
        searchTask?.cancel()
        searchTask = nil
    }

    private static func loadDocument(at url: URL) async -> PDFDocument? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let document = PDFDocument(url: url)
                continuation.resume(returning: document)
            }
        }
    }

    private static func title(for document: PDFDocument, url: URL) -> String {
        if let attributes = document.documentAttributes,
           let title = attributes[PDFDocumentAttribute.titleAttribute] as? String,
           !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return title
        }
        return url.deletingPathExtension().lastPathComponent
    }

    // MARK: - Zuletzt geöffnet

    func reloadRecents() {
        recents = recentStore.load()
    }

    func removeRecent(_ recent: RecentDocument) {
        recents = recentStore.remove(path: recent.path)
    }

    func clearRecents() {
        recents = recentStore.clear()
    }

    // MARK: - Seiten

    func goToPage(_ index: Int, recordHistory: Bool = true) {
        guard pageCount > 0 else { return }
        let target = min(max(index, 0), pageCount - 1)
        if recordHistory {
            pushHistory(target)
        }
        adapter.goToPage(target)
        if currentPageIndex != target {
            currentPageIndex = target
        }
        savePositionIfNeeded()
    }

    func goToNextPage() {
        guard pageCount > 0 else { return }
        goToPage(layout.nextSpreadStart(after: currentPageIndex, pageCount: pageCount))
    }

    func goToPreviousPage() {
        guard pageCount > 0 else { return }
        goToPage(layout.previousSpreadStart(before: currentPageIndex, pageCount: pageCount))
    }

    func goToFirstPage() {
        goToPage(0)
    }

    func goToLastPage() {
        goToPage(max(pageCount - 1, 0))
    }

    func jump(toPageNumber number: Int) {
        goToPage(number - 1)
    }

    func goBack() {
        guard canGoBack else { return }
        historyIndex -= 1
        let page = history[historyIndex]
        goToPage(page, recordHistory: false)
        updateHistoryFlags()
    }

    func goForward() {
        guard canGoForward else { return }
        historyIndex += 1
        let page = history[historyIndex]
        goToPage(page, recordHistory: false)
        updateHistoryFlags()
    }

    // MARK: - Zoom

    func setZoomMode(_ mode: ZoomMode) {
        zoomMode = mode
    }

    func zoomIn() {
        adapter.zoom(by: 1.25)
    }

    func zoomOut() {
        adapter.zoom(by: 0.8)
    }

    // MARK: - Seitenleiste, Lesemodus

    func toggleSidebar() {
        if isReadingMode {
            exitReadingMode()
            return
        }
        showsSidebar.toggle()
    }

    func toggleReadingMode() {
        if isReadingMode {
            exitReadingMode()
        } else {
            enterReadingMode()
        }
    }

    func enterReadingMode() {
        guard hasDocument, !isReadingMode else { return }
        isSearchVisible = false
        isReadingMode = true
    }

    func exitReadingMode() {
        guard isReadingMode else { return }
        isReadingMode = false
    }

    // MARK: - Suche

    func showSearch() {
        if isReadingMode {
            exitReadingMode()
        }
        isSearchVisible = true
        searchFocusRequest += 1
    }

    func toggleSearch() {
        if isSearchVisible {
            closeSearch()
        } else {
            showSearch()
        }
    }

    func closeSearch() {
        isSearchVisible = false
        searchText = ""
        clearSearch()
    }

    func nextSearchResult() {
        guard !searchResults.isEmpty else { return }
        let next = ((searchResultIndex ?? -1) + 1) % searchResults.count
        showSearchResult(at: next)
    }

    func previousSearchResult() {
        guard !searchResults.isEmpty else { return }
        let current = searchResultIndex ?? 0
        let previous = (current - 1 + searchResults.count) % searchResults.count
        showSearchResult(at: previous)
    }

    private func showSearchResult(at index: Int) {
        guard searchResults.indices.contains(index) else { return }
        searchResultIndex = index
        let selection = searchResults[index]
        adapter.setCurrentSelection(selection)
        adapter.go(to: selection)
    }

    private func scheduleSearch() {
        searchGeneration += 1
        let generation = searchGeneration
        searchTask?.cancel()

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let document, !query.isEmpty else {
            clearSearch()
            return
        }

        isSearching = true
        searchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled else { return }
            let results = await SearchService.find(query, in: document)
            guard !Task.isCancelled, let self, generation == self.searchGeneration else { return }
            self.applySearchResults(results)
        }
    }

    private func applySearchResults(_ results: [PDFSelection]) {
        searchResults = results
        searchResultIndex = results.isEmpty ? nil : 0
        isSearching = false
        adapter.setHighlightedSelections(results)

        if let first = results.first {
            adapter.setCurrentSelection(first)
            adapter.go(to: first)
        } else {
            adapter.setCurrentSelection(nil)
        }
    }

    private func clearSearch() {
        searchResults = []
        searchResultIndex = nil
        isSearching = false
        adapter.setHighlightedSelections([])
        adapter.setCurrentSelection(nil)
    }

    // MARK: - Tastatur

    private func handleKeyAction(_ action: PDFViewAdapter.KeyAction) {
        switch action {
        case .nextPage:
            goToNextPage()
        case .previousPage:
            goToPreviousPage()
        case .firstPage:
            goToFirstPage()
        case .lastPage:
            goToLastPage()
        case .back:
            goBack()
        case .forward:
            goForward()
        case .zoomIn:
            zoomIn()
        case .zoomOut:
            zoomOut()
        case .escape:
            if isSearchVisible {
                closeSearch()
            } else if isGoToPageVisible {
                isGoToPageVisible = false
            } else if isReadingMode {
                exitReadingMode()
            }
        }
    }

    // MARK: - Beobachtung der PDF-Ansicht

    private func didChangePage(_ index: Int) {
        guard index >= 0 else { return }
        if currentPageIndex != index {
            currentPageIndex = index
        }
        savePositionIfNeeded()
    }

    private func didChangeScale(_ scale: CGFloat, userInitiated: Bool) {
        let percent = ZoomMath.percent(from: scale)
        if zoomPercent != percent {
            zoomPercent = percent
        }
        if userInitiated, zoomMode != .custom {
            zoomMode = .custom
        }
    }

    private func savePositionIfNeeded() {
        guard let fileURL, pageCount > 0 else { return }
        guard currentPageIndex != lastSavedPage else { return }
        lastSavedPage = currentPageIndex
        positionStore.setPage(currentPageIndex, for: fileURL)
    }

    // MARK: - Verlauf

    private func pushHistory(_ index: Int) {
        if historyIndex >= 0, historyIndex < history.count, history[historyIndex] == index {
            updateHistoryFlags()
            return
        }
        if historyIndex + 1 < history.count {
            history.removeSubrange((historyIndex + 1)..<history.count)
        }
        history.append(index)
        if history.count > 80 {
            history.removeFirst(history.count - 80)
        }
        historyIndex = history.count - 1
        updateHistoryFlags()
    }

    private func resetHistory() {
        history = []
        historyIndex = -1
        updateHistoryFlags()
    }

    private func updateHistoryFlags() {
        canGoBack = historyIndex > 0
        canGoForward = historyIndex >= 0 && historyIndex < history.count - 1
    }
}

// MARK: - Suche im Hintergrund

private enum SearchService {
    private static let queue = DispatchQueue(label: "de.vanradecke.pdf-dodo.search", qos: .userInitiated)

    static func find(_ query: String, in document: PDFDocument) async -> [PDFSelection] {
        let box = UncheckedSendable(document)
        let result = await withCheckedContinuation { (continuation: CheckedContinuation<UncheckedSendable<[PDFSelection]>, Never>) in
            queue.async {
                let options: NSString.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
                let selections = box.value.findString(query, withOptions: options)
                continuation.resume(returning: UncheckedSendable(selections))
            }
        }
        return result.value
    }
}
