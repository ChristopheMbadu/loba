import SwiftUI
import CoreMotion

struct GuessWordGame: View {
    let words: [Word]
    let ui: UiLang
    let notebook: String
    @State private var source = 0
    @State private var editBook = false
    @State private var personal: [Word] = []

    private var chosen: [Word] {
        switch source {
        case 1: return personal
        case 2: return Array(personal.shuffled().prefix(4)) + Array(words.shuffled().prefix(4))
        default: return words
        }
    }
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var deck: [Word] = []
    @State private var index = 0
    @State private var missed: [Word] = []
    @State private var phase = Phase.intro
    private enum Phase { case intro, positioning, countdown, playing, recap }

    @State private var rotation = 90.0
    @State private var seconds = 60
    @State private var count = 3
    @State private var feedback: Bool?
    @State private var scored = 0
    @State private var useButtons = false

    private var horizontal: Bool { phase == .countdown || phase == .playing }

    var body: some View {
        GeometryReader { geo in
            let turn = horizontal && geo.size.height > geo.size.width
            content
                .frame(width: turn ? geo.size.height : geo.size.width,
                       height: turn ? geo.size.width : geo.size.height)
                .rotationEffect(.degrees(turn ? rotation : 0))
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .background(backdrop.ignoresSafeArea())
        .onAppear { loadBook() }
        .fullScreenCover(isPresented: $editBook, onDismiss: loadBook) { PhrasebookView(key: notebook, words: words, ui: ui) }
    }

    private func loadBook() {
        personal = Notebook.read(notebook).map {
            Word(term: $0.term, fr: $0.translation, en: $0.translation, audio: nil)
        }
    }

    private var backdrop: Color {
        if let feedback { return feedback ? Color(hex: "087844") : Color(hex: "BA3044") }
        return horizontal ? Color.dusk : Color.paper
    }

    private var content: some View {
        VStack(spacing: 16) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(12) }
                    .accessibilityLabel(L("Fermer", "Close"))
                Spacer()
                if phase == .playing { HStack(spacing: 16) {
                    Label("\(seconds)s", systemImage: "timer").foregroundStyle(seconds <= 5 ? Color.sun : .white)
                    Label("\(scored)", systemImage: "star.fill").foregroundStyle(Color.sun)
                }.monospacedDigit() }
            }
            Spacer()
            switch phase {
            case .intro:
                GameIntro(art:"guess",title:L("Devine le mot","Guess the word"),detail:L("Jouez à deux.","Play with a partner."),tone:.lilac)
                    .multilineTextAlignment(.leading)
                Text(L("Tiens le téléphone contre ton front, écran vers ton partenaire. Ton partenaire décrit le mot sans le dire. Devine-le dans la langue que tu apprends.", "Hold the phone to your forehead with the screen facing your partner. They describe the word without saying it. Guess it aloud in the language you’re learning."))
                Text(L("Incline l’écran vers le sol si tu trouves, vers le ciel pour passer. Tu peux aussi toucher les boutons.", "Tilt the screen toward the floor for correct or toward the ceiling to pass. You can also tap the buttons."))
                HStack {
                    ForEach(0..<3) { slot in
                        Button {
                            source = slot
                            Sfx.play(.tile, slot)
                        } label: {
                            VStack {
                                Art(name: ["cards", "book", "word"][slot], size: 28)
                                Text(["Studio", L("Mon carnet", "My cards"), L("Mixte", "Mixed")][slot])
                                    .font(.text(14, .heavy))
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(source == slot ? TileTone.lilac.colors.surface : .white, in: RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(source == slot ? Color.grape : Color.line, lineWidth: 2))
                        }.buttonStyle(.plain).accessibilityAddTraits(source == slot ? .isSelected : [])
                    }
                }
                if source != 0 {
                    Button(L("Choisir ou écrire mes cartes", "Pick or write my cards")) { editBook = true }
                }
                if source != 1 && words.isEmpty {
                    Text(L("Aucun mot Studio disponible pour ce jeu.", "No Studio words available for this game."))
                }
                Button(L("Jouer", "Play")) { start(chosen) }.buttonStyle(.chunky(.green))
                    .disabled(chosen.isEmpty || (source == 2 && (words.isEmpty || personal.isEmpty)))
            case .positioning:
                Image(systemName: "rotate.right").font(.largeTitle)
                Text(L("Tourne ton téléphone à l’horizontale, écran vers ton partenaire.", "Turn the phone sideways with the screen facing your partner."))
                Button(L("Utiliser les boutons", "Use buttons")) {
                    useButtons = true
                    phase = .countdown
                }
            case .countdown:
                Text(L("Prêt ?", "Ready?")).font(.display(24))
                GuessBeat {
                    Text(count == 0 ? L("Partez !", "Go!") : String(count))
                        .font(.display(count == 0 ? 28 : 58)).monospacedDigit()
                }.id(count)
            case .playing:
                let word = deck[index]
                if let feedback {
                    GuessBeat(direction: feedback ? 1 : -1) {
                        Image(systemName: feedback ? "checkmark" : "arrow.turn.up.right")
                            .font(.system(size: 44, weight: .bold))
                    }
                    Text(feedback ? L("Trouvé !", "Got it!") : L("Passé !", "Passed!"))
                        .font(.display(46))
                    Text(word.term).font(.text(20, .heavy))
                } else {
                    VStack(spacing: 8) {
                        KubaBand(height: 6).frame(width: 84).clipShape(Capsule())
                        Text(word.term).font(.display(58)).minimumScaleFactor(0.45).lineLimit(2)
                        Text(word.meaning(ui)).font(.text(20, .bold)).foregroundStyle(Color.ink2)
                    }
                    .padding(12).frame(maxWidth: .infinity)
                    .foregroundStyle(Color.ink)
                    .background(RoundedRectangle(cornerRadius: 24).fill(.white))
                    if useButtons {
                        HStack {
                            Button(L("Passer", "Pass")) { answer(false) }.buttonStyle(.chunky(.outline))
                            Button(L("Trouvé !", "Got it!")) { answer(true) }.buttonStyle(.chunky(.green))
                        }
                    }
                }
            case .recap:
                Image(systemName: "trophy.fill").font(.largeTitle).foregroundStyle(Color.sunShade)
                Text(L("Manche terminée", "Round complete")).font(.display(30))
                Text(L("Mots trouvés", "Words guessed") + " · \(scored) / \(scored + missed.count)")
                if !missed.isEmpty {
                    ScrollView {
                        ForEach(missed, id: \.term) { word in
                            VStack(alignment: .leading) {
                                Text(word.term).bold()
                                Text(word.meaning(ui))
                                if !word.example.isEmpty { Text(word.example).italic() }
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
                        }
                    }
                    Button(L("Rejouer les mots passés", "Retry passed words")) { start(missed) }.buttonStyle(.chunky(.green))
                }
                Button(L("Nouvelle manche", "New round")) { start(chosen) }.buttonStyle(.chunky(.outline))
            }
            Spacer()
        }
        .font(.text(18)).foregroundStyle(horizontal ? Color.white : Color.ink).multilineTextAlignment(.center)
        .padding(20).readable(horizontal ? 900 : 620).background(backdrop.ignoresSafeArea())
        .onChange(of:phase) { _,next in
            if next == .recap && scored>0 { AppStore.shared.leagueEvent("guess") }
        }
        .task(id: scenePhase == .active ? feedback : nil) {
            guard feedback != nil, scenePhase == .active else { return }
            do { try await Task.sleep(for: .milliseconds(900)) } catch { return }
            feedback = nil
            if seconds == 0 || index + 1 == deck.count {
                Sfx.play(.complete)
                phase = .recap
            } else {
                index += 1
            }
        }
        .task(id: scenePhase == .active && (phase == .positioning || horizontal)) {
            guard scenePhase == .active, phase == .positioning || horizontal else { return }
            let motion = CMMotionManager()
            motion.deviceMotionUpdateInterval = 0.04
            if motion.isDeviceMotionAvailable { motion.startDeviceMotionUpdates() }
            defer { motion.stopDeviceMotionUpdates() }
            var armed = false
            while !Task.isCancelled {
                if let g = motion.deviceMotion?.gravity {
                    let upright = abs(g.x) > 0.82 && abs(g.z) < 0.32
                    if phase == .positioning && upright {
                        rotation = g.x < 0 ? 90 : -90
                        phase = .countdown
                    }
                    if phase == .playing && !useButtons {
                        if upright { armed = true }
                        if armed && abs(g.z) > 0.72 {
                            armed = false
                            answer(g.z > 0)
                        }
                    }
                }
                do { try await Task.sleep(for: .milliseconds(40)) } catch { return }
            }
        }
        .task(id: scenePhase == .active && horizontal) {
            guard scenePhase == .active, horizontal else { return }
            while phase == .countdown {
                if count == 0 { Sfx.play(.coin) } else { Sfx.play(.tile, 3 - count) }
                do { try await Task.sleep(for: .milliseconds(count == 0 ? 450 : 1000)) } catch { return }
                if count == 0 { phase = .playing } else { count -= 1 }
            }
            while phase == .playing {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard phase == .playing else { return }
                seconds -= 1
                if seconds == 0 {
                    if feedback == nil { Sfx.play(.complete); phase = .recap }
                    return
                }
                else if seconds <= 5 { Sfx.play(.tick) }
            }
        }
    }

