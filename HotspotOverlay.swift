import SwiftUI

/// Hotspot buttons overlaid on the physical camera buttons.
/// In debug mode: visible red circles. In production: invisible but tappable.
/// All positions read from LayoutConfig for easy calibration.
struct HotspotOverlay: View {

    let geo: GeometryProxy
    @Environment(CameraState.self) private var state

    private let L = LayoutConfig.self

    var body: some View {
        let w = geo.size.width
        let h = geo.size.height

        ZStack {
            // ── TOP ROW ──

            hotspot("Shutter", x: L.shutterX, y: L.shutterY, size: L.sizeLarge, w: w, h: h) {
                state.triggerShutter()
            }

            hotspot("AE-L", x: L.aelX, y: L.aelY, size: L.sizeMedium, w: w, h: h) {
                state.toggleAELock()
            }

            // ── LEFT COLUMN ──

            hotspot("MENU", x: L.menuX, y: L.menuY, size: L.sizeMedium, w: w, h: h) {
                state.toggleInfo()
            }

            hotspot("WB", x: L.wbX, y: L.wbY, size: L.sizeSmall, w: w, h: h) {
                state.cycleAperture()
            }

            hotspot("QUAL", x: L.qualX, y: L.qualY, size: L.sizeSmall, w: w, h: h) {
                state.cycleShutterSpeed()
            }

            hotspot("ISO", x: L.isoX, y: L.isoY, size: L.sizeSmall, w: w, h: h) {
                state.cycleISO()
            }

            hotspot("+", x: L.zoomInX, y: L.zoomInY, size: L.sizeSmall, w: w, h: h) {
                state.cycleShutterSpeed()
            }

            hotspot("−", x: L.zoomOutX, y: L.zoomOutY, size: L.sizeSmall, w: w, h: h) {
                state.cycleAperture()
            }

            // ── RIGHT COLUMN ──

            hotspot("Info", x: L.infoX, y: L.infoY, size: L.sizeSmall, w: w, h: h) {
                state.toggleInfo()
            }

            // ── D-PAD ──

            hotspot("▲", x: L.dpadUpX, y: L.dpadUpY, size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: 0, dy: -L.focusStep)
            }

            hotspot("▶", x: L.dpadRightX, y: L.dpadRightY, size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: L.focusStep, dy: 0)
            }

            hotspot("▼", x: L.dpadDownX, y: L.dpadDownY, size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: 0, dy: L.focusStep)
            }

            hotspot("◀", x: L.dpadLeftX, y: L.dpadLeftY, size: L.sizeSmall, w: w, h: h) {
                state.moveFocus(dx: -L.focusStep, dy: 0)
            }

            hotspot("OK", x: L.dpadOkX, y: L.dpadOkY, size: L.sizeSmall, w: w, h: h) {
                state.resetFocus()
            }

            // ── BOTTOM RIGHT ──

            hotspot("Lv", x: L.lvX, y: L.lvY, size: L.sizeSmall, w: w, h: h) {
                state.triggerShutter()
            }
        }
    }

    // MARK: - Hotspot Builder

    @ViewBuilder
    private func hotspot(
        _ label: String,
        x: CGFloat,
        y: CGFloat,
        size: CGFloat,
        w: CGFloat,
        h: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        let diameter = w * size

        ZStack {
            Circle()
                .fill(
                    LayoutConfig.debugMode
                        ? Color.red.opacity(0.5)
                        : Color.white.opacity(0.01)
                )
                .frame(width: diameter, height: diameter)

            // Debug label
            if LayoutConfig.debugMode {
                Text(label)
                    .font(.system(size: max(8, diameter * 0.3), weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
        }
        .position(x: w * x, y: h * y)
        .onTapGesture {
            action()
        }
    }
}
