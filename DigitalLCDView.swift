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
            // Viewfinder: processed asset or live camera
            if state.useLiveCamera {
                // Live camera mode
                if state.cameraReady {
                    CameraPreviewView(session: state.cameraManager.session)
                        .frame(width: lcdW, height: lcdH)
                        .clipped()
                } else {
                    Color.black
                        .frame(width: lcdW, height: lcdH)
                }
                // Radial aperture blur for live camera mode
                apertureBlurOverlay(width: lcdW, height: lcdH)
            } else {
                // Asset mode: show processed image (bokeh + exposure already baked in)
                if let processed = state.processedAssetImage {
                    Image(uiImage: processed)
                        .resizable()
                        .scaledToFill()
                        .frame(width: lcdW, height: lcdH)
                        .clipped()
                } else {
                    // Fallback while processing
                    Image("\(state.selectedLens)mm")
                        .resizable()
                        .scaledToFill()
                        .frame(width: lcdW, height: lcdH)
                        .clipped()
                }
            }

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

    // MARK: - Simulated Aperture DOF

    /// Dramatic depth-of-field simulation.
    /// f/1.4 = strong bokeh-like edge blur + vignette, f/16 = completely sharp.
    @ViewBuilder
    private func apertureBlurOverlay(width: CGFloat, height: CGFloat) -> some View {
        let fStop = parseFStop(state.aperture)
        // f/1.4 → intensity 1.0, f/16 → intensity 0.0
        let maxFStop: CGFloat = 16.0
        let intensity = max(0, 1.0 - (fStop - 1.4) / (maxFStop - 1.4))

        if intensity > 0.02 {
            ZStack {
                // Layer 1: Heavy radial blur (tilt-shift style)
                Rectangle()
                    .fill(.ultraThinMaterial.opacity(intensity * 0.4))
                    .blur(radius: intensity * 20)
                    .mask(
                        RadialGradient(
                            gradient: Gradient(stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: .clear, location: 0.2),
                                .init(color: .black.opacity(0.5), location: 0.4),
                                .init(color: .black, location: 0.65)
                            ]),
                            center: .center,
                            startRadius: 0,
                            endRadius: min(width, height) * 0.65
                        )
                    )

                // Layer 2: Dark vignette for depth
                RadialGradient(
                    gradient: Gradient(stops: [
                        .init(color: .clear, location: 0.25),
                        .init(color: .black.opacity(intensity * 0.35), location: 0.8)
                    ]),
                    center: .center,
                    startRadius: 0,
                    endRadius: min(width, height) * 0.7
                )

                // Layer 3: Subtle warm tint at wide apertures (like real lens character)
                if intensity > 0.5 {
                    Color(red: 1.0, green: 0.95, blue: 0.85)
                        .opacity((intensity - 0.5) * 0.06)
                        .blendMode(.softLight)
                }
            }
            .frame(width: width, height: height)
            .allowsHitTesting(false)
            .animation(.easeInOut(duration: 0.4), value: fStop)
        }
    }

    private func parseFStop(_ str: String) -> CGFloat {
        CGFloat(Double(str.replacingOccurrences(of: "f/", with: "")) ?? 2.0)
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

            Text(state.useLiveCamera ? "LIVE" : "P")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(state.useLiveCamera ? .red : .green)

            Text("\(state.selectedLens)mm")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.8))

            // Camera / Asset toggle
            Button {
                state.useLiveCamera.toggle()
                if !state.useLiveCamera {
                    state.updateProcessedImage()
                }
            } label: {
                Image(systemName: state.useLiveCamera ? "photo.fill" : "camera.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.yellow)
            }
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
