import SwiftUI
import WebKit
import AVFoundation

/// Only unlocked lesson material goes to the offline board. Neither game changes lesson scores.
private struct RiverWord {
    let code: String
    let word: Word
    let phrase: Bool

    @MainActor static func pool(_ store: AppStore) -> [RiverWord] {
        var codes = ["ln", "sw"]
        if !codes.contains(store.state.lang) { codes.append(store.state.lang) }
        var items = [RiverWord]()
        for code in codes {
            let units = store.catalog.units(code)
            for (index, unit) in units.enumerated() where Rules.unitUnlocked(store.state, units, index) {
                items += unit.words.map { RiverWord(code: code, word: $0, phrase: false) }
                items += unit.sentences.map {
                    RiverWord(code: code, word: Word(term: $0.answer, fr: $0.fr, en: $0.en, audio: $0.audio), phrase: true)
                }
            }
        }
        return items
    }
}

private extension AppStore {
    var runnerKey: String {
        PlayCheckpoint.key(owner: learner?.email, language: state.lang, activity: "ituri-v1")
    }
    var marketKey: String {
        PlayCheckpoint.key(owner: learner?.email, language: state.lang, activity: "market-v1")
    }
    var heritageKey: String {
        PlayCheckpoint.key(owner: learner?.email, language: "cd", activity: "heritage-v1")
    }
}

private struct WireDeck: Encodable {
    struct Entry: Encodable {
        let prompt: String
        let answer: String
        var distractors: [String] = []
        var audio: Bool? = nil
        var code: String? = nil
        var phrase: Bool? = nil
    }
    let log: String?
    let runnerProgress: String?
    let marketProgress: String?
    let heritageProgress: String?
    let academyProgress: String?
    let quiet: Bool
    let music: Bool
    let code: String
    let language: String
    let fr: Bool
    let still: Bool
    let sentences: [Entry]
    let words: [Entry]

    @MainActor init(_ store: AppStore, still: Bool, river: Bool, runner: Bool, clips: [RiverWord]) {
        let s = store.state, units = store.units
        let available = units.indices.filter { Rules.unitUnlocked(s, units, $0) }.map { units[$0] }
        marketProgress = PlayCheckpoint.load(String.self, key: store.marketKey)
        heritageProgress = PlayCheckpoint.load(String.self, key: store.heritageKey)
        academyProgress = PlayCheckpoint.load(String.self, key: store.academyKey)
        runnerProgress = runner ? PlayCheckpoint.load(String.self, key: store.runnerKey) : nil
        log = river ? UserDefaults.standard.string(forKey: "river21") : nil
        quiet = !s.sound || BackgroundMusic.shared.mutedAll || (runner && !s.voice)
        music = BackgroundMusic.shared.enabled
        self.still = still
        code = s.lang
        language = store.language?.name(s.ui) ?? s.lang
        fr = s.ui == .fr
        sentences = river || runner ? [] : available.flatMap(\.sentences).map {
            Entry(prompt: $0.prompt(s.ui), answer: $0.answer, distractors: $0.distractors)
        }
        words = river || runner ? clips.map {
            Entry(prompt: $0.word.meaning(s.ui), answer: $0.word.term, audio: $0.word.audio != nil,
                  code: $0.code, phrase: $0.phrase)
        } : available.flatMap(\.words).map {
            Entry(prompt: $0.meaning(s.ui), answer: $0.term)
        }
    }

