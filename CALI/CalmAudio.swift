import AVFoundation
import Foundation
import UIKit

enum CalmSoundKind: String, CaseIterable, Identifiable, Codable {
    case chime = "chime"
    case gong = "gong"
    case bowl = "bowl"
    case bell = "bell"
    case wood = "wood"
    case triple = "triple"
    case beep = "beep"
    case retroWatch = "retrowatch"
    case casio = "casio"
    case boxingBell = "boxingbell"
    case classicAlarm = "alarm"
    case silent = "silent"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .chime: "🔔 Rauhallinen sointu"
        case .gong: "🌊 Pehmeä gong"
        case .bowl: "🎐 Tiibetin malja"
        case .bell: "🛎️ Kuntosalikello"
        case .wood: "🪵 Marimba / Puupalkki"
        case .triple: "🎵 Kolmoissignaali"
        case .beep: "⚡ Selkeä merkkiääni"
        case .retroWatch: "⌚ Retro digitaalikello"
        case .casio: "⌚ Casio-käsikello (Piip-Piip)"
        case .boxingBell: "🥊 Nyrkkeilykello (Ding-Ding)"
        case .classicAlarm: "⏰ Klassinen herätyspiippi"
        case .silent: "🔇 Hiljainen"
        }
    }

    var notificationSoundFilename: String? {
        self == .silent ? nil : "cali-\(rawValue).wav"
    }
}

private enum WaveShape {
    case sine, triangle, square
}

private struct ToneSpec {
    let startAt: Double
    let freq: Double
    let dur: Double
    let amp: Double
    let wave: WaveShape
    let attack: Double
    let endFreq: Double?
}

final class CalmSoundEngine {
    static let shared = CalmSoundEngine()
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var silentLoopPlayer: AVAudioPlayerNode?
    private var keepAliveActive = false

    private init() {
        ensureNotificationSoundFiles()
    }

    // MARK: - Background Audio Keep-Alive (plays cleanly alongside Spotify/Music)

