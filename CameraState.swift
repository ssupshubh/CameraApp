import SwiftUI
import AVFoundation

/// Central observable state machine driving the entire camera UI.
@Observable
final class CameraState {

    // MARK: - Mode Toggle
    /// `false` = Asset mode (default demo), `true` = Live camera
    var useLiveCamera = false

    // MARK: - Camera Hardware
    let cameraManager = CameraManager()
    var cameraReady = false

    // MARK: - Asset Processing
    let assetProcessor = AssetImageProcessor()
    /// The currently processed asset image (with bokeh + exposure applied)
    var processedAssetImage: UIImage? = nil

    // MARK: - Boot
    var isBooted = false

    // MARK: - Exposure Settings

    // ── Asset Mode: Full DSLR preset range ──
    let dslrShutterSpeeds = ["1/8000", "1/4000", "1/2000", "1/1000", "1/500", "1/250",
                              "1/125", "1/60", "1/30", "1/15", "1/8", "1/4", "1/2", "1s", "2s"]
    let dslrISO           = ["50", "100", "200", "400", "800", "1600", "3200", "6400"]
    let dslrApertures     = ["f/1.4", "f/2.0", "f/2.8", "f/4.0", "f/5.6", "f/8.0", "f/11", "f/16", "f/22"]

    var assetShutterIndex  = 6  // default 1/125
    var assetISOIndex      = 2  // default 200
    var assetApertureIndex = 3  // default f/4.0

    // ── Camera Mode: Dynamic presets from hardware ──
    var cameraShutterSpeeds: [String] = ["1/4000", "1/2000", "1/1000", "1/500", "1/250", "1/125", "1/60", "1/30"]
    var cameraISO: [String]           = ["100", "200", "400", "800", "1600", "3200"]
    let cameraApertures               = ["f/1.4", "f/2.0", "f/2.8", "f/4.0", "f/5.6", "f/8.0", "f/11", "f/16"]

    var cameraShutterIndex  = 0
    var cameraISOIndex      = 0
    var cameraApertureIndex = 0

    // ── Active presets (switch by mode) ──
    var shutterSpeeds: [String] { useLiveCamera ? cameraShutterSpeeds : dslrShutterSpeeds }
    var isoValues: [String]     { useLiveCamera ? cameraISO : dslrISO }
    var apertures: [String]     { useLiveCamera ? cameraApertures : dslrApertures }

    var shutterIndex: Int {
        get { useLiveCamera ? cameraShutterIndex : assetShutterIndex }
        set { if useLiveCamera { cameraShutterIndex = newValue } else { assetShutterIndex = newValue } }
    }
    var isoIndex: Int {
        get { useLiveCamera ? cameraISOIndex : assetISOIndex }
        set { if useLiveCamera { cameraISOIndex = newValue } else { assetISOIndex = newValue } }
    }
    var apertureIndex: Int {
        get { useLiveCamera ? cameraApertureIndex : assetApertureIndex }
        set { if useLiveCamera { cameraApertureIndex = newValue } else { assetApertureIndex = newValue } }
    }

    var shutterSpeed: String { shutterSpeeds[shutterIndex] }
    var iso: String          { isoValues[isoIndex] }
    var aperture: String     { apertures[apertureIndex] }

    // MARK: - Active Setting (for scroll wheel)

    /// Which setting the scroll wheel currently controls.
    /// `nil` means no setting is active (scroll wheel is idle).
    enum Setting: String {
        case shutterSpeed = "Shutter Speed"
        case iso          = "ISO"
        case aperture     = "Aperture"
    }

    var activeSetting: Setting? = nil
    private var dismissTask: Task<Void, Never>? = nil

    /// Activate a setting — shows the popup and arms the scroll wheel.
    @MainActor
    func activate(_ setting: Setting) {
        activeSetting = setting
        haptic(.medium)
        armAutoSave()
    }

    /// Called by the slider: +1 = next value, -1 = previous value.
    /// Returns `true` if the value hit a boundary (min or max).
    @MainActor
    @discardableResult
    func scrollActiveSetting(by delta: Int) -> Bool {
        guard let setting = activeSetting else { return false }
        var hitBoundary = false
        switch setting {
        case .shutterSpeed:
            let newVal = clamp(shutterIndex + delta, 0, shutterSpeeds.count - 1)
            hitBoundary = (newVal == 0 && delta < 0) || (newVal == shutterSpeeds.count - 1 && delta > 0)
            shutterIndex = newVal
        case .iso:
            let newVal = clamp(isoIndex + delta, 0, isoValues.count - 1)
            hitBoundary = (newVal == 0 && delta < 0) || (newVal == isoValues.count - 1 && delta > 0)
            isoIndex = newVal
        case .aperture:
            let newVal = clamp(apertureIndex + delta, 0, apertures.count - 1)
            hitBoundary = (newVal == 0 && delta < 0) || (newVal == apertures.count - 1 && delta > 0)
            apertureIndex = newVal
        }
        haptic(.light)
        armAutoSave()
        applySettingToHardware()
        return hitBoundary
    }

