import SwiftUI

/// DSLR-style exposure guide scope.
/// Uses the real camera's `exposureTargetOffset` when available,
/// falls back to computed EV math when camera is not ready.
///
/// Layout (top to bottom, no overlap):
///   1. Indicator triangle (pointing down)
///   2. Scale ticks with labels
struct ExposureMeterView: View {

    @Environment(CameraState.self) private var state

    private let scaleRange: Double = 3.0
    private let insetFraction: CGFloat = 0.12

    // Poll the camera's exposure offset at ~10Hz
    @State private var liveDeviation: Double = 0
    let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        let deviation = min(max(liveDeviation, -scaleRange), scaleRange)

        VStack(spacing: 0) {
            // Row 1: Indicator triangle
            GeometryReader { geo in
                let usableW = geo.size.width * (1 - insetFraction * 2)
                let padding = geo.size.width * insetFraction
                let fraction = CGFloat((deviation + scaleRange) / (scaleRange * 2))
                let xPos = padding + usableW * fraction

                Triangle()
                    .fill(deviationColor(deviation))
                    .frame(width: 8, height: 5)
                    .shadow(color: deviationColor(deviation).opacity(0.7), radius: 3)
                    .position(x: xPos, y: geo.size.height / 2)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: deviation)
            }
            .frame(height: 7)

            // Row 2: Scale ticks + labels
            GeometryReader { geo in
                let w = geo.size.width
                let usableW = w * (1 - insetFraction * 2)
                let padding = w * insetFraction

                ZStack {
                    Rectangle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: usableW, height: 0.5)
                        .position(x: w / 2, y: 2)

                    ForEach([-3, -2, -1, 0, 1, 2, 3], id: \.self) { stop in
                        let frac = CGFloat((Double(stop) + scaleRange) / (scaleRange * 2))
                        let xPos = padding + usableW * frac
                        let isMajor = (stop == 0)
                        let color = tickColor(for: stop)

                        VStack(spacing: 1) {
                            Rectangle()
                                .fill(color)
                                .frame(
                                    width: isMajor ? 2 : 1,
                                    height: isMajor ? 6 : 4
                                )
                            Text(stopLabel(stop))
                                .font(.system(size: 6, weight: isMajor ? .bold : .regular, design: .monospaced))
                                .foregroundStyle(color)
                        }
                        .position(x: xPos, y: 8)
                    }
                }
            }
            .frame(height: 18)
        }
        .onReceive(timer) { _ in
            updateDeviation()
        }
    }

    // MARK: - Exposure Reading

    private func updateDeviation() {
        if state.useLiveCamera,
           state.cameraReady,
           let offset = state.cameraManager.readExposureTargetOffset() {
            // Live camera: real-time offset from camera metering
            liveDeviation = Double(offset)
        } else {
            // Asset mode: compute EV deviation from current DSLR settings
            liveDeviation = computedDeviation
        }
    }

    /// Fallback EV calculation when camera isn't available.
    private var computedDeviation: Double {
        let f = Double(state.aperture.replacingOccurrences(of: "f/", with: "")) ?? 2.0
        let t = parseShutterSpeed(state.shutterSpeed)
        let isoVal = Double(state.iso) ?? 100
        let ev = log2((f * f) / t) - log2(isoVal / 100)
        return ev - 12.0 // target EV 12
    }

    private func parseShutterSpeed(_ str: String) -> Double {
        if str.contains("/") {
            let parts = str.split(separator: "/")
            if parts.count == 2,
               let num = Double(parts[0]),
               let den = Double(parts[1]) {
                return num / den
            }
        }
        return Double(str) ?? 1.0 / 125.0
    }

    // MARK: - Colors

    private func tickColor(for stop: Int) -> Color {
        switch abs(stop) {
        case 0:    return .green
        case 1:    return Color(red: 0.8, green: 0.8, blue: 0.0)
        case 2:    return Color(red: 1.0, green: 0.6, blue: 0.0)
        default:   return .red
        }
    }

    private func deviationColor(_ deviation: Double) -> Color {
        let abs = abs(deviation)
        if abs < 0.5 { return .green }
        if abs < 1.5 { return Color(red: 1.0, green: 0.85, blue: 0.0) }
        if abs < 2.5 { return .orange }
        return .red
    }

    private func stopLabel(_ stop: Int) -> String {
        if stop == 0 { return "▪" }
        if stop > 0  { return "+\(stop)" }
        return "\(stop)"
    }
}

// MARK: - Triangle Shape

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.closeSubpath()
        return p
    }
}
