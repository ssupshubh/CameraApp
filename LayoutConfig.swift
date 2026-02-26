import SwiftUI

// ╔══════════════════════════════════════════════════════════════════╗
// ║                   LAYOUT CONFIGURATION                          ║
// ║  All proportional values (0.0 – 1.0) relative to CameraBody    ║
// ║  image bounds. Adjust these to calibrate to YOUR asset.         ║
// ╚══════════════════════════════════════════════════════════════════╝

struct LayoutConfig {

    // ── GLOBAL DEBUG ──
    /// Set to `true` to see red LCD border + visible red hotspot circles.
    /// Set to `false` for the final hyper-realistic invisible hotspots.
    static let debugMode: Bool = true

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - LCD Screen
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    /// Width of LCD as a fraction of CameraBody width
    static let lcdWidth:     CGFloat = 0.340
    /// Height of LCD as a fraction of CameraBody height
    static let lcdHeight:    CGFloat = 0.530
    /// X center of LCD as a fraction of CameraBody width
    static let lcdCenterX:   CGFloat = 0.435
    /// Y center of LCD as a fraction of CameraBody height
    static let lcdCenterY:   CGFloat = 0.530

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Hotspot Sizes (fraction of body width)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    static let sizeSmall:    CGFloat = 0.030
    static let sizeMedium:   CGFloat = 0.040
    static let sizeLarge:    CGFloat = 0.055

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Hotspot Positions (x, y as fractions)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    // Top row
    static let shutterX:  CGFloat = 0.470;  static let shutterY:  CGFloat = 0.040
    static let aelX:      CGFloat = 0.760;  static let aelY:      CGFloat = 0.140

    // Left column
    static let menuX:     CGFloat = 0.155;  static let menuY:     CGFloat = 0.300
    static let wbX:       CGFloat = 0.155;  static let wbY:       CGFloat = 0.420
    static let qualX:     CGFloat = 0.155;  static let qualY:     CGFloat = 0.540
    static let isoX:      CGFloat = 0.155;  static let isoY:      CGFloat = 0.640
    static let zoomInX:   CGFloat = 0.155;  static let zoomInY:   CGFloat = 0.740
    static let zoomOutX:  CGFloat = 0.155;  static let zoomOutY:  CGFloat = 0.840

    // Right column
    static let infoX:     CGFloat = 0.690;  static let infoY:     CGFloat = 0.310

    // D-Pad
    static let dpadUpX:   CGFloat = 0.765;  static let dpadUpY:   CGFloat = 0.350
    static let dpadRightX:CGFloat = 0.815;  static let dpadRightY:CGFloat = 0.430
    static let dpadDownX: CGFloat = 0.765;  static let dpadDownY: CGFloat = 0.510
    static let dpadLeftX: CGFloat = 0.715;  static let dpadLeftY: CGFloat = 0.430
    static let dpadOkX:   CGFloat = 0.765;  static let dpadOkY:   CGFloat = 0.430

    // Bottom right
    static let lvX:       CGFloat = 0.780;  static let lvY:       CGFloat = 0.720

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Focus Bracket
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    static let focusBracketSize: CGFloat = 60
    static let focusStep:        CGFloat = 15
}
