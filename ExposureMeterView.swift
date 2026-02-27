import SwiftUI

/// DSLR-style exposure guide scope showing how optimal the current settings are.
/// Center (0) = optimal exposure (green). ±1–2 = yellow. ±3 = red.
///
/// Layout (top to bottom, no overlap):
///   1. Indicator triangle (pointing down)
///   2. Scale ticks with labels
struct ExposureMeterView: View {

    @Environment(CameraState.self) private var state

    private let targetEV: Double = 12.0
    private let scaleRange: Double = 3.0

    // Horizontal padding as fraction of width
    private let insetFraction: CGFloat = 0.12

    var body: some View {
        let deviation = clampedDeviation

        VStack(spacing: 0) {
            // Row 1: Indicator triangle — positioned horizontally by deviation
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
                    // Horizontal baseline
                    Rectangle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: usableW, height: 0.5)
                        .position(x: w / 2, y: 2)

                    // Tick marks + labels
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
    }

    // MARK: - EV Calculation

    private var clampedDeviation: Double {
        let currentEV = computeEV(
            aperture: state.aperture,
            shutterSpeed: state.shutterSpeed,
            iso: state.iso
        )
        let deviation = currentEV - targetEV
        return min(max(deviation, -scaleRange), scaleRange)
    }

    private func computeEV(aperture: String, shutterSpeed: String, iso: String) -> Double {
        let f = parseAperture(aperture)
        let t = parseShutterSpeed(shutterSpeed)
        let isoVal = Double(iso) ?? 100
        let ev100 = log2((f * f) / t)
        return ev100 - log2(isoVal / 100)
    }

    private func parseAperture(_ str: String) -> Double {
        let cleaned = str.replacingOccurrences(of: "f/", with: "")
        return Double(cleaned) ?? 2.0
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