    func document(river: Bool, runner: Bool, mandombe: Bool, heritage: Bool, market: BasicsData?) throws -> String {
        func file(_ name: String, _ ext: String) throws -> Data {
            guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try Data(contentsOf: url)
        }
        if heritage {
            let art = try (0..<10).map { try file("voyage"+String($0),"jpg").base64EncodedString() }
            return try String(decoding: file("heritage","html"), as: UTF8.self)
                .replacingOccurrences(of: "__FR__", with: String(fr))
                .replacingOccurrences(of: "__STILL__", with: String(still))
                .replacingOccurrences(of: "__FONT__", with: file("Fredoka","ttf").base64EncodedString())
                .replacingOccurrences(of: "__DATA__", with: file("heritage","txt").base64EncodedString())
                .replacingOccurrences(of: "__MAP__", with: file("drc-map","json").base64EncodedString())
                .replacingOccurrences(of: "__SAVE__", with: Data((heritageProgress ?? "{}").utf8).base64EncodedString())
                .replacingOccurrences(of: "__ART__", with: art.joined(separator: ","))
        }
        if runner {
            return try String(decoding: file("kapi-run","html"), as: UTF8.self)
                .replacingOccurrences(of: "__DECK__", with: JSONEncoder().encode(self).base64EncodedString())
        }
        if river {
            return try String(decoding: file("congo-river", "html"), as: UTF8.self)
                .replacingOccurrences(of: "__FONT__", with: file("Fredoka","ttf").base64EncodedString())
                .replacingOccurrences(of: "__DECK__", with: JSONEncoder().encode(self).base64EncodedString())
        }
        // Xcode may convert bundled PNGs to CgBI. Send a standards-compliant PNG to WebKit.
        guard let image = try UIImage(data: file("wires-kapi", "png"))?.pngData() else {
            throw CocoaError(.fileReadCorruptFile)
        }
        if let market {
            struct Item: Encodable {
                let word: String
                let audio: Bool
                var hex: String? = nil
                var label: String? = nil
            }
            let numbers = (1...100).map { Item(word: Basics.word($0, market.numbers), audio: market.numbers.entries[$0]?.audio != nil) }
            let colors = market.colors.map { Item(word: $0.term, audio: $0.recording?.audio != nil, hex: $0.hex, label: fr ? $0.fr : $0.en) }
            return try String(decoding: file("market","html"), as: UTF8.self)
                .replacingOccurrences(of: "__DATA__", with: JSONEncoder().encode(numbers + colors).base64EncodedString())
                .replacingOccurrences(of: "__SAVE__", with: Data((marketProgress ?? "{}").utf8).base64EncodedString())
                .replacingOccurrences(of: "__FR__", with: String(fr))
                .replacingOccurrences(of: "__STILL__", with: String(still))
                .replacingOccurrences(of: "__FONT__", with: file("Fredoka","ttf").base64EncodedString())
                .replacingOccurrences(of: "__ACTOR__", with: image.base64EncodedString())
        }
        if mandombe {
            var media = [String:String]()
            for key in AcademyMedia.keys {
                let photo = key.hasPrefix("book_")
                if let data = try? file(key, photo ? "jpg" : "wav") {
                    media[key] = data.base64EncodedString()
                }
            }
            return try String(decoding: file("mandombe", "html"), as: UTF8.self)
                .replacingOccurrences(of: "__MEDIA__", with: String(decoding: JSONEncoder().encode(media), as: UTF8.self))
                .replacingOccurrences(of: "__PROGRESS__", with: Data((academyProgress ?? "{}").utf8).base64EncodedString())
                .replacingOccurrences(of: "__QUIET__", with: String(quiet))
                .replacingOccurrences(of: "__FR__", with: String(fr))
                .replacingOccurrences(of: "__STILL__", with: String(still))
                .replacingOccurrences(of: "__FONT__", with: file("Fredoka","ttf").base64EncodedString())
                .replacingOccurrences(of: "__ACTOR__", with: image.base64EncodedString())
        }
        return try String(decoding: file("word-wires", "html"), as: UTF8.self)
            .replacingOccurrences(of: "__FONT__", with: file("Fredoka","ttf").base64EncodedString())
            .replacingOccurrences(of: "__ACTOR__", with: image.base64EncodedString())
            .replacingOccurrences(of: "__DECK__", with: JSONEncoder().encode(self).base64EncodedString())
    }
}

/// Shared local WebGL host. The word list is captured with the page that uses its indices.
struct WordWires: View {
    var runner = false
    var river = false
    var market: BasicsData? = nil
    var heritage = false
    var mandombe = false
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var card: AcademyCard?
    @State private var reply = ""
    @State private var showingReply = false
    @State private var ready = false
    @State private var failed = false

