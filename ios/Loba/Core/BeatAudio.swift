import AVFoundation
import Foundation

/// A common device clock keeps the percussion, bass and guitars on the same beat.
/// The stems run continuously, even before the learner brings each fader up.
actor BeatAudio {
    private var tracks = [AVAudioPlayer]()
    private var calls = [AVAudioPlayer]()
    private var tapPlayer: AVAudioPlayer?
    private var running = false
    private var muted = false
    private var origin = 0.0
    private var tapEnd = 0.0
    private var lastMixOffset = 0.0

    static func url(_ name: String, bundle: Bundle = .main) throws -> URL {
        guard let url = bundle.url(forResource: name, withExtension: "wav") else { throw CocoaError(.fileNoSuchFile) }
        return url
    }

    func start(level: Int, quiet: Bool) throws {
        if tracks.isEmpty {
            tracks = try Beats.stems.map { name in
                let player = try AVAudioPlayer(contentsOf: Self.url(name))
                player.numberOfLoops = -1
                player.prepareToPlay()
                return player
            }
        }
        if running { volume(level: level, quiet: quiet); return }
        volume(level: level, quiet: quiet)
        origin = tracks[0].deviceCurrentTime + 0.14
        for p in tracks {
            p.currentTime = 0
            guard p.play(atTime: origin) else { stop(); throw CocoaError(.fileReadUnknown) }
        }
        running = true
    }

    func volume(level: Int, quiet: Bool) {
        muted = quiet
        for (i, p) in tracks.enumerated() {
            p.setVolume(!quiet && i <= level ? 0.70 : 0, fadeDuration: running ? 0.075 : 0)
        }
        for v in calls { v.volume = quiet ? 0 : 1 }
        tapPlayer?.volume = quiet ? 0 : 1
    }

    func stop() {
        for p in tracks + calls { p.stop() }
        tapPlayer?.stop(); tapPlayer = nil; tapEnd = 0
        calls.removeAll(); running = false
    }

    func preview(_ phrase: Beats.Phrase) {
        guard running, !muted, let clock = tracks.first, clock.deviceCurrentTime >= tapEnd,
              let p = try? AVAudioPlayer(contentsOf: Self.url(phrase.recording)) else { return }
        tapPlayer = p
        if p.play() { tapEnd = p.deviceCurrentTime + p.duration }
    }

    /// Returns a monotonic start time, so displays never accumulate sleep drift.
    func schedule(_ sequence: [Beats.Phrase], mix: Bool, spacing: Double) throws -> Double {
        guard running, let clock = tracks.first else { throw CancellationError() }
        for v in calls { v.stop() }
        calls = try sequence.map { phrase in
            let p = try AVAudioPlayer(contentsOf: Self.url(phrase.recording))
            p.volume = muted ? 0 : 1
            p.prepareToPlay()
            return p
        }
        let now = clock.deviceCurrentTime
        let start = origin + ceil((max(now,tapEnd) + 0.085 - origin) / Beats.beat) * Beats.beat
        if mix { lastMixOffset = (start-origin).truncatingRemainder(dividingBy: 4*Beats.bar) }
        for (index,v) in calls.enumerated() {
            guard v.play(atTime: start + spacing * Double(index)) else {
                for p in calls { p.stop() }
                throw CocoaError(.fileReadUnknown)
            }
        }
        return ProcessInfo.processInfo.systemUptime + start - clock.deviceCurrentTime
    }

    func export(_ phrases: [Beats.Phrase]) throws -> URL {
        try BeatExport.write(phrases, offset: lastMixOffset)
    }
}

enum BeatExport {
    // Source files are PCM. Render one four-bar loop, with the same placement as playback.
    static func write(_ order: [Beats.Phrase], offset: Double, bundle: Bundle = .main) throws -> URL {
        guard order.count == 4 else { throw CocoaError(.fileReadCorruptFile) }
        let rate = 44100.0
        let count = Int((Beats.bar * 4 * rate).rounded())
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2),
              let mix = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
              let dst = mix.floatChannelData else { throw CocoaError(.fileWriteUnknown) }
        mix.frameLength = mix.frameCapacity
        for c in 0..<2 { dst[c].update(repeating: 0, count: count) }
        func add(_ name: String, at: Int, bed: Bool) throws {
            let file = try AVAudioFile(forReading: BeatAudio.url(name,bundle:bundle))
            guard let b = AVAudioPCMBuffer(pcmFormat:file.processingFormat, frameCapacity:AVAudioFrameCount(file.length)) else { throw CocoaError(.fileReadCorruptFile) }
            try file.read(into:b)
            guard let src = b.floatChannelData, b.frameLength > 0 else { throw CocoaError(.fileReadCorruptFile) }
            let n = Int(b.frameLength), scale = b.format.sampleRate/rate
            let start = bed ? offset*b.format.sampleRate : 0
            let channels = Int(b.format.channelCount)
            for i in at..<count {
                let x = Double(i-at)*scale + start
                if !bed && x >= Double(n) { break }
                let j = Int(x) % n, k = (j+1) % n, f = Float(x-Double(Int(x)))
                for c in 0..<2 {
                    let row = src[c % channels]
                    dst[c][i] += (row[j] + (row[k]-row[j])*f) * (bed ? 0.70 : 1)
                }
            }
        }
        for name in Beats.stems { try add(name, at:0, bed:true) }
        for (i,v) in order.enumerated() { try add(v.recording,at:Int((Double(i)*Beats.bar*rate).rounded()),bed:false) }
        for i in 0..<count {
            let fade = min(1,Float(i)/165,Float(count-i)/7800)
            for c in 0..<2 { dst[c][i] = 0.97 * fade * tanhf(dst[c][i]*1.55) }
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("Kapi-Beats-"+UUID().uuidString+".wav")
        let settings: [String:Any] = [AVFormatIDKey:kAudioFormatLinearPCM, AVSampleRateKey:rate, AVNumberOfChannelsKey:2, AVLinearPCMBitDepthKey:16, AVLinearPCMIsFloatKey:false, AVLinearPCMIsBigEndianKey:false]
        let out = try AVAudioFile(forWriting:file,settings:settings)
        try out.write(from: mix)
        return file
    }
}
