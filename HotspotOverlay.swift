import SwiftUI

/// Hotspot buttons overlaid on the physical camera buttons.
/// Reduced button set: Shutter, ISO, Shutter Speed, Info, D-Pad, Aperture.
/// All positions read from LayoutConfig.
struct HotspotOverlay: View {

    let geo: GeometryProxy
    @Environment(CameraState.self) private var state

    private let L = LayoutConfig.self

    var body: some View {
        let w = geo.size.width
        let h = geo.size.height

        ZStack {
            // ── SHUTTER (top-left, red button) ──
            hotspot("Shutter", x: L.shutterX, y: L.shutterY,
                    size: L.sizeLarge, w: w, h: h, color: .red) {
                state.triggerShutter()
            }

            // ── ISO (top-right) ──
            hotspot("ISO", x: L.isoX, y: L.isoY,
                    size: L.sizeMedium, w: w, h: h) {
                state.activate(.iso)
            }

            // ── SHUTTER SPEED (top-right, beside ISO) ──
            hotspot("Spd", x: L.shutterSpeedX, y: L.shutterSpeedY,
                    size: L.sizeMedium, w: w, h: h) {
                state.activate(.shutterSpeed)
            }

            // ── INFO "i" (below LCD) ──
            hotspot("ℹ︎", x: L.infoX, y: L.infoY,
                    size: L.sizeMedium, w: w, h: h) {
                state.toggleInfo()
            }

            // ── APERTURE (bottom-left) ──
            hotspot("f/", x: L.apertureX, y: L.apertureY,
                    size: L.sizeMedium, w: w, h: h) {
                state.activate(.aperture)
            }

            // ── D-PAD ──
            hotspot("▲", x: L.dpadUpX, y: L.dpadUpY,
                    size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: 0, dy: -L.focusStep)
            }

            hotspot("▶", x: L.dpadRightX, y: L.dpadRightY,
                    size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: L.focusStep, dy: 0)
            }

            hotspot("▼", x: L.dpadDownX, y: L.dpadDownY,
                    size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: 0, dy: L.focusStep)
            }

            hotspot("◀", x: L.dpadLeftX, y: L.dpadLeftY,
                    size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: -L.focusStep, dy: 0)
            }

            hotspot("OK", x: L.dpadOkX, y: L.dpadOkY,
                    size: L.sizeSmall, w: w, h: h) {
                state.resetFocus()
            }
        }
    }

    // MARK: - Hotspot Builder

    @ViewBuilder
    private func hotspot(
        _ label: String,
        x: CGFloat, y: CGFloat,
        size: CGFloat,
        w: CGFloat, h: CGFloat,
        color: Color = .blue,
        action: @escaping () -> Void
    ) -> some View {
        let diameter = w * size

        ZStack {
            Circle()
                .fill(
                    LayoutConfig.debugMode
                        ? color.opacity(0.5)
                        : Color.white.opacity(0.01)
                )
                .frame(width: diameter, height: diameter)

            if LayoutConfig.debugMode {
                Text(label)
                    .font(.system(size: max(7, diameter * 0.3), weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
            }
        }
        .position(x: w * x, y: h * y)
        .onTapGesture { action() }
    }
}
