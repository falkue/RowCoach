import Foundation
import UIKit

/// Selfie nach dem Training (Falk 30.11.2026): ein Foto je Fahrt als JPEG unter Application Support/WorkoutPhotos/
/// <Fahrt-ID>.jpg. Bewusst nicht in SwiftData (Verlauf bleibt klein, Schema unverändert) und nicht in der
/// Synchronisation: Das Foto bleibt auf diesem Gerät (und in dessen Backup). Wird mit der Fahrt gelöscht.
enum WorkoutPhotoStore {
    static let maxPixel: CGFloat = 1600

    static var directory: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("WorkoutPhotos", isDirectory: true)
    }

    private static func fileURL(_ id: UUID) -> URL? {
        directory?.appendingPathComponent("\(id.uuidString).jpg")
    }

    /// Datei des Fotos, falls es eines gibt
    static func url(for id: UUID) -> URL? {
        guard let u = fileURL(id), FileManager.default.fileExists(atPath: u.path) else { return nil }
        return u
    }

    static func image(for id: UUID) -> UIImage? {
        url(for: id).flatMap { UIImage(contentsOfFile: $0.path) }
    }

    /// Verkleinert (längste Seite 1600 px) und als JPEG speichern; true bei Erfolg
    @discardableResult
    static func save(_ image: UIImage, for id: UUID) -> Bool {
        guard let dir = directory, let dest = fileURL(id) else { return false }
        let longest = max(image.size.width, image.size.height)
        let scale = longest > maxPixel ? maxPixel / longest : 1
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))   // berücksichtigt die Ausrichtung des Kamerabilds
        }
        guard let data = resized.jpegData(compressionQuality: 0.8) else { return false }
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try data.write(to: dest, options: [.atomic, .completeFileProtection])
            return true
        } catch {
            return false
        }
    }

    static func delete(for id: UUID) {
        guard let u = fileURL(id) else { return }
        try? FileManager.default.removeItem(at: u)
    }

    /// Kamera vorhanden. Der Simulator meldet eine Attrappe, deren Auslöser nichts tut und die hängen bleibt → aus.
    static var cameraAvailable: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return UIImagePickerController.isSourceTypeAvailable(.camera)
        #endif
    }
}
