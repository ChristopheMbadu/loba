import AVFoundation
import UIKit
import Observation

/// Bundled interface and game cues for CongoLingo.
enum Sfx {
    enum Cue: String {
        case tap, pop, whoosh, wrong, heart, coin, chest, tick, complete, streak, splash, call, drum, shaker
        /// These change with `n`: the note in a tune, the length of a combo, the page of a story.
        case tile, correct, page, wire
        case mboka, mbokaStamp = "mboka_stamp"
        case riverPaddle = "river_paddle"
        case wireWin = "wire_win", wireMiss = "wire_miss", wireUndo = "wire_undo"
        case wireHint = "wire_hint", wireEnd = "wire_end"
    }

    private static var players: [String: AVAudioPlayer] = [:]
    private static var configured = false
    /// Loading and starting a sound takes 10 to 150 ms: far too long for the main thread, where it would freeze the screen on every tap.
    private static let queue = DispatchQueue(label: "loba.sfx", qos: .userInteractive)

    private static func configure() {
        guard !configured else { return }
        configured = true
        // Game sounds respect the silent switch and mix with the learner's music.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private static func player(_ name: String) -> AVAudioPlayer? {
        if players[name] == nil, let url = Bundle.main.url(forResource: name, withExtension: "wav") {
            players[name] = try? AVAudioPlayer(contentsOf: url)
            players[name]?.prepareToPlay()
        }
        return players[name]
    }

    /// Loads the sounds heard on almost every screen, so the first tap is not late.
    static func warmUp() {
        queue.async {
            configure()
            for name in ["tap", "pop", "tile0", "tile1", "tile2", "tile3", "tile4", "tile5", "correct1", "whoosh", "tick"] { _ = player(name) }
        }
    }

    // Keep these off the launch path and prepare them as the board opens.
    static func prepareMap() {
        guard AppStore.shared.state.sound, !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }
        queue.async {
            configure()
            for i in 0...5 { _ = player("mboka" + String(i)) }
            _ = player(Cue.mbokaStamp.rawValue)
        }
    }

    static func prepareWires() {
        guard AppStore.shared.state.sound, !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }
        queue.async {
            configure()
            for i in 0...8 { _ = player("wire" + String(i)) }
            for cue in [Cue.wireWin, .wireMiss, .wireUndo, .wireHint, .wireEnd] { _ = player(cue.rawValue) }
        }
    }

    static func stopAll() { queue.async { players.values.forEach { $0.stop() } } }

    static func play(_ cue: Cue, _ n: Int = 1) {
        guard AppStore.shared.state.sound, !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }
        let name: String
        switch cue {
        case .mboka: name = "mboka" + String(max(0, min(n, 5)))
        case .wire: name = "wire" + String(max(0, min(n, 8)))
        case .tile: name = "tile\(((n % 6) + 6) % 6)"
        case .correct: name = "correct\(max(1, min(5, n)))"
        case .page: name = "page\(((n % 8) + 8) % 8)"
        default: name = cue.rawValue
        }
        queue.async {
            guard !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }
            configure()
            guard let player = player(name) else { return }
            player.currentTime = 0
            player.play()
        }
    }
}

/// A teacher's recording of a word.
@MainActor
enum Voice {
    private static var completion: NSObjectProtocol?
    private static var statusObservation: NSKeyValueObservation?
    private static var player: AVPlayer?

    private static var didFinish: ((Bool) -> Void)?
    private static var failed: NSObjectProtocol?

    static func say(_ word: Word, automatic: Bool = false, localClip: String? = nil, finished: ((Bool) -> Void)? = nil) {
        let local = localClip.flatMap { Bundle.main.url(forResource: $0, withExtension: "wav") }
        guard !BackgroundMusic.shared.mutedAll, (!automatic || AppStore.shared.state.voice),
              let source = local ?? word.audio.map({ API.audioURL($0) }) else { finished?(false); return }
        stop()
        didFinish = finished
        BackgroundMusic.shared.voice(true)
        let item = AVPlayerItem(url: source)
        player = AVPlayer(playerItem: item)
        statusObservation = item.observe(\.status, options: [.initial, .new]) { item, _ in
            if item.status == .failed { Task { @MainActor in if player?.currentItem === item { stop() } } }
        }
        failed = NotificationCenter.default.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: item, queue: .main) { _ in
            Task { @MainActor in if player?.currentItem === item { stop() } }
        }
        completion = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { _ in
            Task { @MainActor in if player?.currentItem === item { finish(true) } }
        }
        player?.play()
    }

    static func stop() { finish(false) }

    private static func finish(_ heard: Bool) {
        statusObservation?.invalidate()
        statusObservation = nil
        for observer in [completion, failed].compactMap({ $0 }) { NotificationCenter.default.removeObserver(observer) }
        completion = nil
        failed = nil
        player?.pause()
        player = nil
        let callback = didFinish
        didFinish = nil
        BackgroundMusic.shared.voice(false)
        callback?(heard)
    }
}

