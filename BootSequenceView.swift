import SwiftUI

/// Boot sequence overlay: lens cap that animates away on tap.
struct BootSequenceView: View {

    @Environment(CameraState.self) private var state

    @State private var capScale: CGFloat    = 1.0
    @State private var capOpacity: Double   = 1.0
    @State private var capRotation: Double  = 0.0

    var body: some View {
        ZStack {
            // Black backdrop
            Color.black
                .ignoresSafeArea()

            // Lens cap image
            Image("CameraCap")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 400, maxHeight: 400)
                .scaleEffect(capScale)
                .rotationEffect(.degrees(capRotation))
                .opacity(capOpacity)

            // Hint text
            VStack {
                Spacer()
                Text("Tap to power on")
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(.bottom, 60)
                    .opacity(capOpacity)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            SoundManager.shared.playStartup()
            withAnimation(.easeIn(duration: 0.6)) {
                capRotation = 90
                capScale = 0.3
                capOpacity = 0.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                state.boot()
            }
        }
    }
}
