import AVFoundation
import Foundation

public enum SoundEvent: String, CaseIterable, Sendable {
    case diceRoll
    case dicePop
    case diceSix
    case tokenMove
    case captureImpact
    case safeShield
    case homeReach
    case myTurn
    case oppTurn
    case lastSecond
    case undoRewind
    case celebrateWin
    case fireworkPop
    case defeat
    case coinCollect
    case chestOpen
    case fusionMerge
    case uiClick
}

/// 100% original, zero-dependency procedural audio synthesizer using AVAudioEngine.
/// Pre-bakes warm PCM buffers (wooden dice rattle, marimba hops, chimes, impacts, fanfare)
/// and plays them through a polyphonic voice pool so rapid game events never cut each other off.
@MainActor
public final class SoundBank {
    public static let shared = SoundBank()

    public var isEnabled: Bool = true

    private let engine = AVAudioEngine()
    private let format: AVAudioFormat
    private var players: [AVAudioPlayerNode] = []
    private var nextVoice: Int = 0
    private var buffers: [SoundEvent: AVAudioPCMBuffer] = [:]
    private var isStarted: Bool = false

    private init() {
        let sampleRate = 44_100.0
        self.format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

        for _ in 0..<8 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            players.append(node)
        }
        engine.mainMixerNode.outputVolume = 0.72
        bakeAllBuffers()
    }

    private func ensureStarted() {
        guard !isStarted else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            isStarted = true
        } catch {
            // Audio unavailable (e.g., headless CI simulator) — degrade silently.
            isStarted = false
        }
    }

    public func play(_ event: SoundEvent, stepPitchIndex: Int = 0, volume: Float = 1.0) {
        guard isEnabled else { return }
        ensureStarted()
        guard isStarted, let baseBuffer = buffers[event] else { return }

        let bufferToPlay: AVAudioPCMBuffer
        if event == .tokenMove && stepPitchIndex > 0 {
            let semitones = min(stepPitchIndex, 8)
            let rate = pow(2.0, Double(semitones) / 12.0)
            bufferToPlay = makeTokenHopBuffer(pitchMultiplier: rate) ?? baseBuffer
        } else {
            bufferToPlay = baseBuffer
        }

        let voice = players[nextVoice]
        nextVoice = (nextVoice + 1) % players.count
        voice.stop()
        voice.volume = volume
        voice.scheduleBuffer(bufferToPlay, at: nil, options: [], completionHandler: nil)
        voice.play()
    }

    // MARK: - Procedural Sound Synthesis

    private func bakeAllBuffers() {
        buffers[.diceRoll] = makeDiceRollBuffer()
        buffers[.dicePop] = makePopBuffer(baseFreq: 520, endFreq: 840, duration: 0.10)
        buffers[.diceSix] = makeChordArpeggio(freqs: [523.25, 659.25, 783.99, 1046.5], stepGap: 0.055, noteDur: 0.34, gain: 0.30)
        buffers[.tokenMove] = makeTokenHopBuffer(pitchMultiplier: 1.0)
        buffers[.captureImpact] = makeCaptureImpactBuffer()
        buffers[.safeShield] = makeChordArpeggio(freqs: [587.33, 880.0, 1174.66], stepGap: 0.045, noteDur: 0.28, gain: 0.26)
        buffers[.homeReach] = makeChordArpeggio(freqs: [523.25, 659.25, 783.99, 1046.5, 1318.5], stepGap: 0.06, noteDur: 0.42, gain: 0.32)
        buffers[.myTurn] = makeChordArpeggio(freqs: [440.0, 659.25], stepGap: 0.07, noteDur: 0.20, gain: 0.22)
        buffers[.oppTurn] = makeChordArpeggio(freqs: [392.0, 329.63], stepGap: 0.06, noteDur: 0.16, gain: 0.16)
        buffers[.lastSecond] = makeWoodTickBuffer(freq: 980, duration: 0.07, gain: 0.26)
        buffers[.undoRewind] = makeSweepBuffer(startFreq: 760, endFreq: 310, duration: 0.28, gain: 0.25)
        buffers[.celebrateWin] = makeChordArpeggio(freqs: [523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], stepGap: 0.075, noteDur: 0.65, gain: 0.32)
        buffers[.fireworkPop] = makeFireworkBuffer()
        buffers[.defeat] = makeChordArpeggio(freqs: [392.0, 349.23, 311.13, 261.63], stepGap: 0.11, noteDur: 0.38, gain: 0.24)
        buffers[.coinCollect] = makeChordArpeggio(freqs: [1318.5, 1760.0], stepGap: 0.045, noteDur: 0.18, gain: 0.22)
        buffers[.chestOpen] = makeChordArpeggio(freqs: [392.0, 523.25, 659.25, 783.99, 1046.5], stepGap: 0.08, noteDur: 0.55, gain: 0.32)
        buffers[.fusionMerge] = makeSweepBuffer(startFreq: 260, endFreq: 1040, duration: 0.55, gain: 0.28)
        buffers[.uiClick] = makeWoodTickBuffer(freq: 740, duration: 0.038, gain: 0.18)
    }

    private func makeBuffer(duration: Double, generator: (Int, Double) -> Float) -> AVAudioPCMBuffer? {
        let count = AVAudioFrameCount(max(1, Int(format.sampleRate * duration)))
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { return nil }
        buf.frameLength = count
        guard let ptr = buf.floatChannelData?[0] else { return nil }
        let sr = format.sampleRate
        for i in 0..<Int(count) {
            ptr[i] = max(-0.95, min(0.95, generator(i, Double(i) / sr)))
        }
        return buf
    }

    private func makeDiceRollBuffer() -> AVAudioPCMBuffer? {
        // Multi-bounce wooden cup/table clacks across 0.52 s
        let hits: [(t: Double, freq: Double, amp: Double)] = [
            (0.00, 420, 0.32), (0.06, 540, 0.26), (0.13, 390, 0.30),
            (0.20, 610, 0.24), (0.28, 460, 0.28), (0.37, 570, 0.22),
            (0.45, 490, 0.18)
        ]
        var noiseSeed: UInt64 = 0x5DEECE66D
        func nextNoise() -> Double {
            noiseSeed = noiseSeed &* 6364136223846793005 &+ 1442695040888963407
            return (Double(Int64(bitPattern: noiseSeed) >> 33) / Double(Int32.max))
        }
        return makeBuffer(duration: 0.55) { _, t in
            var sample = 0.0
            let n = nextNoise()
            for h in hits where t >= h.t {
                let dt = t - h.t
                if dt < 0.055 {
                    let env = exp(-dt * 72.0)
                    let tone = sin(2.0 * .pi * h.freq * dt) * 0.72 + sin(2.0 * .pi * h.freq * 2.15 * dt) * 0.28
                    sample += (tone * 0.75 + n * 0.25) * env * h.amp
                }
            }
            return Float(sample)
        }
    }

    private func makeTokenHopBuffer(pitchMultiplier: Double) -> AVAudioPCMBuffer? {
        let baseFreq = 370.0 * pitchMultiplier
        return makeBuffer(duration: 0.11) { _, t in
            let env = exp(-t * 34.0)
            let sweep = baseFreq * (1.0 + 0.22 * exp(-t * 45.0))
            let s = sin(2.0 * .pi * sweep * t) * 0.78 + sin(2.0 * .pi * sweep * 2.0 * t) * 0.22
            return Float(s * env * 0.30)
        }
    }

    private func makePopBuffer(baseFreq: Double, endFreq: Double, duration: Double) -> AVAudioPCMBuffer? {
        return makeBuffer(duration: duration) { _, t in
            let p = t / duration
            let freq = baseFreq + (endFreq - baseFreq) * p
            let env = sin(.pi * min(1.0, p)) * exp(-t * 16.0)
            return Float(sin(2.0 * .pi * freq * t) * env * 0.35)
        }
    }

    private func makeCaptureImpactBuffer() -> AVAudioPCMBuffer? {
        var seed: UInt64 = 0x123456789ABCDEF
        return makeBuffer(duration: 0.36) { _, t in
            seed = seed &* 6364136223846793005 &+ 1
            let noise = Double(Int64(bitPattern: seed) >> 33) / Double(Int32.max)
            let punchFreq = 165.0 * exp(-t * 9.0) + 48.0
            let punch = sin(2.0 * .pi * punchFreq * t) * exp(-t * 12.0) * 0.45
            let crack = noise * exp(-t * 40.0) * 0.30
            let slide = t > 0.06 ? sin(2.0 * .pi * (620.0 - t * 1100.0) * t) * exp(-(t - 0.06) * 10.0) * 0.20 : 0.0
            return Float(punch + crack + slide)
        }
    }

    private func makeFireworkBuffer() -> AVAudioPCMBuffer? {
        var seed: UInt64 = 0x987654321
        return makeBuffer(duration: 0.42) { _, t in
            seed = seed &* 6364136223846793005 &+ 1
            let n = Double(Int64(bitPattern: seed) >> 33) / Double(Int32.max)
            let boom = sin(2.0 * .pi * (120.0 * exp(-t * 8.0)) * t) * exp(-t * 11.0) * 0.34
            let crackle = n * exp(-t * 8.5) * (0.18 + 0.14 * sin(t * 180.0))
            return Float(boom + crackle)
        }
    }

    private func makeWoodTickBuffer(freq: Double, duration: Double, gain: Double) -> AVAudioPCMBuffer? {
        return makeBuffer(duration: duration) { _, t in
            let env = exp(-t * (4.5 / duration))
            let s = sin(2.0 * .pi * freq * t) * 0.8 + sin(2.0 * .pi * freq * 1.5 * t) * 0.2
            return Float(s * env * gain)
        }
    }

    private func makeSweepBuffer(startFreq: Double, endFreq: Double, duration: Double, gain: Double) -> AVAudioPCMBuffer? {
        return makeBuffer(duration: duration) { _, t in
            let p = t / duration
            let freq = startFreq + (endFreq - startFreq) * p
            let env = sin(.pi * p)
            let s = sin(2.0 * .pi * freq * t) * 0.7 + sin(2.0 * .pi * freq * 1.5 * t) * 0.3
            return Float(s * env * gain)
        }
    }

    private func makeChordArpeggio(freqs: [Double], stepGap: Double, noteDur: Double, gain: Double) -> AVAudioPCMBuffer? {
        let totalDur = Double(freqs.count) * stepGap + noteDur
        return makeBuffer(duration: totalDur) { _, t in
            var sum = 0.0
            for (idx, freq) in freqs.enumerated() {
                let start = Double(idx) * stepGap
                if t >= start {
                    let dt = t - start
                    if dt < noteDur {
                        let attack = min(1.0, dt / 0.008)
                        let decay = exp(-dt * (4.2 / noteDur))
                        let wave = sin(2.0 * .pi * freq * dt) * 0.78 + sin(2.0 * .pi * freq * 2.0 * dt) * 0.22
                        sum += wave * attack * decay
                    }
                }
            }
            return Float(sum * gain / max(1.0, sqrt(Double(freqs.count) * 0.55)))
        }
    }
}
