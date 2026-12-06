import Foundation

/// Reihenfolge und Auswahl der Tabs im Lesefenster. Es gibt immer mindestens einen Tab – der letzte wird nicht
/// geschlossen, sondern das Fenster.
public struct TabList<ID: Hashable> {
    public private(set) var ids: [ID]
    public private(set) var selected: ID

    public init(_ first: ID) {
        ids = [first]
        selected = first
    }

    public var count: Int { ids.count }

    /// Hängt einen Tab hinten an und wählt ihn aus. Ein schon vorhandener wird nur ausgewählt.
    public mutating func append(_ id: ID) {
        if !ids.contains(id) { ids.append(id) }
        selected = id
    }

    public mutating func select(_ id: ID) {
        guard ids.contains(id) else { return }
        selected = id
    }

    /// Nach dem letzten Tab geht es wieder beim ersten weiter.
    public mutating func selectNext() {
        step(by: 1)
    }

    public mutating func selectPrevious() {
        step(by: -1)
    }

    private mutating func step(by offset: Int) {
        guard let index = ids.firstIndex(of: selected) else { return }
        selected = ids[(index + offset + ids.count) % ids.count]
    }

    /// Schließt einen Tab. War er ausgewählt, rückt der rechte Nachbar nach, beim letzten Tab der linke.
    /// Liefert `false`, wenn nichts geschlossen wurde (unbekannt oder der einzige Tab).
    @discardableResult
    public mutating func close(_ id: ID) -> Bool {
        guard ids.count > 1, let index = ids.firstIndex(of: id) else { return false }
        ids.remove(at: index)
        if selected == id {
            selected = ids[min(index, ids.count - 1)]
        }
        return true
    }
}