    /// Keeps audio session active in background while a timer is running so
    /// 3-2-1 ticks and completion sounds ring even when the user switches apps or locks screen.
    func setBackgroundKeepAlive(_ active: Bool) {
        guard active != keepAliveActive else { return }
        keepAliveActive = active

        if active {
            configureAudioSession(forPlayback: true)
            ensureEngineReady()
            guard let eng = engine, let silentNode = silentLoopPlayer,
                  let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1),
                  let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44100) else { return }
            buffer.frameLength = 44100
            if let ch = buffer.floatChannelData?[0] {
                for i in 0..<44100 { ch[i] = 0 }
            }
            if !eng.isRunning {
                try? eng.start()
            }
            silentNode.stop()
            silentNode.scheduleBuffer(buffer, at: nil, options: [.loops], completionHandler: nil)
            silentNode.play()
        } else {
            silentLoopPlayer?.stop()
        }
    }

    private func configureAudioSession(forPlayback: Bool) {
        do {
            let session = AVAudioSession.sharedInstance()
            if forPlayback {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            } else {
                try session.setCategory(.ambient, options: [.mixWithOthers])
            }
            try session.setActive(true)
        } catch {}
    }

    private func ensureEngineReady() {
        guard engine == nil else { return }
        let eng = AVAudioEngine()
        let node = AVAudioPlayerNode()
        let silent = AVAudioPlayerNode()
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1) else { return }
        eng.attach(node)
        eng.attach(silent)
        eng.connect(node, to: eng.mainMixerNode, format: format)
        eng.connect(silent, to: eng.mainMixerNode, format: format)
        engine = eng
        player = node
        silentLoopPlayer = silent
    }

    // MARK: - Synthesis & Playback

    private func gainScale(volume: Int) -> Double {
        let v = min(100.0, max(0.0, Double(volume))) / 100.0
        guard v > 0 else { return 0 }
        return pow(v, 1.45) * 0.48
    }

    func playTick(kind: CalmSoundKind, volume: Int) {
        DispatchQueue.main.async {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        guard kind != .silent else { return }
        let scale = gainScale(volume: volume)
        guard scale > 0 else { return }
        let spec = ToneSpec(startAt: 0, freq: 660, dur: 0.09, amp: scale * 0.35, wave: .sine, attack: 0.008, endFreq: nil)
        renderAndPlay(tones: [spec], totalDuration: 0.14)
    }

    func play(_ kind: CalmSoundKind, volume: Int = 75) {
        DispatchQueue.main.async {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        guard kind != .silent else { return }
        let scale = gainScale(volume: volume)
        guard scale > 0 else { return }
        let (tones, totalDuration) = toneSpec(for: kind, scale: scale)
        renderAndPlay(tones: tones, totalDuration: totalDuration)
    }

    private func toneSpec(for kind: CalmSoundKind, scale: Double) -> ([ToneSpec], Double) {
        switch kind {
        case .gong:
            let freqs = [220.0, 329.63, 440.0, 659.25]
            let tones = freqs.enumerated().map { i, f in
                ToneSpec(startAt: Double(i) * 0.035, freq: f, dur: 2.7, amp: scale * (i == 0 ? 0.55 : 0.32), wave: .sine, attack: 0.04, endFreq: nil)
            }
            return (tones, 2.9)
        case .bowl:
            let freqs = [293.66, 295.4, 587.33, 880.0]
            let tones = freqs.enumerated().map { i, f in
                ToneSpec(startAt: Double(i) * 0.02, freq: f, dur: 3.1, amp: scale * (i < 2 ? 0.42 : 0.18), wave: .sine, attack: 0.08, endFreq: nil)
            }
            return (tones, 3.25)
        case .bell:
            let freqs = [880.0, 1318.5, 1760.0, 2349.3]
            let tones = freqs.enumerated().map { i, f in
                ToneSpec(startAt: 0, freq: f, dur: 1.35 - Double(i) * 0.18, amp: scale * (0.45 / Double(i + 1)), wave: .triangle, attack: 0.006, endFreq: nil)
            }
            return (tones, 1.45)
        case .wood:
            let freqs = [392.0, 523.25, 659.25]
            let tones = freqs.enumerated().map { i, f in
                ToneSpec(startAt: Double(i) * 0.14, freq: f, dur: 0.32, amp: scale * 0.65, wave: .triangle, attack: 0.006, endFreq: f * 0.985)
            }
            return (tones, 0.72)
        case .triple:
            let freqs = [523.25, 659.25, 880.0]
            let tones = freqs.enumerated().map { i, f in
                ToneSpec(startAt: Double(i) * 0.19, freq: f, dur: 0.22, amp: scale * 0.65, wave: .sine, attack: 0.01, endFreq: nil)
            }
            return (tones, 0.72)
        case .beep:
            let tones = [0.0, 0.22].map { off in
                ToneSpec(startAt: off, freq: 987.77, dur: 0.15, amp: scale * 0.42, wave: .square, attack: 0.008, endFreq: nil)
            }
            return (tones, 0.45)
        case .retroWatch:
            // Classic 80s digital stopwatch double-chirp ("bi-bip ... bi-bip")
            let starts = [0.0, 0.11, 0.42, 0.53]
            let tones = starts.map { off in
                ToneSpec(startAt: off, freq: 2093.0, dur: 0.075, amp: scale * 0.46, wave: .square, attack: 0.003, endFreq: nil)
            }
            return (tones, 0.72)
        case .casio:
            // Iconic Casio F-91W / G-Shock 4096 Hz piezo wristwatch double-beep
            let starts = [0.0, 0.095, 0.34, 0.435]
            let tones = starts.map { off in
                ToneSpec(startAt: off, freq: 4096.0, dur: 0.055, amp: scale * 0.40, wave: .square, attack: 0.002, endFreq: nil)
            }
            return (tones, 0.58)
        case .boxingBell:
            // Classic ringside brass bell ("DING-DING!") with metallic overtones
            var tones: [ToneSpec] = []
            for strike in [0.0, 0.34] {
                tones.append(ToneSpec(startAt: strike, freq: 740.0, dur: 1.05, amp: scale * 0.48, wave: .triangle, attack: 0.003, endFreq: nil))
                tones.append(ToneSpec(startAt: strike, freq: 1480.0, dur: 0.85, amp: scale * 0.30, wave: .sine, attack: 0.003, endFreq: nil))
                tones.append(ToneSpec(startAt: strike, freq: 2110.0, dur: 0.65, amp: scale * 0.20, wave: .sine, attack: 0.003, endFreq: nil))
                tones.append(ToneSpec(startAt: strike, freq: 2960.0, dur: 0.45, amp: scale * 0.14, wave: .sine, attack: 0.002, endFreq: nil))
            }
            return (tones, 1.50)
        case .classicAlarm:
            // Classic 4-pulse digital alarm clock ("pip-pip-pip-pip")
            let starts = [0.0, 0.14, 0.28, 0.42]
            let tones = starts.map { off in
                ToneSpec(startAt: off, freq: 1567.98, dur: 0.09, amp: scale * 0.44, wave: .square, attack: 0.004, endFreq: nil)
            }
            return (tones, 0.65)
        case .chime:
            let freqs = [523.25, 659.25, 783.99]
            let tones = freqs.enumerated().map { i, f in
                ToneSpec(startAt: Double(i) * 0.16, freq: f, dur: 1.7, amp: scale * 0.48, wave: .sine, attack: 0.03, endFreq: nil)
            }
            return (tones, 2.15)
        case .silent:
            return ([], 0)
        }
    }

    private func synthesizeSamples(tones: [ToneSpec], totalDuration: Double, sampleRate: Double = 44100) -> [Float] {
        let count = max(1, Int(sampleRate * totalDuration))
        var samples = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            var sample = 0.0
            for tone in tones {
                guard t >= tone.startAt && t <= tone.startAt + tone.dur else { continue }
                let dt = t - tone.startAt
                let attack = min(1.0, dt / max(0.002, tone.attack))
                let decayRate = 4.6 / max(0.05, tone.dur)
                let env = attack * exp(-dt * decayRate)
                let curFreq: Double
                if let ef = tone.endFreq {
                    let frac = min(1.0, dt / max(0.001, tone.dur))
                    curFreq = tone.freq * pow(ef / tone.freq, frac)
                } else {
                    curFreq = tone.freq
                }
                let phase = 2.0 * .pi * curFreq * dt
                let raw: Double
                switch tone.wave {
                case .sine: raw = sin(phase)
                case .triangle: raw = (2.0 / .pi) * asin(sin(phase))
                case .square: raw = sin(phase) >= 0 ? 0.65 : -0.65
                }
                sample += raw * env * min(0.65, tone.amp)
            }
            samples[i] = Float(max(-0.92, min(0.92, sample)))
        }
        return samples
    }

    private func renderAndPlay(tones: [ToneSpec], totalDuration: Double) {
        configureAudioSession(forPlayback: true)
        ensureEngineReady()

        let sampleRate: Double = 44100
        let samples = synthesizeSamples(tones: tones, totalDuration: totalDuration, sampleRate: sampleRate)
        let frameCount = AVAudioFrameCount(samples.count)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        if let ch = buffer.floatChannelData?[0] {
            for i in 0..<samples.count { ch[i] = samples[i] }
        }

        guard let eng = engine, let node = player else { return }
        if !eng.isRunning {
            try? eng.start()
        }
        node.stop()
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        node.play()
    }

    // MARK: - Custom Notification .wav Files in Library/Sounds/

    /// Generates lightweight 16-bit PCM WAV files into `Library/Sounds/` so iOS
    /// plays the exact chosen CALI sound even if the app is suspended or killed in background.
    func ensureNotificationSoundFiles() {
        guard let libDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first else { return }
        let soundsDir = libDir.appendingPathComponent("Sounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: soundsDir, withIntermediateDirectories: true)

        let sr = 22050
        for kind in CalmSoundKind.allCases {
            guard let filename = kind.notificationSoundFilename else { continue }
            let dest = soundsDir.appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: dest.path) { continue }
            let (tones, totalDuration) = toneSpec(for: kind, scale: 0.42)
            let samples = synthesizeSamples(tones: tones, totalDuration: totalDuration, sampleRate: Double(sr))
            let wav = buildWavData(samples: samples, sampleRate: sr)
            try? wav.write(to: dest, options: .atomic)
        }
    }

    private func buildWavData(samples: [Float], sampleRate: Int) -> Data {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate * Int(numChannels) * Int(bitsPerSample) / 8)
        let blockAlign = UInt16(numChannels * bitsPerSample / 8)
        let dataSize = UInt32(samples.count * 2)
        let chunkSize = 36 + dataSize

        var data = Data(capacity: Int(44 + dataSize))
        func appendLE<T: FixedWidthInteger>(_ val: T) {
            var v = val.littleEndian
            withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
        }

        data.append(contentsOf: "RIFF".utf8)
        appendLE(chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1)) // PCM
        appendLE(numChannels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)

        for s in samples {
            let clamped = max(-1.0, min(1.0, s))
            let pcm = Int16(clamped * Float(Int16.max))
            appendLE(pcm)
        }
        return data
    }
}
