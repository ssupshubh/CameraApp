import SwiftUI

/// Central observable state machine driving the entire camera UI.
@Observable
final class CameraState {

    // MARK: - Boot
    var isBooted = false

    // MARK: - Exposure Settings
    let shutterSpeeds = ["1/4000", "1/2000", "1/1000", "1/500", "1/250", "1/125", "1/60", "1/30"]
    let isoValues     = ["100", "200", "400", "800", "1600", "3200"]
    let apertures     = ["f/1.4", "f/2.0", "f/2.8", "f/4.0", "f/5.6", "f/8.0"]

    var shutterIndex  = 0
    var isoIndex      = 0
    var apertureIndex = 0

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
        return hitBoundary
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

    // MARK: - UI Toggles
    var showLensDrawer = false
    var showInfo       = false
    var aeLocked       = false
    var shutterFired   = false

    // MARK: - Actions

    func boot() {
        withAnimation(.easeOut(duration: 1.0)) {
            isBooted = true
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
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            showLensDrawer = false
        }
        haptic(.medium)
    }

    func moveFocus(dx: CGFloat, dy: CGFloat) {
        withAnimation(.interactiveSpring(response: 0.25, dampingFraction: 0.6)) {
            focusBracketOffset.width  += dx
            focusBracketOffset.height += dy
        }
        haptic(.light)
    }

    func resetFocus() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            focusBracketOffset = .zero
        }
        haptic(.medium)
    }

    @MainActor
    func triggerShutter() {
        shutterFired = true
        haptic(.heavy)
        SoundManager.shared.playShutter()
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
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private func clamp(_ value: Int, _ lo: Int, _ hi: Int) -> Int {
        min(max(value, lo), hi)
    }
}
