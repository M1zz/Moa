import Foundation
import Observation
#if DEBUG
import Photos
#endif

@MainActor
@Observable
final class EventStore {
    private(set) var events: [HostedEvent] = []

    private let fileURL: URL

    init() {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("events.json")
        load()
    }

    func event(id: String) -> HostedEvent? {
        events.first { $0.id == id }
    }

    // MARK: Lifecycle

    /// - Parameter makesAlbum: Also gather the photos into an album named after the event.
    ///   Either way they land in the library at the date they were taken.
    func createEvent(name: String, makesAlbum: Bool = true) async throws -> HostedEvent {
        guard await PhotoLibraryService.requestAccess() else { throw PhotoLibraryError.accessDenied }

        // An album is nice to have; importing still works without one (e.g. limited access).
        let albumID = makesAlbum ? try? await PhotoLibraryService.createAlbum(named: name) : nil

        let event = HostedEvent(
            id: UUID().uuidString,
            name: name,
            createdAt: .now,
            albumIdentifier: albumID,
            receivedCount: 0,
            lastReceivedAt: nil,
            uploaders: [:],
            receivedAssetIDs: []
        )
        events.insert(event, at: 0)
        save()
        return event
    }

    /// Removes the event from this device only. Photos already imported stay in the library.
    func delete(at offsets: IndexSet) {
        events = events.enumerated()
            .filter { !offsets.contains($0.offset) }
            .map(\.element)
        save()
    }

    func recordImport(eventID: String, assetID: String?, uploader: String?) {
        guard let index = events.firstIndex(where: { $0.id == eventID }) else { return }
        events[index].receivedCount += 1
        events[index].lastReceivedAt = .now
        if let assetID {
            events[index].receivedAssetIDs = (events[index].receivedAssetIDs ?? []) + [assetID]
        }
        if let assetID, let uploader, !uploader.isEmpty {
            var uploaders = events[index].uploaders ?? [:]
            uploaders[assetID] = uploader
            events[index].uploaders = uploaders
        }
        save()
    }


    #if DEBUG
    /// `-moa-screenshots`: fills the list with sample events and puts the library's photos into
    /// the first event's album, so App Store screenshots show a lived-in app.
    func seedForScreenshots() async -> HostedEvent? {
        guard await PhotoLibraryService.requestAccess() else { return nil }
        // Sample names follow the app's language so each locale's screenshots read naturally.
        let sample = ScreenshotSamples.current
        let mainName = sample.events[0]
        let albumID = try? await PhotoLibraryService.createAlbum(named: mainName)
        let fetched = PHAsset.fetchAssets(with: .image, options: nil)
        let assets = (0..<fetched.count).map { fetched.object(at: $0) }
        if let albumID,
           let album = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [albumID], options: nil).firstObject {
            try? await PHPhotoLibrary.shared().performChanges {
                PHAssetCollectionChangeRequest(for: album)?.addAssets(assets as NSArray)
            }
        }
        let names = sample.people
        var uploaders: [String: String] = [:]
        for (index, asset) in assets.enumerated() {
            uploaders[asset.localIdentifier] = names[index % names.count]
        }
        let now = Date.now
        let main = HostedEvent(
            id: UUID().uuidString, name: mainName, createdAt: now, albumIdentifier: albumID,
            receivedCount: assets.count, lastReceivedAt: now.addingTimeInterval(-120), uploaders: uploaders,
            receivedAssetIDs: assets.map(\.localIdentifier)
        )
        func past(_ name: String, days: Double, count: Int) -> HostedEvent {
            let date = now.addingTimeInterval(-days * 86_400)
            return HostedEvent(id: UUID().uuidString, name: name, createdAt: date, albumIdentifier: nil,
                               receivedCount: count, lastReceivedAt: date.addingTimeInterval(7_200), uploaders: nil,
                               receivedAssetIDs: nil)
        }
        events = [
            main,
            past(sample.events[1], days: 9, count: 128),
            past(sample.events[2], days: 16, count: 47),
            past(sample.events[3], days: 31, count: 86),
            past(sample.events[4], days: 58, count: 312),
        ]
        save()
        return main
    }
    #endif

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let decoded = try? JSONCoding.decoder.decode([HostedEvent].self, from: data) else {
            // 못 읽은 원본을 옆에 남긴다 — 빈 목록으로 시작해 다음 저장이 덮어써도 되찾을 수 있게
            try? FileManager.default.copyItem(at: fileURL, to: fileURL.appendingPathExtension("unreadable"))
            return
        }
        events = decoded
    }

    private func save() {
        guard let data = try? JSONCoding.encoder.encode(events) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
