import Foundation

/// Merkt sich pro PDF die zuletzt gelesene Seite.
public struct ReadingPositionStore {
    public struct Position: Codable, Equatable {
        public var page: Int
        public var date: Date

        public init(page: Int, date: Date = Date()) {
            self.page = page
            self.date = date
        }

        /// Fehlt das Datum, gilt der Eintrag als alt (fällt beim Aufräumen zuerst weg), bleibt aber lesbar.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            page = try container.decode(Int.self, forKey: .page)
            date = (try? container.decode(Date.self, forKey: .date)) ?? .distantPast
        }
    }

    public static let defaultKey = "readingPositions"

    private let defaults: UserDefaults
    private let key: String
    public let maximumCount: Int

    public init(defaults: UserDefaults = .standard,
                key: String = ReadingPositionStore.defaultKey,
                maximumCount: Int = 300) {
        self.defaults = defaults
        self.key = key
        self.maximumCount = max(1, maximumCount)
    }

    public func page(for url: URL) -> Int? {
        positions()[Self.pathKey(for: url)]?.page
    }

    public func setPage(_ page: Int, for url: URL, date: Date = Date()) {
        guard page >= 0 else { return }
        var all = positions()
        all[Self.pathKey(for: url)] = Position(page: page, date: date)

        if all.count > maximumCount {
            let oldestFirst = all.sorted { $0.value.date < $1.value.date }
            let excess = all.count - maximumCount
            for entry in oldestFirst.prefix(excess) {
                all.removeValue(forKey: entry.key)
            }
        }
        store(all)
    }

    public func removePage(for url: URL) {
        var all = positions()
        all.removeValue(forKey: Self.pathKey(for: url))
        store(all)
    }

    public func clear() {
        defaults.removeObject(forKey: key)
    }

    private func positions() -> [String: Position] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([String: Lenient<Position>].self, from: data) else {
            return [:]
        }
        return decoded.compactMapValues(\.value)
    }

    private func store(_ positions: [String: Position]) {
        guard !positions.isEmpty else {
            defaults.removeObject(forKey: key)
            return
        }
        if let data = try? JSONEncoder().encode(positions) {
            defaults.set(data, forKey: key)
        }
    }

    private static func pathKey(for url: URL) -> String {
        url.standardizedFileURL.path
    }
}