enum Haptic {
    static func tap() { guard AppStore.shared.state.sound, !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }; UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func thud() { guard AppStore.shared.state.sound, !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }; UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func success() { guard AppStore.shared.state.sound, !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }; UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { guard AppStore.shared.state.sound, !UserDefaults.standard.bool(forKey:"loba-mute-all") else { return }; UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

/// Offline Congolese game groove or instrumental tracks, paused during spoken lessons.
@MainActor @Observable
final class BackgroundMusic {
    static let shared = BackgroundMusic()
    var enabled = UserDefaults.standard.object(forKey: "loba-background-music") as? Bool ?? true
    var mutedAll = UserDefaults.standard.bool(forKey:"loba-mute-all")
    var style = UserDefaults.standard.string(forKey:"loba-music-style") == "instrumental" ? "instrumental" : "groove"
    private let instrumentals = ["game-music-1", "game-music-2", "game-music-3"]
    private var playlist: [String] { style == "instrumental" ? instrumentals : ["kapi-river-groove"] }
    private var player: AVPlayer?
    private var remaining: [String] = []
    private var current = UserDefaults.standard.string(forKey:"loba-last-background-song") ?? ""
    private var browsing = false
    private var front = true
    private var speaking = false
    private var interrupted = false
    private var observers: [NSObjectProtocol] = []
    private var completion: NSObjectProtocol?

    private init() {
        observers.append(NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let began = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.began.rawValue
            Task { @MainActor in self?.interrupted = began; self?.sync() }
        })
        observers.append(NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            if (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt) == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                Task { @MainActor in self?.interrupted = true; self?.sync() }
            }
        })
    }
    func toggle() {
        enabled.toggle(); interrupted = false
        UserDefaults.standard.set(enabled, forKey: "loba-background-music")
        sync()
    }
    func toggleMute() {
        mutedAll.toggle()
        UserDefaults.standard.set(mutedAll,forKey:"loba-mute-all")
        if mutedAll { Sfx.stopAll(); Voice.stop() }
        sync()
    }
    func setStyle(_ value: String) {
        guard ["groove", "instrumental"].contains(value), style != value else { return }
        style = value; UserDefaults.standard.set(value,forKey:"loba-music-style")
        player?.pause(); player = nil; remaining = []; interrupted = false
        sync()
    }
    func browse(_ value: Bool) { browsing = value; sync() }
    func foreground(_ value: Bool) {
        if value && !front {
            player?.pause(); player = nil; remaining = []
        }
        front = value
        sync()
    }
    func voice(_ value: Bool) { speaking = value; sync() }
    private var speakingRound = false
    func practiceSpeech(_ value: Bool) { speakingRound = value; sync() }
    private var playingReward = false
    func celebrating(_ playing: Bool) { playingReward = playing; sync() }
    private var wanted: Bool { !playingReward && !speakingRound && enabled && !mutedAll && front && !speaking && !interrupted && !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint }
    private func sync() {
        guard wanted else { player?.pause(); return }
        if player == nil { next() } else { player?.play() }
    }
    private func next() {
        guard wanted, !playlist.isEmpty else { return }
        if remaining.isEmpty {
            remaining = playlist.shuffled()
            if remaining.count > 1 && remaining.first == current { remaining.append(remaining.removeFirst()) }
        }
        current = remaining.removeFirst()
        UserDefaults.standard.set(current,forKey:"loba-last-background-song")
        if let completion { NotificationCenter.default.removeObserver(completion) }
        guard let url = Bundle.main.url(forResource: current, withExtension: "wav") else { return }
        let item = AVPlayerItem(url:url)
        player = AVPlayer(playerItem:item); player?.volume = 0.16
        completion = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object:item, queue:.main) { [weak self] _ in
            Task { @MainActor in self?.next() }
        }
        player?.play()
    }
}
