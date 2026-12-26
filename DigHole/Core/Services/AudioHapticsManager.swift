import AVFoundation
import CoreHaptics
import UIKit

/// 프로시저럴 사운드(AVAudioEngine) 및 촉각 피드백(CoreHaptics) 매니저
/// 외부 오디오 파일 없이 즉각적인 손맛과 청각 피드백을 제공하며 시뮬레이터에서도 안전하게 동작합니다.
final class AudioHapticsManager {
    static let shared = AudioHapticsManager()

    var soundEnabled: Bool = true
    var hapticsEnabled: Bool = true

    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var audioFormat: AVAudioFormat?
    private var hapticEngine: CHHapticEngine?

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let notificationHaptic = UINotificationFeedbackGenerator()

    private init() {
        setupAudio()
        setupHaptics()
    }

    private func setupAudio() {
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
        guard let format else { return }

        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.25

        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            self.audioEngine = engine
            self.playerNode = player
            self.audioFormat = format
        } catch {
            // 시뮬레이터나 오디오 비활성 환경에서는 조용히 무시
        }
    }

    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try CHHapticEngine()
            engine.playsHapticsOnly = true
            try engine.start()
            self.hapticEngine = engine
        } catch {
            self.hapticEngine = nil
        }
    }

    // MARK: - Public Feedback Triggers

    func playRockTap(isFever: Bool) {
        if hapticsEnabled {
            if isFever {
                playCustomHaptic(intensity: 0.85, sharpness: 0.8, duration: 0.05)
            } else {
                lightImpact.impactOccurred()
            }
        }
        if soundEnabled {
            playTone(freqStart: isFever ? 420 : 190, freqEnd: isFever ? 680 : 110, duration: 0.055, noiseMix: 0.35)
        }
    }

    func playUpgrade() {
        if hapticsEnabled {
            notificationHaptic.notificationOccurred(.success)
        }
        if soundEnabled {
            playTone(freqStart: 440, freqEnd: 880, duration: 0.14, noiseMix: 0.0)
        }
    }

    func playCoinSell() {
        if hapticsEnabled {
            mediumImpact.impactOccurred()
        }
        if soundEnabled {
            playTone(freqStart: 920, freqEnd: 1320, duration: 0.10, noiseMix: 0.0)
        }
    }

    func playChestOpen(isGolden: Bool) {
        if hapticsEnabled {
            notificationHaptic.notificationOccurred(.success)
        }
        if soundEnabled {
            playTone(freqStart: isGolden ? 587 : 440, freqEnd: isGolden ? 1567 : 988, duration: 0.24, noiseMix: 0.02)
        }
    }

    func playFeverActivate() {
        if hapticsEnabled {
            playCustomHaptic(intensity: 1.0, sharpness: 0.9, duration: 0.22)
        }
        if soundEnabled {
            playTone(freqStart: 260, freqEnd: 1040, duration: 0.28, noiseMix: 0.12)
        }
    }

    func playBossHit(defeated: Bool) {
        if hapticsEnabled {
            if defeated {
                notificationHaptic.notificationOccurred(.success)
            } else {
                heavyImpact.impactOccurred()
            }
        }
        if soundEnabled {
            if defeated {
                playTone(freqStart: 330, freqEnd: 1320, duration: 0.35, noiseMix: 0.1)
            } else {
                playTone(freqStart: 150, freqEnd: 75, duration: 0.09, noiseMix: 0.45)
            }
        }
    }

    // MARK: - Internal Synthesis

    private func playTone(freqStart: Double, freqEnd: Double, duration: Double, noiseMix: Double) {
        guard let engine = audioEngine, let player = playerNode, let format = audioFormat else { return }
        if !engine.isRunning {
            try? engine.start()
        }
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount

        guard let channel = buffer.floatChannelData?[0] else { return }
        var phase: Double = 0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = freqStart + (freqEnd - freqStart) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            let envelope = sin(Double.pi * min(1.0, t * 8.0)) * (1.0 - t)
            let sine = sin(phase)
            let noise = Double.random(in: -1.0...1.0)
            let sample = (sine * (1.0 - noiseMix) + noise * noiseMix) * envelope * 0.45
            channel[i] = Float(sample)
        }

        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    private func playCustomHaptic(intensity: Float, sharpness: Float, duration: TimeInterval) {
        guard let engine = hapticEngine else {
            heavyImpact.impactOccurred()
            return
        }
        let intensityParam = CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity)
        let sharpnessParam = CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [intensityParam, sharpnessParam],
            relativeTime: 0,
            duration: duration
        )
        if let pattern = try? CHHapticPattern(events: [event], parameters: []),
           let player = try? engine.makePlayer(with: pattern) {
            try? engine.start()
            try? player.start(atTime: 0)
        }
    }
}
