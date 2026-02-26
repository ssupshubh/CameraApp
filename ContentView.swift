import SwiftUI

/// Root view assembling the 5-layer ZStack architecture.
struct ContentView: View {

    @Environment(CameraState.self) private var state

    var body: some View {
        GeometryReader { screen in
            ZStack {
                // ━━━ Layer 1: Ambient World (blurred background) ━━━
                Image("PortraitBackground")
                    .resizable()
                    .scaledToFill()
                    .blur(radius: 30)
                    .frame(width: screen.size.width, height: screen.size.height)
                    .clipped()
                    .scaleEffect(1.15)

                // ━━━ Layer 2: Physical Camera Body ━━━
                // GeometryReader overlay is attached HERE so geo.size
                // represents the rendered camera image dimensions.
                Image("CameraBody")
                    .resizable()
                    .scaledToFit()
                    .frame(
                        maxWidth: screen.size.width * 0.95,
                        maxHeight: screen.size.height * 0.95
                    )
                    .overlay {
                        GeometryReader { bodyGeo in
                            ZStack {
                                // ━━━ Layer 3: Digital LCD ━━━
                                DigitalLCDView(geo: bodyGeo)

                                // ━━━ Layer 4: Hotspots ━━━
                                HotspotOverlay(geo: bodyGeo)
                            }
                        }
                    }

                // ━━━ Layer 5: Lens Drawer ━━━
                LensDrawerView()

                // ━━━ Info Overlay ━━━
                if state.showInfo {
                    infoOverlay
                }

                // ━━━ Debug Label ━━━
                if LayoutConfig.debugMode {
                    debugBanner
                }
            }
            .frame(width: screen.size.width, height: screen.size.height)
        }
        .ignoresSafeArea()
        .overlay {
            if !state.isBooted {
                BootSequenceView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: state.isBooted)
        .animation(.easeInOut(duration: 0.2), value: state.showInfo)
    }

    // MARK: - Debug Banner

    private var debugBanner: some View {
        VStack {
            HStack {
                Text("⚙️ CALIBRATION MODE")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.yellow)
                    .cornerRadius(6)
                Spacer()
            }
            .padding(.leading, 16)
            .padding(.top, 8)
            Spacer()
        }
    }

    // MARK: - Info Overlay

    private var infoOverlay: some View {
        VStack(spacing: 12) {
            infoRow("Shutter", state.shutterSpeed)
            infoRow("Aperture", state.aperture)
            infoRow("ISO", state.iso)
            infoRow("Lens", "\(state.selectedLens)mm")
            infoRow("AE Lock", state.aeLocked ? "ON" : "OFF")

            Divider().background(Color.white.opacity(0.3))

            Text("Tap any camera button to interact")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
        }
        .padding(20)
        .frame(width: 220)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.4), radius: 12)
        )
        .transition(.scale.combined(with: .opacity))
        .onTapGesture {
            state.toggleInfo()
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.6))
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(.green)
        }
    }
}
