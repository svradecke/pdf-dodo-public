import Foundation

/// Ein Eintrag in der Liste „Zuletzt geöffnet“.
public struct RecentDocument: Codable, Identifiable, Hashable {
    public var path: String
    public var title: String
    public var lastOpened: Date

    public var id: String { path }
    public var url: URL { URL(fileURLWithPath: path) }
    public var fileName: String { url.lastPathComponent }
    public var folderName: String { url.deletingLastPathComponent().lastPathComponent }

    public init(path: String, title: String, lastOpened: Date = Date()) {
        self.path = path
        self.title = title
        self.lastOpened = lastOpened
    }

    public init(url: URL, title: String, lastOpened: Date = Date()) {
        self.init(path: url.standardizedFileURL.path, title: title, lastOpened: lastOpened)
    }

    /// Fehlende Felder (ältere oder neuere Fassungen) bekommen Vorgabewerte; nur der Pfad ist Pflicht.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        path = try container.decode(String.self, forKey: .path)
        title = (try? container.decode(String.self, forKey: .title))
            ?? URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        lastOpened = (try? container.decode(Date.self, forKey: .lastOpened)) ?? .distantPast
    }
}

/// Liest jedes Element für sich: Ein beschädigter Eintrag fällt weg, die übrigen bleiben erhalten.
struct Lenient<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

/// Speichert die zuletzt geöffneten PDFs in den Benutzereinstellungen.
public struct RecentDocumentsStore {
    public static let defaultKey = "recentDocuments"

    private let defaults: UserDefaults
    private let key: String
    public let maximumCount: Int

    public init(defaults: UserDefaults = .standard, key: String = RecentDocumentsStore.defaultKey, maximumCount: Int = 12) {
        self.defaults = defaults
        self.key = key
        self.maximumCount = max(1, maximumCount)
    }

    public func load() -> [RecentDocument] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([Lenient<RecentDocument>].self, from: data).compactMap(\.value) else {
            return []
        }
        var seen = Set<String>()
        let unique = decoded.filter { seen.insert($0.path).inserted }
        return Array(unique.prefix(maximumCount))
    }

    /// Fügt ein Dokument hinzu (oder zieht es nach vorn) und gibt die neue Liste zurück.
    @discardableResult
    public func add(_ url: URL, title: String?, date: Date = Date()) -> [RecentDocument] {
        let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resolvedTitle = trimmedTitle.isEmpty
            ? url.deletingPathExtension().lastPathComponent
            : trimmedTitle
        let entry = RecentDocument(url: url, title: resolvedTitle, lastOpened: date)
        var documents = load().filter { $0.path != entry.path }
        documents.insert(entry, at: 0)
        if documents.count > maximumCount {
            documents = Array(documents.prefix(maximumCount))
        }
        store(documents)
        return documents
    }

    @discardableResult
    public func remove(path: String) -> [RecentDocument] {
        let documents = load().filter { $0.path != path }
        store(documents)
        return documents
    }

    @discardableResult
    public func clear() -> [RecentDocument] {
        defaults.removeObject(forKey: key)
        return []
    }

    private func store(_ documents: [RecentDocument]) {
        guard !documents.isEmpty else {
            defaults.removeObject(forKey: key)
            return
        }
        if let data = try? JSONEncoder().encode(documents) {
            defaults.set(data, forKey: key)
        }
    }
}