    private func start(_ pool: [Word]) {
        var seen = Set<String>()
        deck = Array(pool.shuffled().filter { !$0.term.isEmpty && seen.insert($0.term.lowercased()).inserted }.prefix(8))
        guard !deck.isEmpty else { return }
        missed = []
        index = 0
        scored = 0
        count = 3
        seconds = 60
        useButtons = false
        phase = .positioning
    }

    private func answer(_ correct: Bool) {
        guard phase == .playing, feedback == nil, seconds > 0 else { return }
        feedback = correct
        if correct {
            if source==0 { AppStore.shared.leagueEvent("word",term:deck[index].term) }
            scored += 1
            Sfx.play(.correct, min(scored, 5))
            Haptic.success()
        } else {
            missed.append(deck[index])
            Sfx.play(.whoosh)
            Haptic.thud()
        }

    }
}

/// A quick tilt settles into a steady badge while the outer ring expands.
private struct GuessBeat<Content: View>: View {
    var direction: Double = 0
    @ViewBuilder var content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        ZStack {
            Circle().stroke(Color.sun.opacity(0.6), lineWidth: 3)
                .scaleEffect(reduceMotion || settled ? 1 : 0.72)
            content()
                .scaleEffect(reduceMotion || settled ? 1 : 0.7)
                .rotation3DEffect(.degrees(reduceMotion || settled ? 0 : direction * 55), axis: (x: 1, y: 0, z: 0))
        }
        .foregroundStyle(Color.white)
        .frame(width: 94, height: 94)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.38, bounce: 0.25)) { settled = true }
        }
    }
}
