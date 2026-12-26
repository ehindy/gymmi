import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Rest-timer audio prompts using the bundled MP3s
/// (thirtySeconds / fifteenSeconds / getReady / countdown), on the
/// schedule: "30 seconds" at T-30, "15 seconds" at T-15,
/// "Get ready" at T-5, and the 3-second countdown beeps at T-3.
/// No text-to-speech: if a file is missing the cue is skipped.
@MainActor
public final class RestCuePlayer: NSObject, ObservableObject {
    public static let shared = RestCuePlayer()

    @Published public var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: Self.defaultsKey) }
    }
    private static let defaultsKey = "gymmi.restCueSoundsEnabled"

    #if canImport(AVFoundation)
    private var players: [String: AVAudioPlayer] = [:]
    private var activePlayer: AVAudioPlayer?
    #endif

    private override init() {
        if UserDefaults.standard.object(forKey: Self.defaultsKey) == nil {
            isEnabled = true
        } else {
            isEnabled = UserDefaults.standard.bool(forKey: Self.defaultsKey)
        }
        super.init()
    }

    public func handleRestTick(remaining: Int, preferHebrew: Bool) {
        guard isEnabled else { return }
        switch remaining {
        case 30: playCue(named: "thirtySeconds")
        case 15: playCue(named: "fifteenSeconds")
        case 5: playCue(named: "getReady")
        case 3: playCue(named: "countdown")
        default: break
        }
    }

    private func playCue(named name: String) {
        #if canImport(AVFoundation)
        configureAudioSession()
        guard let player = loadPlayer(named: name) else { return }
        activePlayer?.stop()
        player.currentTime = 0
        player.volume = 0.9
        player.play()
        activePlayer = player
        #endif
    }

    #if canImport(AVFoundation)
    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.duckOthers, .mixWithOthers])
        try? session.setActive(true)
    }

    private func loadPlayer(named name: String) -> AVAudioPlayer? {
        if let cached = players[name] { return cached }
        // Sounds ship in the Sounds folder reference (and fall back to
        // the bundle root).
        let url = Bundle.main.url(forResource: name, withExtension: "mp3", subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: name, withExtension: "mp3")
        guard let url, let player = try? AVAudioPlayer(contentsOf: url) else {
            return nil
        }
        player.delegate = self
        player.prepareToPlay()
        players[name] = player
        return player
    }
    #endif
}

#if canImport(AVFoundation)
extension RestCuePlayer: AVAudioPlayerDelegate {
    nonisolated public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
#endif