    private var gameClips: [RiverWord] {
        guard runner else { return river ? RiverWord.pool(store) : [] }
        let code = store.state.lang
        var items = RiverWord.pool(store).filter { $0.code == code }
        if var data = Basics.bundled(code) {
            data.applyStudio(store.units.flatMap(\.words))
            for n in 1...10 {
                let word = Word(term: Basics.word(n, data.numbers), fr: String(n), en: String(n), audio: data.numbers.entries[n]?.audio)
                items.append(RiverWord(code: code, word: word, phrase: false))
            }
        }
        return items
    }

    var body: some View {
        ZStack {
            Color.paper.ignoresSafeArea()
            if !failed {
                let clips = gameClips
                WireSurface(deck: WireDeck(store, still: still, river: river, runner: runner, clips: clips), river: river, runner: runner, mandombe: mandombe, heritage: heritage, market: market) { event in
                    if let market {
                        if event.hasPrefix("market{"), event.utf8.count < 262144 {
                            PlayCheckpoint.save(String(event.dropFirst(6)), key: store.marketKey)
                            return
                        }
                        if (event.hasPrefix("listen:") || event.hasPrefix("prompt:")), let n = Int(event.dropFirst(7)), (1...(100 + market.colors.count)).contains(n) {
                            let word = n <= 100 ? market.numbers.entries[n] : market.colors[n-101].recording
                            if let word, word.audio != nil { Voice.say(word, automatic: event.hasPrefix("prompt:")) }
                            return
                        }
                        if event == "stop" { Voice.stop(); return }
                    }
                    if heritage, event.hasPrefix("heritage{"), event.utf8.count < 64000 {
                        PlayCheckpoint.save(String(event.dropFirst(8)), key: store.heritageKey)
                        return
                    }
                    if mandombe {
                        if event.hasPrefix("academy{"), event.utf8.count < 8192 {
                            PlayCheckpoint.save(String(event.dropFirst(7)), key: store.academyKey)
                            return
                        }
                        if event.hasPrefix("card:"), event.utf8.count < 4_000_000,
                           let bytes = Data(base64Encoded: String(event.dropFirst(5))),
                           let image = UIImage(data: bytes) {
                            card = AcademyCard(image: image)
                            return
                        }
                    }
                    if runner, event.hasPrefix("run{"), event.utf8.count < 262144 {
                        PlayCheckpoint.save(String(event.dropFirst(3)), key: store.runnerKey)
                        return
                    }
                    #if DEBUG
                    if runner && event.hasPrefix("debugRun:") { print(event) }
                    #endif
                    if river || runner {
                        if event == "stop" { Voice.stop(); return }
                        if river, event.hasPrefix("save{"), event.utf8.count < 8192 {
                            UserDefaults.standard.set(String(event.dropFirst(4)), forKey: "river21")
                            return
                        }
                        if river, event.hasPrefix("reply") {
                            reply = String(event.dropFirst(5).prefix(60))
                            showingReply = true
                            return
                        }
                        if river, event.hasPrefix("earned:"), let id=Int(event.dropFirst(7)), clips.indices.contains(id), clips[id].code==store.state.lang {
                            store.leagueEvent("word",term:clips[id].word.term)
                            return
                        }
                        if event == "rapids" { Haptic.thud(); return }
                        if event == "paddle" { Haptic.tap(); Sfx.play(.riverPaddle); return }
                        if event.hasPrefix("hear") || event.hasPrefix("say") {
                            let automatic = event.hasPrefix("hear")
                            if let id = Int(event.dropFirst(automatic ? 4 : 3)), clips.indices.contains(id) {
                                Voice.say(clips[id].word, automatic: automatic)
                            }
                            return
                        }
                    }
                    switch event {
                    case "ready": ready = true
                    case "close": dismiss()
                    case "error": failed = true
                    case "win":
                        store.leagueEvent(runner ? "runner" : river ? "river" : heritage ? "heritage" : mandombe ? "academy" : market != nil ? "market" : "wires")
                        if runner, let raw=PlayCheckpoint.load(String.self,key:store.runnerKey),
                           let progress=try? JSONSerialization.jsonObject(with:Data(raw.utf8)) as? [String:Any],
                           let term=(progress["learned"] as? [String])?.last {
                            store.leagueEvent("word",term:term)
                        }
                        Haptic.success(); Sfx.play(.wireWin)
                    case "miss": Haptic.error(); Sfx.play(.wireMiss)
                    case "undo": Haptic.tap(); Sfx.play(.wireUndo)
                    case "end": Haptic.success(); Sfx.play(.wireEnd)
                    case "hint": Haptic.tap(); Sfx.play(.wireHint)
                    case "next": Haptic.tap(); Sfx.play(.pop)
                    default:
                        if event.hasPrefix("tile"), let index = Int(event.dropFirst(4)), (0...8).contains(index) {
                            Haptic.tap(); Sfx.play(.wire, index)
                        }
                    }
                }
                .opacity(ready ? 1 : 0).allowsHitTesting(ready)
            }
            if runner && !failed && !ready {
                KapiArrival(course: store.state.lang) { dismiss() }
            } else if failed || !ready {
                VStack(spacing: 20) {
                    if failed {
                        Text(L("Le jeu n’a pas pu démarrer.", "The game couldn’t start.")).font(.text(19, .bold))
                    } else { ProgressView() }
                    Button(L("Retour", "Back")) { dismiss() }.buttonStyle(.chunky(.green))
                }.padding(30)
            }
        }.sheet(item: $card) { AcademyShare(image: $0.image) }
        .sheet(isPresented: $showingReply) {
            RiverEcho(prompt: reply, fr: store.state.ui == .fr).presentationDetents([.medium, .large])
        }.onDisappear { if river || runner || market != nil { Voice.stop() } }.onAppear { Sfx.prepareWires() }.task {
            try? await Task.sleep(for: .seconds(runner ? 60 : 10))
            if !Task.isCancelled && !ready { failed = true }
        }
    }
}

