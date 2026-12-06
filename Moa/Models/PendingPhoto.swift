import Foundation

/// Something a guest or member sent that is waiting to be looked at. It stays inside the app
/// until the user puts it in Photos — or marks it "don't accept", and then it never gets there.
/// Anyone with the QR can send, so nothing reaches the library unseen.
struct PendingPhoto: Codable, Identifiable, Hashable {
    let id: String
    var uploader: String?
    var capturedAt: Date?
    var location: CaptureLocation?
    /// File names inside this item's folder (`PendingFiles`).
    var photo: String?
    var pairedVideo: String?
    var video: String?
    var receivedAt: Date
    /// Marked "don't accept": left out, and thrown away, when the rest goes to Photos.
    var declined: Bool

    var isVideo: Bool { photo == nil && video != nil }
}

/// Where waiting items live: Application Support/pending/<event>/<item>/.
enum PendingFiles {
    private static var root: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("pending", isDirectory: true)
    }

    private static func directory(eventID: String) -> URL {
        root.appendingPathComponent(eventID, isDirectory: true)
    }

    private static func directory(eventID: String, itemID: String) -> URL {
        directory(eventID: eventID).appendingPathComponent(itemID, isDirectory: true)
    }

    /// Copies the received files in (the caller still owns, and cleans up, its own).
    /// `async` so the copy runs off the main actor: a video can be gigabytes.
    static func stash(
        files: [ResourceKind: URL],
        uploader: String?,
        capturedAt: Date?,
        location: CaptureLocation?,
        eventID: String
    ) async throws -> PendingPhoto {
        guard files[.photo] != nil || files[.video] != nil else { throw PhotoLibraryError.noResources }
        let id = UUID().uuidString
        let directory = directory(eventID: eventID, itemID: id)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        do {
            var names: [ResourceKind: String] = [:]
            for (kind, source) in files {
                // The extension is already cleaned by whoever received it; Photos needs it for the format.
                var name = kind.rawValue
                if !source.pathExtension.isEmpty { name += "." + source.pathExtension }
                try FileManager.default.copyItem(at: source, to: directory.appendingPathComponent(name))
                names[kind] = name
            }
            return PendingPhoto(
                id: id, uploader: uploader, capturedAt: capturedAt, location: location,
                photo: names[.photo], pairedVideo: names[.pairedVideo], video: names[.video],
                receivedAt: .now, declined: false
            )
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    static func url(_ name: String?, of item: PendingPhoto, eventID: String) -> URL? {
        name.map { directory(eventID: eventID, itemID: item.id).appendingPathComponent($0) }
    }

    static func remove(_ item: PendingPhoto, eventID: String) {
        try? FileManager.default.removeItem(at: directory(eventID: eventID, itemID: item.id))
    }

    static func removeAll(eventID: String) {
        try? FileManager.default.removeItem(at: directory(eventID: eventID))
    }
}
