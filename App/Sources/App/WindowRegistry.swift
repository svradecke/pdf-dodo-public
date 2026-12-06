import AppKit

/// Hält das Hauptfenster für Einstellungen wie „Fenster zurücksetzen“
/// und kapselt das Merken von Größe und Position.
@MainActor
final class WindowRegistry {
    static let shared = WindowRegistry()

    /// Alte Ablage von AppKit/SwiftUI; wird nicht mehr verwendet.
    nonisolated static let legacyFrameDefaultsKey = "NSWindow Frame reader"
    nonisolated static let defaultContentSize = NSSize(width: 1180, height: 800)

    weak var mainWindow: NSWindow?

    nonisolated static var remembersFrame: Bool {
        UserDefaults.standard.object(forKey: PreferenceKey.rememberWindowFrame) as? Bool ?? true
    }

    func saveCurrentFrame() {
        guard Self.remembersFrame, let window = mainWindow else { return }
        UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: PreferenceKey.windowFrame)
        UserDefaults.standard.synchronize()
    }

    func forgetSavedFrame() {
        UserDefaults.standard.removeObject(forKey: PreferenceKey.windowFrame)
        UserDefaults.standard.removeObject(forKey: Self.legacyFrameDefaultsKey)
    }

    /// Setzt Größe und Position auf die Standardwerte zurück.
    func resetWindow() {
        guard let window = mainWindow else { return }
        window.setContentSize(Self.defaultContentSize)
        window.center()
        if Self.remembersFrame {
            saveCurrentFrame()
        }
    }
}
