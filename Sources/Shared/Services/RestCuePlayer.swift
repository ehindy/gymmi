import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Voice and audio cues for the rest timer (30s, 15s, 3-2-1 countdown, and Get Ready / Go).
/// Uses native on-device speech synthesis so zero external MP3 assets are required.
@MainActor
public final class RestCuePlayer: ObservableObject {
    public static let shared = RestCuePlayer()
    @Published public var isEnabled: Bool = true

    #if canImport(AVFoundation)
    private let synthesizer = AVSpeechSynthesizer()
    #endif

    private init() {}

    public func handleRestTick(remaining: Int, preferHebrew: Bool) {
        guard isEnabled else { return }
        switch remaining {
        case 30:
            speak(preferHebrew ? "שלושים שניות" : "Thirty seconds", preferHebrew: preferHebrew)
        case 15:
            speak(preferHebrew ? "חמש עשרה שניות" : "Fifteen seconds", preferHebrew: preferHebrew)
        case 3:
            speak("3", preferHebrew: preferHebrew)
        case 2:
            speak("2", preferHebrew: preferHebrew)
        case 1:
            speak("1", preferHebrew: preferHebrew)
        case 0:
            speak(preferHebrew ? "קדימה, סט הבא" : "Get ready", preferHebrew: preferHebrew)
        default:
            break
        }
    }

    private func speak(_ text: String, preferHebrew: Bool) {
        #if canImport(AVFoundation)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.duckOthers, .mixWithOthers])
        try? session.setActive(true)

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: preferHebrew ? "he-IL" : "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.05
        utterance.volume = 0.9
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
        #endif
    }
}
