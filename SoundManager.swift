import AVFoundation
import UIKit

/// Singleton audio manager that loads sounds from the Asset Catalog via NSDataAsset.
final class SoundManager: @unchecked Sendable {

    static let shared = SoundManager()

    private var startupPlayer: AVAudioPlayer?
    private var shutterPlayer: AVAudioPlayer?

    private init() {
        startupPlayer = loadPlayer(named: "startupaudio")
        shutterPlayer = loadPlayer(named: "shutteraudio")
    }

    // MARK: - Public

    func playStartup() {
        startupPlayer?.currentTime = 0
        startupPlayer?.play()
    }

    func playShutter() {
        shutterPlayer?.currentTime = 0
        shutterPlayer?.play()
    }

    // MARK: - Private

    private func loadPlayer(named name: String) -> AVAudioPlayer? {
        guard let asset = NSDataAsset(name: name) else {
            print("⚠️ SoundManager: NSDataAsset '\(name)' not found.")
            return nil
        }
        do {
            let player = try AVAudioPlayer(data: asset.data)
            player.prepareToPlay()
            return player
        } catch {
            print("⚠️ SoundManager: Failed to init player for '\(name)': \(error)")
            return nil
        }
    }
}
