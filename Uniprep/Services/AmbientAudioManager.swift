//
//  AmbientAudioManager.swift
//  Uniprep
//
//  轻量级环境音（无外部音频资源）
//

import Foundation
import AVFoundation
import Combine

enum AmbientSoundOption: String, CaseIterable {
    case whiteNoise = "白噪音"
    case rain = "雨声"
    case lightMusic = "轻音乐"
}

final class AmbientAudioManager: ObservableObject {
    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var phase: Double = 0
    private var lastNoise: Float = 0

    @Published var isPlaying: Bool = false
    @Published var currentOption: AmbientSoundOption = .whiteNoise

    func start(option: AmbientSoundOption) {
        stop()
        currentOption = option

        let engine = AVAudioEngine()
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        let sampleRate = format.sampleRate

        let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            for frame in 0..<Int(frameCount) {
                let sample: Float
                switch self.currentOption {
                case .whiteNoise:
                    sample = Float.random(in: -0.25...0.25)
                case .rain:
                    // 简单的低通噪声模拟雨声
                    let noise = Float.random(in: -0.2...0.2)
                    let alpha: Float = 0.05
                    self.lastNoise = self.lastNoise + alpha * (noise - self.lastNoise)
                    sample = self.lastNoise
                case .lightMusic:
                    // 轻音乐：双正弦波叠加
                    let freq1 = 220.0
                    let freq2 = 330.0
                    let theta = 2.0 * Double.pi * self.phase / sampleRate
                    let s1 = sin(theta * freq1)
                    let s2 = sin(theta * freq2)
                    sample = Float((s1 + s2) * 0.12)
                    self.phase += 1
                }

                for buffer in ablPointer {
                    let ptr = buffer.mData!.assumingMemoryBound(to: Float.self)
                    ptr[frame] = sample
                }
            }
            return noErr
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)

        do {
            try engine.start()
            self.engine = engine
            self.sourceNode = node
            isPlaying = true
        } catch {
            stop()
        }
    }

    func stop() {
        engine?.stop()
        engine = nil
        sourceNode = nil
        isPlaying = false
    }
}