    /// Push the current settings to hardware (camera mode) or reprocess asset (asset mode).
    private func applySettingToHardware() {
        if useLiveCamera {
            if let isoVal = Float(iso) {
                cameraManager.setISO(isoVal)
            }
            let seconds = parseShutterSpeedToSeconds(shutterSpeed)
            cameraManager.setShutterSpeed(seconds)
        } else {
            updateProcessedImage()
        }
    }

    /// Recompute the bokeh + exposure filtered asset image for current settings.
    func updateProcessedImage() {
        let lens = selectedLens
        let fStop = CGFloat(Double(aperture.replacingOccurrences(of: "f/", with: "")) ?? 4.0)
        let ev = AssetImageProcessor.calculateExposureEV(
            isoString: iso,
            shutterString: shutterSpeed,
            apertureString: aperture
        )

        processedAssetImage = assetProcessor.processedImage(
            lens: lens,
            fStop: fStop,
            exposureEV: ev,
            focusX: focusPointX,
            focusY: focusPointY
        )
    }

    private func parseShutterSpeedToSeconds(_ str: String) -> Double {
        if str.contains("/") {
            let parts = str.split(separator: "/")
            if parts.count == 2,
               let num = Double(parts[0]),
               let den = Double(parts[1]) {
                return num / den
            }
        }
        // Handle "1s", "2s" etc
        if str.hasSuffix("s"), let val = Double(str.dropLast()) {
            return val
        }
        return Double(str) ?? 1.0 / 125.0
    }

    /// Current display value for the active setting.
    var activeSettingValue: String {
        guard let setting = activeSetting else { return "" }
        switch setting {
        case .shutterSpeed: return shutterSpeed
        case .iso:          return iso
        case .aperture:     return aperture
        }
    }

    /// Total number of values for the active setting.
    var activeSettingCount: Int {
        guard let setting = activeSetting else { return 1 }
        switch setting {
        case .shutterSpeed: return shutterSpeeds.count
        case .iso:          return isoValues.count
        case .aperture:     return apertures.count
        }
    }

    /// Current index (0-based) within the active setting's values.
    var activeSettingIndex: Int {
        guard let setting = activeSetting else { return 0 }
        switch setting {
        case .shutterSpeed: return shutterIndex
        case .iso:          return isoIndex
        case .aperture:     return apertureIndex
        }
    }

