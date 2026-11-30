import Foundation
import AVFoundation
import Combine

/// Procedural offline ambient soundscape synthesizer for Focus Mode & Reading.
/// Generates gentle filtered noise (Brown Noise, Soft Rain, Ocean Surf) with zero external audio files.
@MainActor
public final class AmbientSoundscapePlayer: ObservableObject {
    public static let shared = AmbientSoundscapePlayer()

    public enum Soundscape: String, CaseIterable, Identifiable {
        case off = "Off"
        case brownNoise = "Warm Brown Noise"
        case softRain = "Soft Rain"
        case oceanBreath = "Ocean Swell"

        public var id: String { rawValue }
        public var symbol: String {
            switch self {
            case .off: return "speaker.slash"
            case .brownNoise: return "waveform"
            case .softRain: return "cloud.rain.fill"
            case .oceanBreath: return "water.waves"
            }
        }
    }

    @Published public private(set) var activeSoundscape: Soundscape = .off
    @Published public var volume: Float = 0.22 {
        didSet { engine.mainMixerNode.outputVolume = volume }
    }

    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?

    private init() {}

    public func select(_ soundscape: Soundscape) {
        if activeSoundscape == soundscape {
            stop()
            return
        }
        stop()
        guard soundscape != .off else { return }

        let format = engine.outputNode.inputFormat(forBus: 0)
        let sampleRate = Float(format.sampleRate > 0 ? format.sampleRate : 44100)
        var lastOut: Float = 0
        var lfoPhase: Float = 0
        var rainFilter: Float = 0

        let node = AVAudioSourceNode { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            for frame in 0..<Int(frameCount) {
                let white = Float.random(in: -1...1)
                let sample: Float
                switch soundscape {
                case .off:
                    sample = 0
                case .brownNoise:
                    lastOut = (lastOut + (0.02 * white)) / 1.02
                    sample = lastOut * 2.2
                case .softRain:
                    rainFilter = rainFilter * 0.72 + white * 0.28
                    let droplet = Float.random(in: 0...1) > 0.996 ? white * 0.35 : 0
                    sample = (rainFilter * 0.45) + droplet
                case .oceanBreath:
                    lastOut = (lastOut + (0.02 * white)) / 1.02
                    lfoPhase += (2.0 * Float.pi * 0.11) / sampleRate
                    if lfoPhase > 2.0 * Float.pi { lfoPhase -= 2.0 * Float.pi }
                    let swell = 0.35 + 0.65 * (0.5 + 0.5 * sinf(lfoPhase))
                    sample = lastOut * 2.4 * swell
                }
                for buffer in abl {
                    let ptr = buffer.mData?.assumingMemoryBound(to: Float.self)
                    ptr?[frame] = max(-0.85, min(0.85, sample))
                }
            }
            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = volume

        do {
            try engine.start()
            activeSoundscape = soundscape
        } catch {
            stop()
        }
    }

    public func stop() {
        if engine.isRunning {
            engine.stop()
        }
        if let node = sourceNode {
            engine.detach(node)
            sourceNode = nil
        }
        activeSoundscape = .off
    }
}
