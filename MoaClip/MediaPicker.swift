import PhotosUI
import SwiftUI

/// PHPicker runs out of process and needs no photo-library permission,
/// which makes it the right picker for an App Clip.
struct MediaPicker: UIViewControllerRepresentable {
    var onPick: ([PHPickerResult]) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.selectionLimit = 0
        // Default selection, not `.ordered`: ordered selection turns off swipe-to-select,
        // and guests should be able to drag across photos like in the Photos app.
        // Order doesn't matter — the host files photos by capture time.
        configuration.selection = .default
        configuration.filter = .any(of: [.images, .livePhotos, .videos])
        // Keep originals (HEIC, full metadata) instead of transcoding to JPEG.
        configuration.preferredAssetRepresentationMode = .current

        let controller = PHPickerViewController(configuration: configuration)
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPick: ([PHPickerResult]) -> Void

        init(onPick: @escaping ([PHPickerResult]) -> Void) {
            self.onPick = onPick
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            onPick(results)
        }
    }
}