    /// Restart the 1.5-second auto-dismiss timer.
    @MainActor
    private func armAutoSave() {
        dismissTask?.cancel()
        dismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                activeSetting = nil
            }
        }
    }

    // MARK: - Lens / Zoom
    var selectedLens: Int = 50
    var zoomScale: CGFloat = 1.0

    // MARK: - Battery
    var batteryLevel: Double = 0.87

    // MARK: - Focus Bracket
    var focusBracketOffset: CGSize = .zero
    /// Normalized focus point (0–1). Center = (0.5, 0.5).
    var focusPointX: CGFloat = 0.5
    var focusPointY: CGFloat = 0.5

    // MARK: - UI Toggles
    var showLensDrawer = false
    var showInfo       = false
    var aeLocked       = false
    var shutterFired   = false

    // MARK: - Actions

    @MainActor
    func boot() {
        withAnimation(.easeOut(duration: 1.0)) {
            isBooted = true
        }

        // Preload assets + generate depth masks
        assetProcessor.preload()
        updateProcessedImage()

        // Start camera (in background, for live mode)
        Task { @MainActor in
            let granted = await cameraManager.requestPermission()
            if granted {
                cameraManager.configure()
                cameraReady = true

                // Wait for auto-exposure to settle
                try? await Task.sleep(for: .seconds(0.8))
                buildPresetsFromCamera()
                syncIndicesToCamera()
            }
        }
    }

    /// Generate ISO and shutter speed presets from the camera's hardware range.
    private func buildPresetsFromCamera() {
        let mgr = cameraManager

        let allISO = [25, 32, 50, 64, 100, 125, 160, 200, 250, 320, 400, 500, 640,
                      800, 1000, 1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400]
        let filteredISO = allISO.filter {
            Float($0) >= mgr.minISO && Float($0) <= mgr.maxISO
        }
        if !filteredISO.isEmpty {
            cameraISO = filteredISO.map { "\($0)" }
        }

        let allShutterDenominators = [8000, 6000, 4000, 3000, 2000, 1500, 1000, 750,
                                       500, 350, 250, 180, 125, 90, 60, 45, 30, 15, 8, 4, 2]
        let minSec = CMTimeGetSeconds(mgr.minDuration)
        let maxSec = CMTimeGetSeconds(mgr.maxDuration)
        var filtered: [String] = []
        for d in allShutterDenominators {
            let sec = 1.0 / Double(d)
            if sec >= minSec && sec <= maxSec {
                filtered.append("1/\(d)")
            }
        }
        for s in [1, 2, 4, 8] {
            if Double(s) <= maxSec {
                filtered.append("\(s)s")
            }
        }
        if !filtered.isEmpty {
            cameraShutterSpeeds = filtered
        }

        cameraShutterIndex = 0
        cameraISOIndex = 0
    }

    /// Sync camera indices to the camera's current auto-exposure values.
    private func syncIndicesToCamera() {
        guard let exposure = cameraManager.readCurrentExposure() else { return }

        let isoFloats = cameraISO.compactMap { Float($0) }
        if let closest = isoFloats.enumerated().min(by: {
            abs($0.element - exposure.iso) < abs($1.element - exposure.iso)
        }) {
            cameraISOIndex = closest.offset
        }

        let shutterFloats = cameraShutterSpeeds.map { parseShutterSpeedToSeconds($0) }
        if let closest = shutterFloats.enumerated().min(by: {
            abs($0.element - exposure.shutterSpeed) < abs($1.element - exposure.shutterSpeed)
        }) {
            cameraShutterIndex = closest.offset
        }
    }

    func selectLens(_ mm: Int) {
        selectedLens = mm
        switch mm {
        case 50:  zoomScale = 1.0
        case 100: zoomScale = 2.0
        case 400: zoomScale = 4.0
        default:  zoomScale = 1.0
        }
        if useLiveCamera {
            cameraManager.setZoom(zoomScale)
        } else {
            updateProcessedImage()
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            showLensDrawer = false
        }
        haptic(.medium)
    }

    func moveFocus(dx: CGFloat, dy: CGFloat) {
        let step: CGFloat = 0.08
        focusPointX = min(max(focusPointX + dx * step / LayoutConfig.focusStep, 0), 1)
        focusPointY = min(max(focusPointY + dy * step / LayoutConfig.focusStep, 0), 1)

        withAnimation(.interactiveSpring(response: 0.25, dampingFraction: 0.6)) {
            focusBracketOffset.width  += dx
            focusBracketOffset.height += dy
        }
        if useLiveCamera {
            cameraManager.setFocusPoint(x: focusPointX, y: focusPointY)
        } else {
            updateProcessedImage()
        }
        haptic(.light)
    }

    func resetFocus() {
        focusPointX = 0.5
        focusPointY = 0.5
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            focusBracketOffset = .zero
        }
        if useLiveCamera {
            cameraManager.setFocusPoint(x: 0.5, y: 0.5)
        } else {
            updateProcessedImage()
        }
        haptic(.medium)
    }

    /// Lock the current focus position (OK button). Just a haptic confirmation.
    func lockFocus() {
        haptic(.heavy)
    }

    @MainActor
    func triggerShutter() {
        shutterFired = true
        haptic(.heavy)
        SoundManager.shared.playShutter()
        cameraManager.capturePhoto()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            shutterFired = false
        }
    }

    private var infoDismissTask: Task<Void, Never>? = nil

    @MainActor
    func toggleInfo() {
        withAnimation(.easeInOut(duration: 0.2)) {
            showInfo.toggle()
        }
        haptic(.light)

        // Auto-dismiss after 1 second
        infoDismissTask?.cancel()
        if showInfo {
            infoDismissTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.0))
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.25)) {
                    showInfo = false
                }
            }
        }
    }

    // MARK: - Haptics

    private func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        Task { @MainActor in
            UIImpactFeedbackGenerator(style: style).impactOccurred()
        }
    }

    private func clamp(_ value: Int, _ lo: Int, _ hi: Int) -> Int {
        min(max(value, lo), hi)
    }
}
