import Observation
import Photos
import UIKit

/// The album's photos, read back out of Photos: from its Photos album, or — for albums made
/// without one — from the assets recorded as brought in. Watching the library keeps the grid in
/// step with new arrivals and with anything deleted from the Photos app itself.
@MainActor
@Observable
final class AlbumGallery {
    private(set) var assets: [PHAsset] = []

    private var albumIdentifier: String?
    private var assetIDs: [String] = []
    private var observer: LibraryObserver?

    func start(albumIdentifier: String?, assetIDs: [String]?) {
        self.albumIdentifier = albumIdentifier
        self.assetIDs = assetIDs ?? []
        reload()
        guard observer == nil else { return }
        let observer = LibraryObserver { [weak self] in
            Task { @MainActor in self?.reload() }
        }
        PHPhotoLibrary.shared().register(observer)
        self.observer = observer
    }

    func stop() {
        if let observer {
            PHPhotoLibrary.shared().unregisterChangeObserver(observer)
        }
        observer = nil
    }

    /// New arrivals for an album without a Photos album. The library change can come before the
    /// import is recorded, so the view hands over the recorded ids as they change.
    func update(assetIDs: [String]?) {
        let assetIDs = assetIDs ?? []
        guard assetIDs != self.assetIDs else { return }
        self.assetIDs = assetIDs
        if albumIdentifier == nil { reload() }
    }

    func reload() {
        let options = PHFetchOptions()
        // Newest first: the photo just received is the one the host wants to see.
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

        let result: PHFetchResult<PHAsset>
        if let albumIdentifier {
            guard let album = PHAssetCollection.fetchAssetCollections(
                withLocalIdentifiers: [albumIdentifier], options: nil).firstObject else {
                assets = []
                return
            }
            result = PHAsset.fetchAssets(in: album, options: options)
        } else if !assetIDs.isEmpty {
            result = PHAsset.fetchAssets(withLocalIdentifiers: assetIDs, options: options)
        } else {
            assets = []
            return
        }
        assets = (0..<result.count).map { result.object(at: $0) }
    }
}

private final class LibraryObserver: NSObject, PHPhotoLibraryChangeObserver {
    private let onChange: @Sendable () -> Void

    init(onChange: @escaping @Sendable () -> Void) {
        self.onChange = onChange
    }

    nonisolated func photoLibraryDidChange(_ changeInstance: PHChange) {
        onChange()
    }
}

enum AssetImageLoader {
    /// One image per call; `highQualityFormat` means the callback fires once.
    static func image(for asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true

        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: contentMode,
                options: options
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }
}
