import SwiftUI

@main
struct CameraApp: App {

    @State private var cameraState = CameraState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(cameraState)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
        }
    }
}