private struct WireSurface: UIViewRepresentable {
    let deck: WireDeck
    let river: Bool
    let runner: Bool
    let mandombe: Bool
    let heritage: Bool
    let market: BasicsData?
    let receive: (String) -> Void

    func makeCoordinator() -> Handler { Handler(receive) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.add(context.coordinator, name: "wires")
        #if DEBUG
        if runner {
            let diagnostics = """
            (() => {
              const note = value => window.webkit.messageHandlers.wires.postMessage('debugRun:' + String(value).slice(0,650))
              const report = console.error
              console.error = (...values) => { note(values.join(" ")); report.apply(console, values) }
              window.addEventListener('error', e => note('error ' + e.message))
              window.addEventListener('unhandledrejection', e => note('rejection ' + e.reason))
            })()
            """
            config.userContentController.addUserScript(WKUserScript(source: diagnostics, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        #endif
        let surface = WKWebView(frame: .zero, configuration: config)
        surface.navigationDelegate = context.coordinator
        surface.isOpaque = false
        // Heritage and the market use document scrolling. The other boards handle their own gestures.
        surface.scrollView.isScrollEnabled = heritage || market != nil
        surface.scrollView.contentInsetAdjustmentBehavior = .never
        let handler = context.coordinator
        func loadWebGame(_ surface: WKWebView) {
            if let page = try? deck.document(river: river, runner: runner, mandombe: mandombe, heritage: heritage, market: market) {
                surface.loadHTMLString(page, baseURL: nil)
            } else {
                DispatchQueue.main.async { receive("error") }
            }
        }
        if runner, let path = Bundle.main.privateFrameworksURL?.appendingPathComponent("UnityFramework.framework").path,
           FileManager.default.fileExists(atPath: path), Bundle.main.path(forResource: "globalgamemanagers", ofType: nil, inDirectory: "Data") != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak surface, weak handler] in
                guard let surface, let handler, surface.navigationDelegate != nil else { return }
                if let window = surface.window, handler.startNative(deck, window: window) { return }
                loadWebGame(surface)
            }
        } else { loadWebGame(surface) }
        return surface
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
    static func dismantleUIView(_ view: WKWebView, coordinator: Handler) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "wires")
        coordinator.stopNative()
        view.navigationDelegate = nil
        view.stopLoading()
    }

    final class Handler: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let receive: (String) -> Void
        init(_ receive: @escaping (String) -> Void) { self.receive = receive }
        private var native = false
        func startNative(_ deck: WireDeck, window: UIWindow) -> Bool {
            guard let data = try? JSONEncoder().encode(deck) else { return false }
            let request: NSMutableDictionary = ["json": String(decoding: data, as: UTF8.self), "window": window]
            let bus = NotificationCenter.default
            bus.addObserver(self, selector: #selector(gameEvent(_:)), name: .init("KapiGameEvent"), object: nil)
            bus.post(name: .init("KapiStart"), object: request)
            native = request["launched"] as? Bool == true
            if !native { bus.removeObserver(self, name: .init("KapiGameEvent"), object: nil) }
            return native
        }
        @objc private func gameEvent(_ note: Notification) {
            guard native, let event = note.object as? String else { return }
            if event == "close" || event == "error" { stopNative() }
            if event == "ready" { print("Kapi native player ready") }
            receive(event)
        }
        func stopNative() {
            guard native else { return }
            native = false
            NotificationCenter.default.removeObserver(self, name: .init("KapiGameEvent"), object: nil)
            NotificationCenter.default.post(name: .init("KapiStop"), object: nil)
        }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.frameInfo.isMainFrame, let event = message.body as? String { receive(event) }
        }
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(navigationAction.request.url?.absoluteString == "about:blank" ? .allow : .cancel)
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            #if DEBUG
            print("Web content process terminated")
            #endif
            receive("error")
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { receive("error") }
    }
}

