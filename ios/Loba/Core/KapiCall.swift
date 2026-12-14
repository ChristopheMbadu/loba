import Foundation
import AVFoundation
import Observation
import UIKit

@MainActor @Observable
final class KapiCall {
    enum Phase { case lobby, connecting, speaking, listening, processing, paused, finished }
    typealias Failure = KapiSpeechService.Failure
    private let service = KapiSpeechService(origin: API.origin, session: .shared)
    let live: KapiLive?
    init(live: KapiLive? = nil) { self.live = live }
    private static let lines: [String:[String]] = {
        guard let url = Bundle.main.url(forResource: "kc_lines", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String:[String]].self, from: data)) ?? [:]
    }()
    static func title(_ name: String) -> String { lines[name]?.first ?? name.replacingOccurrences(of: "_", with: " ") }
    static func gloss(_ name: String) -> String {
        guard let words = lines[name], words.count == 3 else { return "" }
        return L(words[1],words[2])
    }
    private(set) var phase: Phase = .lobby
    private(set) var dialogue = KapiDialogue(.dancing)
    private(set) var checking = true
    private(set) var connected = false
    private(set) var startTime: Date?
    private(set) var level: CGFloat = 0
    private(set) var lastHeard = ""
    private(set) var issue: Failure?
    private(set) var coaching = false
    private(set) var checkingModel = false
    private(set) var transcriptFromMeta = false
    @ObservationIgnored private var lastInference = Date.distantPast
    var cloud = false
    var hints = true
    var slow = false
    @ObservationIgnored private var callTask: Task<Void,Never>?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var mic: AVAudioRecorder?
    @ObservationIgnored private var scratch: URL?
    @ObservationIgnored private var ownsAudio = false
    @ObservationIgnored private var priorSleepSetting = false
    @ObservationIgnored private var run = 0

    func check() async {
        checking = true
        if let live {
            let enabled = await service.liveAvailable()
            guard !Task.isCancelled, phase == .lobby else { return }
            live.allowed = enabled
            connected = enabled; cloud = true; checking = false; hints = false
            return
        }
        let online = await service.available()
        guard !Task.isCancelled, phase == .lobby else { return }
        connected = online; cloud = online; checking = false
    }
    func select(_ scene: KapiDialogue.Scene) {
        guard phase == .lobby else { return }
        dialogue = KapiDialogue(scene)
    }
    func reset() {
        stop()
        live?.reset()
        startTime = nil; lastHeard = ""; issue = nil; coaching = false; checking = true; hints = true
        dialogue = KapiDialogue(dialogue.scene)
        phase = .lobby
    }
    func stop() {
        run += 1; checkingModel = false
        callTask?.cancel(); callTask = nil
        player?.stop(); player = nil
        clearRecording()
        level = 0
        if ownsAudio {
            let session = AVAudioSession.sharedInstance()
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? session.setCategory(.ambient, options: [.mixWithOthers])
            try? session.setActive(true)
            UIApplication.shared.isIdleTimerDisabled = priorSleepSetting
            ownsAudio = false
        }
    }
    private func clearRecording() {
        mic?.stop(); mic = nil
        if let scratch { try? FileManager.default.removeItem(at: scratch) }
        scratch = nil
    }
    var inProgress: Bool { phase != .lobby && phase != .finished && phase != .paused }
    func pause(_ reason: Failure? = nil) {
        guard inProgress else { return }
        stop(); phase = .paused; issue = reason
    }
    func end() { stop(); issue = nil; phase = .finished }
    func start(replay: [KapiPage]? = nil) {
        guard phase == .lobby || phase == .paused || phase == .listening || phase == .speaking || (phase == .finished && replay != nil) else { return }
        if let live {
            guard replay != nil || live.allowed else { return }
            live.isReplay = replay != nil
            live.playing = nil; live.sentence = nil
        }
        stop()
        let token = run
        issue = nil; phase = .connecting
        callTask = Task { [weak self] in
            guard let self else { return }
            do {
                guard !BackgroundMusic.shared.mutedAll else { throw Failure.muted }
                let usesMic = live?.usesMic ?? true
                let granted = usesMic ? await AVAudioApplication.requestRecordPermission() : true
                try Task.checkCancellation()
                guard granted else { throw Failure.permission }
                // Permission alerts briefly put the app into the inactive state.
                for _ in 0..<15 where UIApplication.shared.applicationState == .inactive {
                    try await Task.sleep(for: .milliseconds(60))
                }
                guard UIApplication.shared.applicationState == .active else { throw Failure.interrupted }
                let session = AVAudioSession.sharedInstance()
                guard session.outputVolume > 0 else { throw Failure.volume }
                // Wake the GPU with a course greeting, never with an open mic.
                // The mode cannot switch itself while a call is in progress.
                if live == nil && cloud && Date().timeIntervalSince(lastInference) >= 20 {
                    checkingModel = true
                    guard let url = Bundle.main.url(forResource: "kc_sango_nini", withExtension: "wav") else { throw Failure.audio }
                    let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatInt16, interleaved: false)
                    guard file.processingFormat.sampleRate == 32000, file.processingFormat.channelCount == 1,
                          let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else { throw Failure.audio }
                    try file.read(into: buffer)
                    guard let channel = buffer.int16ChannelData?[0] else { throw Failure.audio }
                    let frames = Int(buffer.frameLength)
                    let mono = stride(from: 0, to: frames - 1, by: 2).map { Int16((Int(channel[$0]) + Int(channel[$0+1])) / 2) }
                    let sample = mono.withUnsafeBytes { Data($0) }
                    _ = try await service.transcribe(sample, connecting: true)
                    try Task.checkCancellation()
                    lastInference = .now; checkingModel = false
                    guard UIApplication.shared.applicationState == .active else { throw Failure.interrupted }
                }
                priorSleepSetting = UIApplication.shared.isIdleTimerDisabled
                ownsAudio = true
                Voice.stop(); Sfx.stopAll()
                if usesMic { try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker,.allowBluetoothHFP]) }
                else { try session.setCategory(.playback) }
                try session.setActive(true)
                guard session.outputVolume > 0 else { throw Failure.volume }
                UIApplication.shared.isIdleTimerDisabled = true
                if startTime == nil { startTime = .now }
                if let live {
                    if let replay {
                        for page in replay { try await read(page,live) }
                        try Task.checkCancellation()
                        live.playing = nil
                        end()
                    } else { try await liveConversation(live) }
                } else { try await conversation() }
            } catch {
                guard run == token && !Task.isCancelled else { return }
                if (error as? Failure) == .unavailable { lastInference = .distantPast }
                if (error as? Failure) == .topic { live?.pending = nil }
                pause(error as? Failure ?? .audio)
            }
        }
    }

    private func read(_ page: KapiPage,_ live: KapiLive) async throws {
        try Task.checkCancellation()
        guard AVAudioSession.sharedInstance().outputVolume > 0 else { throw Failure.volume }
        live.playing = page; live.sentence = nil; phase = .speaking
        try await playAudio(AVAudioPlayer(data: page.audio))
        live.sentence = nil
    }

    private func liveConversation(_ live: KapiLive) async throws {
        while true {
            try Task.checkCancellation()
            if live.pages.isEmpty || live.pending != nil {
                phase = .processing
                let page = try await service.generate(live.payload(ui:L("fr","en")),mode:live.mode,step:live.pages.count+1)
                try Task.checkCancellation()
                live.pages.append(page); live.pending = nil
                hints = false
            }
            guard let page = live.pages.last else { throw Failure.unavailable }
            try await read(page,live)
            if page.cursor == nil { Haptic.success(); end(); return }
            if !live.usesMic {
                try await Task.sleep(for:.milliseconds(420))
                live.pending = ""
                continue
            }
            try await Task.sleep(for:.milliseconds(250))
            let pcm = try await listen()
            phase = .processing
            let heard = try await service.transcribe(pcm,connecting:false,live:true)
            try Task.checkCancellation()
            guard !heard.isEmpty, heard.utf16.count <= 320 else { throw Failure.noVoice }
            transcriptFromMeta = true; lastHeard = heard
            let normalized = heard.lowercased().trimmingCharacters(in:.punctuationCharacters)
            if ["loba lisusu","loba lisusu na yo"].contains(normalized) { continue }
            if normalized == "loba malembe" { slow = true; continue }
            live.pending = heard
        }
    }

    private func conversation() async throws {
        var consecutiveRetries = 0
        while true {
            try Task.checkCancellation()
            phase = .speaking
            if coaching { try await play("nayoki_te") }
            for name in dialogue.line.audio { try await play(name) }
            if dialogue.step == .done {
                Haptic.success()
                end()
                return
            }
            try await Task.sleep(for: .milliseconds(160))
            let pcm = try await listen()
            try Task.checkCancellation()
            phase = .processing
            let text: String
            if cloud {
                text = try await service.transcribe(pcm)
            } else {
                let match = await KapiAcoustics.recognize(pcm, options: dialogue.vocabulary)
                text = match.map(Self.title) ?? ""
            }
            try Task.checkCancellation()
            lastHeard = text; coaching = false; transcriptFromMeta = cloud
            if cloud { lastInference = .now }
            let result = dialogue.reply(text)
            switch result {
            case .advanced:
                Haptic.tap(); consecutiveRetries = 0
            case .slowDown: slow = true; consecutiveRetries += 1
            case .repeatLine: consecutiveRetries += 1
            case .unclear:
                coaching = true; hints = true; consecutiveRetries += 1
            }
            if consecutiveRetries >= 3 { pause(.noVoice); return }
            try await Task.sleep(for: .milliseconds(180))
        }
    }

    private func play(_ name: String) async throws {
        try Task.checkCancellation()
        guard AVAudioSession.sharedInstance().outputVolume > 0 else { throw Failure.volume }
        guard let url = Bundle.main.url(forResource: "kc_" + name, withExtension: "wav") else { throw Failure.audio }
        let voice = try AVAudioPlayer(contentsOf: url)
        try await playAudio(voice)
    }
    private func playAudio(_ voice: AVAudioPlayer) async throws {
        voice.enableRate = true; voice.rate = slow ? 0.78 : 1
        voice.isMeteringEnabled = true
        player = voice
        guard voice.play() else { throw Failure.audio }
        while voice.isPlaying {
            try await Task.sleep(for: .milliseconds(40))
            voice.updateMeters()
            if let live { live.sentence = live.playing?.sentence(at:voice.currentTime) }
            level = CGFloat(max(0,min(1,(voice.averagePower(forChannel: 0)+48)/38)))
        }
        try Task.checkCancellation()
        player = nil; level = 0
    }

    /// Half-duplex by design. Kapi cannot accidentally transcribe her own prompt.
    private func listen() async throws -> Data {
        try Task.checkCancellation()
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("kapi-" + UUID().uuidString + ".wav")
        scratch = path
        let capture = try AVAudioRecorder(url: path, settings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000.0, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false
        ])
        mic = capture; capture.isMeteringEnabled = true
        guard capture.record(forDuration: 8) else { throw Failure.audio }
        phase = .listening
        var endpoint = KapiEndpoint()
        while capture.isRecording {
            try await Task.sleep(for: .milliseconds(40))
            capture.updateMeters()
            let db = capture.averagePower(forChannel: 0)
            level = CGFloat(max(0,min(1,(db+54)/43)))
            if endpoint.update(db: db, seconds: capture.currentTime) { break }
        }
        try Task.checkCancellation()
        capture.stop(); mic = nil; level = 0
        defer { clearRecording() }
        guard endpoint.hasVoice else { throw Failure.noVoice }
        let file = try AVAudioFile(forReading: path, commonFormat: .pcmFormatInt16, interleaved: false)
        guard file.processingFormat.sampleRate == 16000, file.processingFormat.channelCount == 1,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 128000) else { throw Failure.audio }
        try file.read(into: buffer, frameCount: buffer.frameCapacity)
        guard let samples = buffer.int16ChannelData, buffer.frameLength >= 4000 else { throw Failure.noVoice }
        return Data(bytes: samples[0], count: Int(buffer.frameLength)*2)
    }
}
