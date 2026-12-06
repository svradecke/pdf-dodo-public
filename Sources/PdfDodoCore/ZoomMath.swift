import CoreGraphics
import Foundation

/// Reine Rechenhilfen für den Zoom – unabhängig von PDFKit testbar.
public enum ZoomMath {
    public static let minimumScale: CGFloat = 0.08
    public static let maximumScale: CGFloat = 12

    /// Skalierung, bei der der Inhalt exakt in die verfügbare Breite passt.
    public static func fitWidthScale(contentWidth: CGFloat, availableWidth: CGFloat) -> CGFloat? {
        guard contentWidth > 0, availableWidth > 0, contentWidth.isFinite, availableWidth.isFinite else {
            return nil
        }
        return clamped(availableWidth / contentWidth)
    }

    public static func clamped(_ scale: CGFloat,
                               minimum: CGFloat = minimumScale,
                               maximum: CGFloat = maximumScale) -> CGFloat {
        guard scale.isFinite else { return 1 }
        return min(max(scale, minimum), maximum)
    }

    /// Zoomstufe in Prozent, für die Anzeige im Bedienfeld.
    public static func percent(from scale: CGFloat) -> Int {
        let value = clamped(scale) * 100
        return Int(value.rounded())
    }
}
