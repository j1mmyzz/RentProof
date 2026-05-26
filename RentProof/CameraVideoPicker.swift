import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct CameraVideoPicker: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    let onVideoPicked: (URL) -> Void

    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(onVideoPicked: onVideoPicked, dismiss: dismiss)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.mediaTypes = [UTType.movie.identifier]
        picker.videoQuality = .typeMedium
        if sourceType == .camera {
            picker.cameraCaptureMode = .video
        }
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onVideoPicked: (URL) -> Void
        private let dismiss: DismissAction

        init(onVideoPicked: @escaping (URL) -> Void, dismiss: DismissAction) {
            self.onVideoPicked = onVideoPicked
            self.dismiss = dismiss
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let url = info[.mediaURL] as? URL {
                onVideoPicked(url)
            }
            dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            dismiss()
        }
    }
}
