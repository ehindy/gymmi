import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Voice and audio cues for the rest timer (30s, 15s, 3-2-1 countdown, and Get Ready / Go).
/// Plays bundled MP3 assets via `AVAudioPlayer`, falling back to on-device speech synthesis
/// if a sound file is unavailable in the current bundle.
@MainActor
public final class RestCuePlayer: ObservableObject {
    public static let shared = RestCuePlayer()
    @Published public var isEnabled: Bool = true

    #if canImport(AVFoundation)
    private let synthesizer = AVSpeechSynthesizer()
    private var players: [String: AVAudioPlayer] = [:]
    private var activePlayer: AVAudioPlayer?
    #endif

    private init() {}

    public func handleRestTick(remaining: Int, preferHebrew: Bool) {
        guard isEnabled else { return }
        switch remaining {
        case 30:
            playCue(named: "thirtySeconds", fallbackText: preferHebrew ? "שלושים שניות" : "Thirty seconds", preferHebrew: preferHebrew)
        case 15:
            playCue(named: "fifteenSeconds", fallbackText: preferHebrew ? "חמש עשרה שניות" : "Fifteen seconds", preferHebrew: preferHebrew)
        case 3:
            playCue(named: "countdown", fallbackText: "3", preferHebrew: preferHebrew)
        case 2:
            playCue(named: "countdown", fallbackText: "2", preferHebrew: preferHebrew)
        case 1:
            playCue(named: "countdown", fallbackText: "1", preferHebrew: preferHebrew)
        case 0:
            playCue(named: "getReady", fallbackText: preferHebrew ? "קדימה, סט הבא" : "Get ready", preferHebrew: preferHebrew)
        default:
            break
        }
    }

    private func playCue(named name: String, fallbackText: String, preferHebrew: Bool) {
        #if canImport(AVFoundation)
        configureAudioSession()

        if let player = loadPlayer(named: name) {
            synthesizer.stopSpeaking(at: .immediate)
            activePlayer?.stop()
            player.currentTime = 0
            player.volume = 0.9
            player.play()
            activePlayer = player
            return
        }

        speak(fallbackText, preferHebrew: preferHebrew)
        #endif
    }

    #if canImport(AVFoundation)
    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.duckOthers, .mixWithOthers])
        try? session.setActive(true)
    }

    private func loadPlayer(named name: String) -> AVAudioPlayer? {
        if let cached = players[name] {
            return cached
        }
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else {
            return nil
        }
        guard let player = try? AVAudioPlayer(contentsOf: url) else {
            return nil
        }
        player.prepareToPlay()
        players[name] = player
        return player
    }
    #endif

    private func speak(_ text: String, preferHebrew: Bool) {
        #if canImport(AVFoundation)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: preferHebrew ? "he-IL" : "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.05
        utterance.volume = 0.9
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
        #endif
    }
}
