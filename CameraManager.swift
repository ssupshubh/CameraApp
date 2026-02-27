import AVFoundation
import UIKit
import SwiftUI

/// Manages the AVCaptureSession: live preview, custom exposure, zoom/lens switching, photo capture.
/// Designed for Swift 6 concurrency — session runs on a dedicated serial queue.
final class CameraManager: NSObject, @unchecked Sendable {

    // MARK: - Capture Objects

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")
    private var videoInput: AVCaptureDeviceInput?
    private let photoOutput = AVCapturePhotoOutput()

    // MARK: - State

    private(set) var isRunning = false
    private(set) var permissionGranted = false

    /// The last captured photo (set after shutter fires).
    var lastCapturedPhoto: UIImage? = nil
    var onPhotoCaptured: ((UIImage) -> Void)? = nil

    // MARK: - Device Ranges (populated after setup)

    private(set) var minISO: Float = 50
    private(set) var maxISO: Float = 3200
    private(set) var minDuration: CMTime = CMTime(value: 1, timescale: 8000)
    private(set) var maxDuration: CMTime = CMTime(value: 1, timescale: 4)

    // MARK: - Init

    override init() {
        super.init()
    }

    // MARK: - Permission

    func requestPermission() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            permissionGranted = true
            return true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            permissionGranted = granted
            return granted
        default:
            permissionGranted = false
            return false
        }
    }

    // MARK: - Setup

    func configure() {
        sessionQueue.async { [weak self] in
            self?.setupSession()
        }
    }

    private func setupSession() {
        session.beginConfiguration()
        session.sessionPreset = .photo

        // Find the best back camera
        guard let camera = bestCamera() else {
            session.commitConfiguration()
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if session.canAddInput(input) {
                session.addInput(input)
                videoInput = input
            }
        } catch {
            print("⚠️ CameraManager: Failed to create video input: \(error)")
            session.commitConfiguration()
            return
        }

        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }

        session.commitConfiguration()

        // Cache device ranges
        let device = camera
        minISO = device.activeFormat.minISO
        maxISO = device.activeFormat.maxISO
        minDuration = device.activeFormat.minExposureDuration
        maxDuration = device.activeFormat.maxExposureDuration

        // Start running
        session.startRunning()
        isRunning = true
    }

    private func bestCamera() -> AVCaptureDevice? {
        // Try multi-camera devices first (for zoom/lens switching)
        let multiCamTypes: [AVCaptureDevice.DeviceType] = [
            .builtInTripleCamera,
            .builtInDualWideCamera,
            .builtInDualCamera
        ]
        let multiDiscovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: multiCamTypes,
            mediaType: .video,
            position: .back
        )
        // Use a multi-cam device only if it supports custom exposure
        if let multiCam = multiDiscovery.devices.first,
           multiCam.isExposureModeSupported(.custom) {
            return multiCam
        }

        // Fall back to wide-angle camera (supports custom exposure on most iPhones)
        let wideDiscovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera],
            mediaType: .video,
            position: .back
        )
        return wideDiscovery.devices.first
    }

    // MARK: - Exposure (ISO + Shutter Speed)

    /// Set custom ISO. Values outside device range are clamped.
    /// Silently skips if the device doesn't support custom exposure mode.
    func setISO(_ isoValue: Float) {
        guard let device = videoInput?.device,
              device.isExposureModeSupported(.custom) else { return }
        let clamped = min(max(isoValue, device.activeFormat.minISO), device.activeFormat.maxISO)
        let currentDuration = device.exposureDuration

        nonisolated(unsafe) let dev = device
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                dev.setExposureModeCustom(
                    duration: currentDuration,
                    iso: clamped
                )
                dev.unlockForConfiguration()
            } catch {
                print("⚠️ CameraManager: Failed to set ISO: \(error)")
            }
        }
    }

    /// Set custom shutter speed. Pass duration as seconds (e.g., 1/1000 = 0.001).
    /// Silently skips if the device doesn't support custom exposure mode.
    func setShutterSpeed(_ seconds: Double) {
        guard let device = videoInput?.device,
              device.isExposureModeSupported(.custom) else { return }
        let duration = CMTime(value: Int64(seconds * 1_000_000), timescale: 1_000_000)
        let minD = device.activeFormat.minExposureDuration
        let maxD = device.activeFormat.maxExposureDuration
        let clamped = CMTimeClampToRange(duration,
                                          range: CMTimeRange(start: minD, end: maxD))
        let currentISO = device.iso

        nonisolated(unsafe) let dev = device
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                dev.setExposureModeCustom(
                    duration: clamped,
                    iso: currentISO
                )
                dev.unlockForConfiguration()
            } catch {
                print("⚠️ CameraManager: Failed to set shutter speed: \(error)")
            }
        }
    }

    // MARK: - Zoom / Lens

    /// Set zoom factor (1.0 = no zoom). Maps to videoZoomFactor.
    func setZoom(_ factor: CGFloat) {
        guard let device = videoInput?.device else { return }
        let clamped = min(max(factor, device.minAvailableVideoZoomFactor),
                          device.maxAvailableVideoZoomFactor)

        nonisolated(unsafe) let dev = device
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                dev.videoZoomFactor = clamped
                dev.unlockForConfiguration()
            } catch {
                print("⚠️ CameraManager: Failed to set zoom: \(error)")
            }
        }
    }

    // MARK: - Read Camera's Current Exposure

    /// Returns the camera's current auto-exposure values so the UI can sync its indices.
    /// Call this AFTER the session has started and auto-exposure has settled.
    func readCurrentExposure() -> (iso: Float, shutterSpeed: Double)? {
        guard let device = videoInput?.device else { return nil }
        let currentISO = device.iso
        let duration = device.exposureDuration
        let seconds = CMTimeGetSeconds(duration)
        return (iso: currentISO, shutterSpeed: seconds)
    }

    /// Returns the camera's real-time exposure target offset in stops.
    /// Negative = underexposed, Positive = overexposed, 0 = optimal.
    func readExposureTargetOffset() -> Float? {
        guard let device = videoInput?.device else { return nil }
        return device.exposureTargetOffset
    }

    /// Whether this device supports manual exposure control.
    func supportsCustomExposure() -> Bool {
        guard let device = videoInput?.device else { return false }
        return device.isExposureModeSupported(.custom)
    }

    // MARK: - Focus Point (D-Pad)

    /// Set the autofocus point of interest. Coordinates are (0,0) top-left to (1,1) bottom-right.
    func setFocusPoint(x: CGFloat, y: CGFloat) {
        guard let device = videoInput?.device,
              device.isFocusPointOfInterestSupported else { return }
        let point = CGPoint(x: min(max(x, 0), 1), y: min(max(y, 0), 1))

        nonisolated(unsafe) let dev = device
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                dev.focusPointOfInterest = point
                dev.focusMode = .autoFocus
                // Also set exposure point to match focus
                if dev.isExposurePointOfInterestSupported {
                    dev.exposurePointOfInterest = point
                }
                dev.unlockForConfiguration()
            } catch {
                print("⚠️ CameraManager: Failed to set focus point: \(error)")
            }
        }
    }

    // MARK: - Photo Capture

    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    // MARK: - Teardown

    func stop() {
        sessionQueue.async { [weak self] in
            self?.session.stopRunning()
            self?.isRunning = false
        }
    }
}

// MARK: - CMTime Helper

private func CMTimeClampToRange(_ time: CMTime, range: CMTimeRange) -> CMTime {
    let start = range.start
    let end = range.end
    if CMTimeCompare(time, start) < 0 { return start }
    if CMTimeCompare(time, end) > 0 { return end }
    return time
}

// MARK: - Photo Capture Delegate

extension CameraManager: AVCapturePhotoCaptureDelegate {
    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }
        lastCapturedPhoto = image
        onPhotoCaptured?(image)
    }
}
