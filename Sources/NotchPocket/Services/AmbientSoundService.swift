import AVFoundation
import Foundation
import Observation

private final class AmbientDSPState: @unchecked Sendable {
    var rain: Float = 0
    var waves: Float = 0
    var fire: Float = 0
    var brown: Float = 0
    var pink: Float = 0
    var master: Float = 0.8

    // Filter state (accessed only on audio render thread)
    var b0: Float = 0
    var b1: Float = 0
    var b2: Float = 0
    var rainLP: Float = 0
    var waveLP: Float = 0
    var fireLP: Float = 0
    var brownState: Float = 0
    var wavePhase: Double = 0
    var rngState: UInt64 = 0x123456789ABCDEF

    func nextNoise() -> Float {
        // Fast allocation-free xorshift64* PRNG
        var x = rngState
        x ^= x >> 12
        x ^= x << 25
        x ^= x >> 27
        rngState = x
        let val = x &* 2685821657736338717
        return (Float(val >> 40) / Float(1 << 24)) * 2.0 - 1.0
    }
}

@MainActor
@Observable
final class AmbientSoundService {
    var rainLevel: Float = 0 { didSet { syncState() } }
    var wavesLevel: Float = 0 { didSet { syncState() } }
    var fireLevel: Float = 0 { didSet { syncState() } }
    var brownLevel: Float = 0 { didSet { syncState() } }
    var pinkLevel: Float = 0 { didSet { syncState() } }
    var masterVolume: Float = 0.7 { didSet { syncState() } }
    var isMuted: Bool = false { didSet { syncState() } }

    private let dsp = AmbientDSPState()
    private var engine: AVAudioEngine?

    var isPlaying: Bool {
        engine != nil && !isMuted && hasAnyActiveChannel
    }

    var hasAnyActiveChannel: Bool {
        rainLevel > 0.01 || wavesLevel > 0.01 || fireLevel > 0.01 || brownLevel > 0.01 || pinkLevel > 0.01
    }

    func applyPreset(_ preset: String) {
        isMuted = false
        switch preset {
        case "Rainy Cafe":
            rainLevel = 0.65; wavesLevel = 0.0; fireLevel = 0.35; brownLevel = 0.2; pinkLevel = 0.0
        case "Deep Focus":
            rainLevel = 0.25; wavesLevel = 0.0; fireLevel = 0.0; brownLevel = 0.6; pinkLevel = 0.15
        case "Ocean Night":
            rainLevel = 0.15; wavesLevel = 0.7; fireLevel = 0.25; brownLevel = 0.0; pinkLevel = 0.0
        default:
            stopAll()
        }
    }

    func stopAll() {
        rainLevel = 0
        wavesLevel = 0
        fireLevel = 0
        brownLevel = 0
        pinkLevel = 0
        teardownEngine()
    }

    private func syncState() {
        dsp.rain = rainLevel
        dsp.waves = wavesLevel
        dsp.fire = fireLevel
        dsp.brown = brownLevel
        dsp.pink = pinkLevel
        dsp.master = isMuted ? 0 : masterVolume

        if hasAnyActiveChannel && !isMuted {
            ensureEngineStarted()
        } else {
            teardownEngine()
        }
    }

    private func ensureEngineStarted() {
        guard engine == nil else { return }
        let newEngine = AVAudioEngine()
        let outputFormat = newEngine.outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) ?? outputFormat
        let state = dsp

        let sourceNode = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let dt = 1.0 / sampleRate

            for frame in 0..<Int(frameCount) {
                let w = state.nextNoise()

                // Rain: soft low-pass filtered noise
                state.rainLP += 0.16 * (w - state.rainLP)
                let rain = state.rainLP * state.rain * 0.45

                // Waves: slow LFO modulated filtered noise
                state.wavePhase += dt * 0.11
                if state.wavePhase > 1.0 { state.wavePhase -= 1.0 }
                let lfo = Float(0.35 + 0.65 * (0.5 + 0.5 * sin(state.wavePhase * 2.0 * .pi)))
                state.waveLP += 0.04 * (w - state.waveLP)
                let waves = state.waveLP * lfo * state.waves * 0.55

                // Fireplace: warm rumble + occasional crackle
                state.fireLP += 0.025 * (w - state.fireLP)
                let crackle: Float = w > 0.996 ? (w - 0.996) * 140.0 : 0
                let fire = (state.fireLP * 0.5 + crackle * 0.35) * state.fire * 0.5

                // Brown noise: integrated white noise
                state.brownState = (state.brownState + 0.02 * w) / 1.02
                let brown = state.brownState * 3.0 * state.brown * 0.45

                // Pink noise (Paul Kellet compact approximation)
                state.b0 = 0.99765 * state.b0 + w * 0.0990460
                state.b1 = 0.96300 * state.b1 + w * 0.2965164
                state.b2 = 0.57000 * state.b2 + w * 1.0526913
                let pink = (state.b0 + state.b1 + state.b2 + w * 0.1848) * 0.08 * state.pink

                let mixed = max(-0.95, min(0.95, (rain + waves + fire + brown + pink) * state.master))
                for buffer in abl {
                    let ptr = buffer.mData?.assumingMemoryBound(to: Float.self)
                    ptr?[frame] = mixed
                }
            }
            return noErr
        }

        newEngine.attach(sourceNode)
        newEngine.connect(sourceNode, to: newEngine.mainMixerNode, format: format)
        do {
            try newEngine.start()
            engine = newEngine
        } catch {
            engine = nil
        }
    }

    private func teardownEngine() {
        engine?.stop()
        engine = nil
    }
}
