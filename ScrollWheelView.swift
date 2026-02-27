import SwiftUI

/// Minimalistic horizontal slider overlaid on the camera body's physical command dial.
/// Shows exactly as many tick marks as there are values for the active setting,
/// with the current value's tick highlighted and enlarged.
struct ScrollWheelView: View {

    let geo: GeometryProxy
    @Environment(CameraState.self) private var state

    private let L = LayoutConfig.self

    @State private var dragAccumulator: CGFloat = 0
    private let dragThreshold: CGFloat = 30

    var body: some View {
        let w = geo.size.width
        let h = geo.size.height
        let sliderW = w * L.scrollWheelWidth
        let sliderH = w * L.scrollWheelHeight
        let isActive = state.activeSetting != nil

        ZStack {
            // Subtle background track
            Capsule()
                .fill(
                    isActive
                        ? Color.white.opacity(0.08)
                        : Color.white.opacity(LayoutConfig.debugMode ? 0.3 : 0.01)
                )
                .frame(width: sliderW, height: sliderH)

            // Data-driven tick marks — one per value
            if isActive {
                tickMarks(sliderW: sliderW, sliderH: sliderH)
                    .transition(.opacity)
            } else if LayoutConfig.debugMode {
                Text("◁ SLIDER ▷")
                    .font(.system(size: max(7, sliderH * 0.55), weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .position(x: w * L.scrollWheelX, y: h * L.scrollWheelY)
        .gesture(
            DragGesture(minimumDistance: 3)
                .onChanged { value in
                    guard state.activeSetting != nil else { return }
                    let delta = value.translation.width - dragAccumulator

                    if abs(delta) >= dragThreshold {
                        let steps = Int(delta / dragThreshold)
                        let hitBoundary = state.scrollActiveSetting(by: steps)
                        dragAccumulator += CGFloat(steps) * dragThreshold

                        if hitBoundary {
                            boundaryHaptic()
                        }
                    }
                }
                .onEnded { _ in
                    dragAccumulator = 0
                }
        )
        .animation(.easeInOut(duration: 0.25), value: isActive)
        .animation(.spring(response: 0.2, dampingFraction: 0.7), value: state.activeSettingIndex)
    }

    // MARK: - Tick Marks

    private func tickMarks(sliderW: CGFloat, sliderH: CGFloat) -> some View {
        let count = state.activeSettingCount
        let currentIndex = state.activeSettingIndex
        let padding: CGFloat = sliderW * 0.12  // inset from edges
        let usableW = sliderW - padding * 2
        let spacing = count > 1 ? usableW / CGFloat(count - 1) : 0

        return ZStack {
            // Center line (track)
            Capsule()
                .fill(Color.white.opacity(0.06))
                .frame(width: usableW, height: 1)

            // Individual ticks
            ForEach(0..<count, id: \.self) { i in
                let isCurrent = (i == currentIndex)
                let xOffset = count > 1
                    ? -usableW / 2 + CGFloat(i) * spacing
                    : 0

                RoundedRectangle(cornerRadius: 1)
                    .fill(isCurrent ? Color.green : Color.white.opacity(0.25))
                    .frame(
                        width: isCurrent ? 3 : 1.5,
                        height: isCurrent ? sliderH * 0.75 : sliderH * 0.4
                    )
                    .shadow(
                        color: isCurrent ? Color.green.opacity(0.6) : .clear,
                        radius: isCurrent ? 4 : 0
                    )
                    .offset(x: xOffset)
            }
        }
    }

    // MARK: - Boundary Haptic

    private func boundaryHaptic() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        }
    }
}