// The web view receives no microphone permission, files or recorded audio.
private struct RiverEcho: View {
    let prompt: String
    let fr: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var recorder: AVAudioRecorder?
    @State private var player: AVAudioPlayer?
    @State private var recording = false
    @State private var waiting = false
    @State private var failed = false
    @State private var path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".m4a")
    @State private var work: Task<Void,Never>?
    private func stop() {
        recorder?.stop()
        recording = false
    }
    private func clear() {
        work?.cancel()
        stop()
        player?.stop()
        try? FileManager.default.removeItem(at: path)
        if recorder != nil {
            let audio = AVAudioSession.sharedInstance()
            try? audio.setActive(false, options: .notifyOthersOnDeactivation)
            try? audio.setCategory(.ambient, mode: .default, options: .mixWithOthers)
        }
        BackgroundMusic.shared.practiceSpeech(false)
    }
    private func record() {
        work?.cancel()
        player?.stop()
        waiting = true
        failed = false
        work = Task { @MainActor in
            let ok = await AVAudioApplication.requestRecordPermission()
            waiting = false
            guard !Task.isCancelled else { return }
            guard ok, phase == .active else { failed = true; return }
            do {
                let session = AVAudioSession.sharedInstance()
                let r = try AVAudioRecorder(url: path, settings: [
                    AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 24000, AVNumberOfChannelsKey: 1])
                recorder = r
                try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                try session.setActive(true)
                recording = r.record(forDuration: 5)
                failed = !recording
                try await Task.sleep(for: .seconds(5))
                recording = false
            } catch { if !Task.isCancelled { failed = true; stop() } }
        }
    }
    var body: some View {
        VStack(spacing: 18) {
            Text(prompt).font(.title.bold())
            Text(fr ? "Répète la phrase. Les 5 secondes restent sur ton appareil et sont effacées à la fermeture." : "Say it back. Your 5-second clip stays on this device and is deleted when you close this sheet.")
            if failed { Text(fr ? "Vérifie l’accès au micro et le son." : "Check microphone access and sound.").foregroundStyle(.red) }
            Button(recording ? (fr ? "Arrêter" : "Stop") : (fr ? "Enregistrer" : "Record")) {
                if recording { work?.cancel(); stop() } else { record() }
            }.buttonStyle(.borderedProminent).disabled(waiting)
            if recorder != nil && !recording && !waiting {
                Button(fr ? "Écouter" : "Play my reply") {
                    guard !BackgroundMusic.shared.mutedAll else { failed = true; return }
                    player = try? AVAudioPlayer(contentsOf: path)
                    failed = player?.play() != true
                }.buttonStyle(.bordered)
            }
            Button(fr ? "Fermer" : "Done") { dismiss() }
        }.padding(26).multilineTextAlignment(.center)
        .onAppear { Voice.stop(); BackgroundMusic.shared.practiceSpeech(true) }
        .onChange(of: phase) { _, new in if new == .background { clear(); dismiss() } }
        .onDisappear { clear() }
    }
}
