import SwiftUI

/// Central observable state machine driving the entire camera UI.
@Observable
final class CameraState {

    // MARK: - Boot
    var isBooted = false

    // MARK: - Exposure Settings
    private let shutterSpeeds = ["1/4000", "1/2000", "1/1000", "1/500", "1/250", "1/125"]
    private let isoValues     = ["100", "200", "400", "800", "1600", "3200"]
    private let apertures     = ["f/1.4", "f/2.0", "f/2.8", "f/4.0", "f/5.6"]

    private var shutterIndex  = 0
    private var isoIndex      = 0
    private var apertureIndex = 0

    var shutterSpeed: String { shutterSpeeds[shutterIndex] }
    var iso: String          { isoValues[isoIndex] }
    var aperture: String     { apertures[apertureIndex] }

    // MARK: - Lens / Zoom
    var selectedLens: Int = 50          // 50, 100, 400
    var zoomScale: CGFloat = 1.0

    // MARK: - Battery
    var batteryLevel: Double = 0.87     // 0.0 – 1.0

    // MARK: - Focus Bracket
    var focusBracketOffset: CGSize = .zero

    // MARK: - UI Toggles
    var showLensDrawer = false
    var showInfo       = false
    var aeLocked       = false
    var shutterFired   = false          // brief flash for shutter animation

    // MARK: - Actions

    func boot() {
        withAnimation(.easeOut(duration: 1.0)) {
            isBooted = true
        }
    }

    func cycleShutterSpeed() {
        shutterIndex = (shutterIndex + 1) % shutterSpeeds.count
        haptic(.light)
    }

    func cycleISO() {
        isoIndex = (isoIndex + 1) % isoValues.count
        haptic(.light)
    }

    func cycleAperture() {
        apertureIndex = (apertureIndex + 1) % apertures.count
        haptic(.light)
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

    func toggleInfo() {
        showInfo.toggle()
        haptic(.light)
    }

    func toggleAELock() {
        aeLocked.toggle()
        haptic(.medium)
    }

    // MARK: - Haptics

    private func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
