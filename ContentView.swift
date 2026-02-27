import SwiftUI

/// Root view assembling the 5-layer ZStack architecture.
/// Uses UIImage intrinsic size to compute exact rendered dimensions
/// so proportional hotspots lock perfectly on every screen size.
struct ContentView: View {

    @Environment(CameraState.self) private var state

    var body: some View {
        GeometryReader { screen in
            let screenW = screen.size.width
            let screenH = screen.size.height

            // Calculate the exact rendered size of CameraBody
            // based on its intrinsic aspect ratio.
            let bodySize = fittedImageSize(
                named: "CameraBody",
                in: CGSize(width: screenW * 0.95, height: screenH * 0.95)
            )

            ZStack {
                // ━━━ Layer 1: Ambient World (blurred background) ━━━
                Image("PortraitBackground")
                    .resizable()
                    .scaledToFill()
                    .blur(radius: 30)
                    .frame(width: screenW * 1.15, height: screenH * 1.15)
                    .clipped()

                // ━━━ Layers 2–4: Camera Body + LCD + Hotspots ━━━
                Image("CameraBody")
                    .resizable()
                    .frame(width: bodySize.width, height: bodySize.height)
                    .overlay {
                        // This GeometryReader now reports EXACTLY
                        // (bodySize.width x bodySize.height) on every device.
                        GeometryReader { bodyGeo in
                            ZStack {
                                // ━━━ Layer 3: Digital LCD ━━━
                                DigitalLCDView(geo: bodyGeo)

                                // ━━━ Layer 4: Hotspots ━━━
                                HotspotOverlay(geo: bodyGeo)

                                // ━━━ Scroll Wheel ━━━
                                ScrollWheelView(geo: bodyGeo)

                                // ━━━ Active Setting Popup ━━━
                                if state.activeSetting != nil {
                                    ActiveSettingPopup()
                                }
                            }
                        }
                    }

                // ━━━ Layer 5: Lens Drawer ━━━
                LensDrawerView()
                    .frame(width: screenW, height: screenH)
                    .padding(.trailing, 8)

                // ━━━ Info Overlay ━━━
                if state.showInfo {
                    infoOverlay
                }

                // ━━━ Debug Banner ━━━
                if LayoutConfig.debugMode {
                    debugBanner
                }
            }
            .frame(width: screenW, height: screenH)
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
        .animation(.spring(response: 0.3), value: state.activeSetting != nil)
    }

    // MARK: - Exact Image Sizing

    /// Calculates the aspect-fit size of a named image asset within a container.
    /// This guarantees the overlay GeometryReader reports the exact image bounds.
    private func fittedImageSize(named name: String, in container: CGSize) -> CGSize {
        guard let img = UIImage(named: name) else { return container }
        let imgAspect = img.size.width / img.size.height
        let containerAspect = container.width / container.height

        if imgAspect > containerAspect {
            // Image is wider → width-limited
            let w = container.width
            let h = w / imgAspect
            return CGSize(width: w, height: h)
        } else {
            // Image is taller → height-limited
            let h = container.height
            let w = h * imgAspect
            return CGSize(width: w, height: h)
        }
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

// MARK: - Active Setting Popup

/// Small glassmorphic popup showing which setting is active + its current value.
struct ActiveSettingPopup: View {

    @Environment(CameraState.self) private var state

    var body: some View {
        if let setting = state.activeSetting {
            VStack(spacing: 4) {
                Text(setting.rawValue)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.7))
                Text(state.activeSettingValue)
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundStyle(.green)
                Text("↻ use scroll wheel")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.5), radius: 6)
            )
            .transition(.scale.combined(with: .opacity))
        }
    }
}
