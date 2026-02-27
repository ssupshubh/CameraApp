import SwiftUI
import AVFoundation

/// UIViewRepresentable that wraps AVCaptureVideoPreviewLayer for live camera display.
/// Forces landscape orientation for the camera feed.
struct CameraPreviewView: UIViewRepresentable {

    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        view.backgroundColor = .black
        view.clipsToBounds = true

        // Force landscape rotation on the preview connection
        if let connection = view.previewLayer.connection {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
        }

        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        // Re-apply rotation in case the connection was recreated
        if let connection = uiView.previewLayer.connection {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 0
            }
        }
    }

    /// Custom UIView that properly sizes the AVCaptureVideoPreviewLayer.
    class PreviewUIView: UIView {
        override class var layerClass: AnyClass {
            AVCaptureVideoPreviewLayer.self
        }

        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}
