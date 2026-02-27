import SwiftUI

/// The digital LCD viewfinder overlaid on the camera body's screen area.
/// All positioning reads from LayoutConfig for easy calibration.
struct DigitalLCDView: View {

    let geo: GeometryProxy
    @Environment(CameraState.self) private var state

    private let L = LayoutConfig.self

    var body: some View {
        let w = geo.size.width
        let h = geo.size.height
        let lcdW = w * L.lcdWidth
        let lcdH = h * L.lcdHeight

        ZStack {
            // Sharp viewfinder image
            Image("PortraitBackground")
                .resizable()
                .scaledToFill()
                .scaleEffect(state.zoomScale)
                .frame(width: lcdW, height: lcdH)
                .clipped()

            // Shutter flash overlay
            if state.shutterFired {
                Color.white
                    .frame(width: lcdW, height: lcdH)
                    .transition(.opacity)
            }

            // HUD bars + Exposure Meter
            VStack(spacing: 0) {
                topHUD(width: lcdW)

                // Exposure guide scope — below battery/lens HUD
                ExposureMeterView()
                    .frame(width: lcdW * 0.7, height: 25)
                    .padding(.top, 2)

                Spacer()
                bottomHUD(width: lcdW)
            }
            .frame(width: lcdW, height: lcdH)

            // Focus bracket
            FocusBracket(size: L.focusBracketSize)
                .offset(state.focusBracketOffset)
        }
        .frame(width: lcdW, height: lcdH)
        .clipped()
        .cornerRadius(4)
        .overlay(
            LayoutConfig.debugMode
                ? RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.red, lineWidth: 2)
                : nil
        )
        .position(
            x: w * L.lcdCenterX,
            y: h * L.lcdCenterY
        )
    }

    // MARK: - Top HUD

    private func topHUD(width: CGFloat) -> some View {
        HStack(spacing: 6) {
            // Battery
            HStack(spacing: 3) {
                Image(systemName: batteryIcon)
                    .font(.system(size: 10))
                Text("\(Int(state.batteryLevel * 100))%")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
            }
            .foregroundStyle(state.batteryLevel > 0.2 ? .green : .red)

            Spacer()

            Text("P")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(.green)

            Text("\(state.selectedLens)mm")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            LinearGradient(
                colors: [.black.opacity(0.7), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    // MARK: - Bottom HUD

    private func bottomHUD(width: CGFloat) -> some View {
        HStack(spacing: 0) {
            hudValue(state.shutterSpeed, color: .green,
                     active: state.activeSetting == .shutterSpeed)
            Spacer()
            hudValue(state.aperture, color: .green,
                     active: state.activeSetting == .aperture)
            Spacer()
            hudValue("ISO \(state.iso)", color: .amber,
                     active: state.activeSetting == .iso)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            LinearGradient(
                colors: [.clear, .black.opacity(0.7)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private func hudValue(_ text: String, color: Color, active: Bool) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundStyle(active ? .yellow : color)
            .scaleEffect(active ? 1.15 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: active)
    }

    private var batteryIcon: String {
        switch state.batteryLevel {
        case 0.75...1.0:  return "battery.100"
        case 0.5..<0.75:  return "battery.75"
        case 0.25..<0.5:  return "battery.50"
        default:          return "battery.25"
        }
    }
}

// MARK: - Amber Color Extension

private extension Color {
    static let amber = Color(red: 1.0, green: 0.75, blue: 0.0)
}

// MARK: - Focus Bracket

struct FocusBracket: View {

    let size: CGFloat
    @State private var pulseOpacity: Double = 1.0

    var body: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { corner in
                BracketCorner(size: size * 0.35)
                    .stroke(Color.red, lineWidth: 1.5)
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(Double(corner) * 90))
            }
        }
        .frame(width: size, height: size)
        .opacity(pulseOpacity)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                pulseOpacity = 0.5
            }
        }
    }
}

struct BracketCorner: Shape {
    let size: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + size))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + size, y: rect.minY))
        return p
    }
}
