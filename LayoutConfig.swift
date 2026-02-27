import SwiftUI

// ╔══════════════════════════════════════════════════════════════════╗
// ║                   LAYOUT CONFIGURATION                          ║
// ║  All proportional values (0.0 – 1.0) relative to CameraBody    ║
// ║  image bounds. Adjust these to calibrate to YOUR asset.         ║
// ╚══════════════════════════════════════════════════════════════════╝

struct LayoutConfig {

    // ── GLOBAL DEBUG ──
    /// `true` → red LCD border + visible labeled hotspots + calibration banner.
    /// `false` → invisible hotspots, clean hyper-realistic look.
    static let debugMode: Bool = false

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - LCD Screen
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    static let lcdWidth:     CGFloat = 0.62
    static let lcdHeight:    CGFloat = 0.71
    static let lcdCenterX:   CGFloat = 0.381
    static let lcdCenterY:   CGFloat = 0.62

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Hotspot Sizes (fraction of body width)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    static let sizeSmall:    CGFloat = 0.035
    static let sizeMedium:   CGFloat = 0.045
    static let sizeLarge:    CGFloat = 0.060

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Button Hotspot Positions
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    // Shutter button — top-left red button
    static let shutterX:      CGFloat = 0.748
    static let shutterY:      CGFloat = 0.19

    // ISO button — top-right
    static let isoX:          CGFloat = 0.136
    static let isoY:          CGFloat = 0.136

    // Shutter Speed button — top-right, beside ISO
    static let shutterSpeedX: CGFloat = 0.216
    static let shutterSpeedY: CGFloat = 0.136
    
    // Info "i" button — below LCD area
    static let infoX:         CGFloat = 0.769
    static let infoY:         CGFloat = 0.376

    // Aperture button — bottom-left
    static let apertureX:     CGFloat = 0.8
    static let apertureY:     CGFloat = 0.82

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - D-Pad Positions
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    static let dpadUpX:    CGFloat = 0.81;  static let dpadUpY:    CGFloat = 0.46
    static let dpadRightX: CGFloat = 0.86;  static let dpadRightY: CGFloat = 0.555
    static let dpadDownX:  CGFloat = 0.81;  static let dpadDownY:  CGFloat = 0.640
    static let dpadLeftX:  CGFloat = 0.76;  static let dpadLeftY:  CGFloat = 0.555
    static let dpadOkX:    CGFloat = 0.81;  static let dpadOkY:    CGFloat = 0.558

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Horizontal Slider (top-right physical dial)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    static let scrollWheelX:      CGFloat = 0.920
    static let scrollWheelY:      CGFloat = 0.200
    static let scrollWheelWidth:  CGFloat = 0.150   // width as fraction of body width
    static let scrollWheelHeight: CGFloat = 0.050   // height as fraction of body width

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Focus Bracket
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    static let focusBracketSize: CGFloat = 60
    static let focusStep:        CGFloat = 15
}
