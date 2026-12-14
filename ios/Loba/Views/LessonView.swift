import SwiftUI

enum LessonMode {
    case lesson(Unit, Int)
    case practice(LessonBuilder.PracticeMode)

    var isLesson: Bool { if case .lesson = self { true } else { false } }
}

private typealias Answer = LessonAnswer

struct LessonView: View {
    let mode: LessonMode
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var session = LessonSession([])
    @State private var draft = LessonDraft()
    @State private var checkpointKey = ""
    @State private var started = false
    private var answer: Answer? { get { draft.answer } nonmutating set { draft.answer = newValue } }
    @State private var reward: Rules.Reward?
    @State private var confirmQuit = false
    @State private var outOfHearts = false
    @State private var shake = false
    @State private var sparks = 0
    /// The streak length being celebrated by the drum banner, while it is on screen.
    @State private var ngoma: Int?

    var body: some View {
        ZStack {
            if let reward {
                CompleteView(reward: reward, accuracy: session.accuracy, combo: session.bestCombo, practice: !mode.isLesson) {
                    dismiss()
                    // Once the celebration is over, offer the evening reminder (iOS asks only the first time).
                    Reminder.afterLesson()
                }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else if let exercise = session.current {
                VStack(spacing: 0) {
                    header
                    ScrollView {
                        ExerciseView(exercise: exercise, draft: $draft, locked: session.status != .answering) { check() }
                            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
                            .id(exercise.id)
                            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                    }
                    .scrollDismissesKeyboard(.interactively)
                    footer(exercise)
                }
                .readable(700)
                .offset(x: shake ? -8 : 0)
            }
        }
        .background(Color.paper.ignoresSafeArea())
        .overlay(alignment: .bottom) { Burst(trigger: sparks).frame(height: 420).padding(.bottom, 60) }
        .overlay(alignment: .bottom) {
            if let ngoma, reward == nil {
                NgomaBanner(combo: ngoma).padding(.bottom, 206)
                    .transition(.scale(scale: 0.4).combined(with: .opacity).combined(with: .move(edge: .bottom)))
                    .allowsHitTesting(false)
            }
        }
        .onAppear(perform: begin)
        .onDisappear { Voice.stop() }
        .onChange(of: draft) { saveDraft() }
        #if DEBUG
        .task {
            // `-autoplay` answers every exercise correctly (and `-autoplay wrong` misses the second one), for screenshots.
            guard let style = UserDefaults.standard.string(forKey: "autoplay") else { return }
            var n = 0
            while reward == nil, let e = session.current {
                try? await Task.sleep(for: .seconds(1.1))
                n += 1
                switch e.kind {
                case .meaning(let w, let o, _), .term(let w, let o), .listen(let w, let o): answer = .choice(style == "wrong" && n == 2 ? o.first { $0 != w }! : w)
                case .build(let s, _): answer = .tiles(Grading.toTiles(s.answer))
                case .type(let w): answer = .text(w.term)
                case .match:
                    // `-autoplay pairs` stops on the matching board with two pairs woven.
                    if style == "pairs" { draft.matched = [0, 2]; return }
                    answer = .matched
                }
                if style == "hold" { return }
                try? await Task.sleep(for: .seconds(0.5))
                check()
                try? await Task.sleep(for: .seconds(1.3))
                advance()
            }
        }
        #endif
        .accessibilityHidden(confirmQuit)
        .overlay {
            if confirmQuit {
                ZStack {
                    Color.black.opacity(0.58).ignoresSafeArea()
                        .onTapGesture { confirmQuit = false }
                    ViewThatFits(in: .vertical) {
                        exitCard
                        ScrollView { exitCard }
                    }
                    .padding(20)
                }
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape) { confirmQuit = false }
            }
        }
        .alert(L("Plus de cœurs", "Out of hearts"), isPresented: $outOfHearts) {
            if Rules.canBuy(store.state, .refill, Game.now()) {
                Button(L("Recharger (50 gemmes)", "Refill (50 gems)")) { store.buy(.refill); Sfx.play(.heart); advance() }
            }
            Button(L("Quitter", "Leave"), role: .cancel) { dismiss() }
        } message: { Text(L("Un cœur revient toutes les 30 minutes.", "A heart comes back every 30 minutes.")) }
    }

    private var exitCard: some View {
        KapiDialogCard(title: L("Quitter cette leçon ?", "Leave this lesson?")) {
            Button(L("Continuer à jouer", "Keep playing")) { confirmQuit = false }
                .buttonStyle(.chunky(.green))
            Button(L("Quitter la leçon", "Leave lesson")) { saveDraft(); dismiss() }
                .buttonStyle(.chunky(.outline))
        }
    }

    private var header: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 12) {
                Button { confirmQuit = true } label: {
                    Image(systemName: "xmark").font(.system(size: 18, weight: .heavy)).foregroundStyle(Color.ink2).frame(width: 44, height: 44)
                }
                .accessibilityLabel(L("Quitter la leçon", "Leave the lesson"))
                LessonTrail(solved: session.solved, total: session.total, combo: session.combo,
                            stumbled: session.status == .wrong, last: session.total - session.solved <= 1)
                if mode.isLesson {
                    HStack(spacing: 4) { Art(name: "heart", size: 26); Text("\(store.state.hearts)").font(.text(18, .heavy)).foregroundStyle(Color.coral).contentTransition(.numericText()) }
                        .frame(height: 44)
                }
            }
            .padding(.horizontal, 14).padding(.top, 6)
            // What is at stake on this run: the drum's count, or a clean sheet so far.
            HStack(spacing: 8) {
                if session.total - session.solved <= 1 {
                    Text(L("Dernière ligne droite !", "Last one!")).font(.text(13, .heavy)).foregroundStyle(Color.coralShade).transition(.opacity)
                }
                Spacer(minLength: 0)
                if session.combo >= 2 {
                    NgomaChip(combo: session.combo).transition(.scale.combined(with: .opacity))
                } else if session.mistakes == 0 && session.solved >= 1 {
                    Label(L("Sans faute", "Flawless so far"), systemImage: "sparkles").font(.text(13, .heavy)).foregroundStyle(Color.leafShade)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(height: 30).padding(.horizontal, 20)
            .animation(.spring(duration: 0.3, bounce: 0.5), value: session.combo)
            .animation(.spring(duration: 0.3, bounce: 0.3), value: session.mistakes)
            KubaBand(color: .grape, background: .sand, height: 6).opacity(0.56)
        }
    }

    @ViewBuilder
    private func footer(_ exercise: Exercise) -> some View {
        let status = session.status
        VStack(alignment: .leading, spacing: 12) {
            if status != .answering {
                HStack(alignment: .top, spacing: 12) {
                    FriendView(clip: status == .wrong ? .bonoboTryAgain : .bonoboCorrect, size: 72).id(status == .wrong)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(status == .wrong ? L("Pas tout à fait", "Not quite") : status == .typo ? L("Presque parfait !", "Almost perfect!") : cheer)
                            .font(.display(21)).foregroundStyle(status == .wrong ? Color.coralShade : .leafShade)
                        if status != .correct, let solution = solution(exercise) {
                            Text("\(L("Réponse", "Answer")) : \(solution)").font(.text(16, .bold)).foregroundStyle(status == .wrong ? Color.coralShade : .leafShade)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
            if status == .answering {
                if case let .listen(word, options) = exercise.kind {
                    Button(L("Je ne peux pas écouter", "Can’t listen now")) {
                        Voice.stop()
                        draft = LessonDraft()
                        session.queue[session.index].kind = .term(word, options: options)
                        saveDraft()
                    }
                    .font(.text(16, .bold)).frame(maxWidth: .infinity, minHeight: 44)
                }
                if case .match = exercise.kind { EmptyView() } else {
                    Button(L("Vérifier", "Check")) { check() }.buttonStyle(.chunky(.green)).disabled(!ready)
                }
            } else {
                Button(L("Continuer", "Continue")) { advance() }.buttonStyle(.chunky(status == .wrong ? .danger : .green))
            }
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background((status == .answering ? Color.paper : status == .wrong ? Color.coralTint : Color.leafTint).ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            if status == .answering { Rectangle().fill(Color.cocoa.opacity(0.12)).frame(height: 2) }
            else { KubaBand(color: status == .wrong ? .coralShade : .leafShade, background: status == .wrong ? .coralTint : .leafTint, height: 12).offset(y: -6) }
        }
        .animation(.spring(duration: 0.3, bounce: 0.3), value: status)
    }

    private var cheer: String {
        let own = store.language?.cheer ?? ""
        return [own.isEmpty ? L("Bravo !", "Well done!") : own, L("Bien joué !", "Nicely done!"), L("Excellent !", "Excellent!")][session.solved % 3]
    }

    private var ready: Bool {
        switch answer {
        case .choice, .matched: true
        case .tiles(let t): !t.isEmpty
        case .text(let t): !t.trimmingCharacters(in: .whitespaces).isEmpty
        case nil: false
        }
    }

    private func solution(_ e: Exercise) -> String? {
        switch e.kind {
        case .meaning(let w, _, _): w.meaning(store.state.ui)
        case .term(let w, _), .listen(let w, _), .type(let w): w.term
        case .build(let s, _): s.answer
        case .match: nil
        }
    }

    private func saveDraft() {
        guard started, !checkpointKey.isEmpty, reward == nil, !session.finished else { return }
        PlayCheckpoint.save(LessonCheckpoint(session: session, draft: draft), key: checkpointKey)
    }

    private func begin() {
        guard !started else { return }
        started = true
        let activity: String
        switch mode {
        case .lesson(let unit, let index): activity = "lesson:\(unit.id):\(index)"
        case .practice(let kind): activity = kind == .listen ? "practice:listen" : "practice:review"
        }
        checkpointKey = PlayCheckpoint.key(owner: store.learner?.email, language: store.state.lang, activity: activity)
        if let saved = PlayCheckpoint.load(LessonCheckpoint.self, key: checkpointKey), saved.valid {
            session = saved.session; draft = saved.draft
            return
        }
        let s = store.state, units = store.units, pool = Rules.unlockedWords(s, units)
        let seen = Set(s.words.keys.filter { $0.hasPrefix("\(s.lang):") }.map { String($0.dropFirst(s.lang.count + 1)) })
        switch mode {
        case .lesson(let unit, let index):
            session = LessonSession(LessonBuilder.lesson(unit, index, pool: pool, canListen: s.voice, seen: seen))
        case .practice(let kind):
            var words = Rules.reviewWords(s, s.lang, pool, Game.now())
            // Nothing due yet: practise the words met so far, weakest first.
            if words.count < 4 { words = pool.filter { seen.contains($0.term) }.shuffled() }
            session = LessonSession(LessonBuilder.practice(kind == .listen ? pool.shuffled() : words, pool: pool, mode: kind, canListen: s.voice))
        }
        if session.queue.isEmpty { dismiss() } else { saveDraft() }
    }

    private func check() {
        defer { saveDraft() }
        guard session.status == .answering, let e = session.current, let answer else { return }
        let grade: Grade
        switch (e.kind, answer) {
        case (.meaning(let w, _, _), .choice(let c)), (.term(let w, _), .choice(let c)), (.listen(let w, _), .choice(let c)): grade = c == w ? .correct : .wrong
        case (.build(let s, _), .tiles(let t)): grade = Grading.tiles(t, s.answer)
        case (.type(let w), .text(let t)): grade = Grading.typed(t, w.term)
        case (.match, .matched): grade = .correct
        default: return
        }
        session.grade(grade)
        if let w = e.word { store.recordWord(w.term, correct: grade != .wrong) }
        if grade == .wrong {
            Sfx.play(.wrong); Haptic.error()
            withAnimation(.default.repeatCount(3, autoreverses: true).speed(6)) { shake = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { shake = false }
            if mode.isLesson { store.loseHeart() }
        } else {
            Sfx.play(.correct, session.combo); Haptic.success()
            sparks += 1
            if [3, 5, 8, 12, 16, 20].contains(session.combo) { celebrate(session.combo) }
            if case .listen = e.kind {} else if let w = e.word { Voice.say(w, automatic: true) }
        }
    }

    private func celebrate(_ combo: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { Sfx.play(.drum); Haptic.thud() }
        withAnimation(.spring(duration: 0.45, bounce: 0.55)) { ngoma = combo }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) { if ngoma == combo { withAnimation(.easeIn(duration: 0.25)) { ngoma = nil } } }
    }

    private func advance() {
        guard reward == nil, !session.finished, session.status != .answering else { return }
        Voice.stop()
        if mode.isLesson && store.state.hearts == 0 && session.status == .wrong { outOfHearts = true; return }
        draft = LessonDraft()
        withAnimation(.spring(duration: 0.35)) { session.next() }
        guard session.finished else { saveDraft(); Sfx.play(.whoosh); return }
        PlayCheckpoint.remove(checkpointKey)
        var result = Rules.SessionResult(kind: mode.isLesson ? .lesson : .practice, mistakes: session.mistakes, bestCombo: session.bestCombo)
        if case .lesson(let unit, let index) = mode { result.unitId = unit.id; result.lessonIndex = index }
        let earned = store.complete(result)
        if earned.celebration == nil { Sfx.play(.complete) }
        withAnimation(.spring(duration: 0.5)) { reward = earned }
    }
}

// MARK: - Exercises

private struct ExerciseView: View {
    let exercise: Exercise
    @Binding var draft: LessonDraft
    private var answer: Answer? { get { draft.answer } nonmutating set { draft.answer = newValue } }
    let locked: Bool
    let submit: () -> Void
    @Environment(AppStore.self) private var store

    var body: some View {
        let ui = store.state.ui
        VStack(alignment: .leading, spacing: 18) {
            if exercise.retry {
                Label(L("Erreur précédente", "Previous mistake"), systemImage: "arrow.counterclockwise").font(.text(13, .heavy)).textCase(.uppercase).foregroundStyle(Color.sunShade)
            }
            switch exercise.kind {
            case .meaning(let w, let options, let isNew):
                if isNew && !exercise.retry { Label(L("Nouveau mot", "New word"), systemImage: "sparkle").font(.text(13, .heavy)).textCase(.uppercase).tracking(1).foregroundStyle(Color.plum) }
                title(L("Que veut dire ce mot ?", "What does this mean?"))
                prompt(w.term, word: w)
                choices(options, answer: w) { $0.meaning(ui) }
            case .term(let w, let options):
                title(L("Comment dit-on…", "How do you say…"))
                prompt(w.meaning(ui), word: nil)
                choices(options, answer: w) { $0.term }
            case .listen(let w, let options):
                title(L("Qu’entends-tu ?", "What do you hear?"))
                Button { Voice.say(w) } label: {
                    Image(systemName: "speaker.wave.3.fill").font(.system(size: 44, weight: .bold)).foregroundStyle(.white).frame(width: 110, height: 110)
                        .background(RoundedRectangle(cornerRadius: 28).fill(Color.grape)).background(RoundedRectangle(cornerRadius: 28).fill(Color.nightEdge).offset(y: 6))
                }
                .frame(maxWidth: .infinity).padding(.vertical, 8)
                .onAppear { Voice.say(w, automatic: true) }
                Text(L("Pas de son ? Désactive le mode silencieux, monte le volume et touche le haut-parleur pour réécouter.", "No sound? Turn off Silent Mode, turn up the volume, then tap the speaker to listen again."))
                    .font(.subheadline).foregroundStyle(Color.ink)
                choices(options, answer: w) { $0.term }
            case .match(let pairs):
                title(L("Relie les paires", "Match the pairs"))
                MatchBoard(pairs: pairs, matched: $draft.matched, meaningOrder: $draft.meaningOrder, locked: locked) { answer = .matched; submit() }
            case .build(let s, let tiles):
                title(L("Traduis cette phrase", "Translate this sentence"))
                prompt(s.prompt(ui), word: Word(term: s.answer, fr: s.fr, en: s.en, audio: s.audio))
                TileBoard(tiles: tiles, locked: locked, initial: { if case .tiles(let tiles) = answer { return tiles }; return [] }()) { answer = .tiles($0) }
            case .type(let w):
                title(L("Écris en \(store.language?.name(ui) ?? "")", "Type it in \(store.language?.name(ui) ?? "")"))
                prompt(w.meaning(ui), word: nil)
                TypeField(locked: locked, initial: { if case .text(let text) = answer { return text }; return "" }(), submit: submit) { answer = .text($0) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func title(_ text: String) -> some View { Text(text).font(.display(25)).foregroundStyle(Color.ink) }

    private func prompt(_ text: String, word: Word?) -> some View {
        HStack(alignment: .center, spacing: 2) {
            KapiView(height: 84)
            Bubble {
                HStack(spacing: 10) {
                    if let word, word.audio != nil { Image(systemName: "speaker.wave.2.fill").foregroundStyle(Color.grape) }
                    Text(text).font(.text(20, .heavy)).foregroundStyle(Color.ink)
                }
            }
            .onTapGesture { if let word { Voice.say(word) } }
        }
        .onAppear { if let word { Voice.say(word, automatic: true) } }
    }

    private func choices(_ options: [Word], answer correct: Word, label: @escaping (Word) -> String) -> some View {
        VStack(spacing: 10) {
            ForEach(Array(options.enumerated()), id: \.element) { i, option in
                let picked = answer == .choice(option)
                let tint: Color = !locked ? .grape : option == correct ? .leaf : picked ? .coral : .grape
                Button {
                    Sfx.play(.tile, i); Haptic.tap()
                    answer = .choice(option)
                } label: {
                    HStack(spacing: 14) {
                        DiamondBadge(text: "\(i + 1)", color: picked || (locked && option == correct) ? tint : .ink2, filled: picked || (locked && option == correct))
                        Text(label(option)).font(.text(18, .heavy)).foregroundStyle(Color.ink).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 15)
                    .card(selected: picked || (locked && option == correct), tint: tint)
                }
                .buttonStyle(.plain).disabled(locked)
                .scaleEffect(picked ? 1.02 : 1).animation(.spring(duration: 0.2, bounce: 0.5), value: picked)
            }
        }
    }
}

private struct MatchBoard: View {
    let pairs: [Word]
    @Binding var matched: Set<Int>
    @Binding var meaningOrder: [Int]
    let locked: Bool
    let done: () -> Void
    @Environment(AppStore.self) private var store
    @State private var selected: Int?
    @State private var wrong: Int?
    /// Bumped when a meaning is tapped before a word, to shake the hint.
    @State private var nudge = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text(instruction).font(.text(15, .bold)).foregroundStyle(wrong == nil ? Color.ink : .coralShade)
                    .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                Text("\(matched.count)/\(pairs.count)").font(.display(18)).foregroundStyle(Color.leafShade).contentTransition(.numericText())
                    .accessibilityLabel(L("\(matched.count) paires sur \(pairs.count)", "\(matched.count) of \(pairs.count) pairs"))
            }
            .frame(minHeight: 44).padding(.horizontal, 14).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 14).fill(wrong == nil ? Color.sand : .coralTint))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.cocoa.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])).padding(4))
            .keyframeAnimator(initialValue: 0.0, trigger: nudge) { view, x in view.offset(x: x) } keyframes: { _ in
                LinearKeyframe(-7, duration: 0.06); LinearKeyframe(7, duration: 0.1); LinearKeyframe(-4, duration: 0.08); LinearKeyframe(0, duration: 0.06)
            }
            .accessibilityAddTraits(.updatesFrequently)
            HStack(alignment: .top, spacing: 12) {
                column(Array(pairs.indices), left: true, title: store.language?.name(store.state.ui) ?? L("Mot", "Word"))
                column(meaningOrder, left: false, title: store.state.ui == .en ? "English" : "Français")
            }
        }
        .onAppear {
            if meaningOrder.isEmpty { meaningOrder = pairs.indices.shuffled() }
            if !locked && matched.count == pairs.count { done() }
        }
    }

    private var instruction: String {
        if matched.count == pairs.count { return L("Toutes les paires sont tissées !", "Every pair is woven!") }
        if let selected {
            if wrong != nil { return L("Pas cette paire. Essaie un autre sens pour « \(pairs[selected].term) ».", "Not a match. Try another meaning for “\(pairs[selected].term)”.") }
            return L("Quel est le sens de « \(pairs[selected].term) » ?", "What does “\(pairs[selected].term)” mean?")
        }
        return L("Touche un mot, puis son sens.", "Tap a word, then its meaning.")
    }

    private func tap(_ i: Int, left: Bool) {
        if left {
            selected = selected == i ? nil : i; wrong = nil
            Voice.say(pairs[i]); Sfx.play(.tile, i); Haptic.tap()
        } else if let chosen = selected {
            if chosen == i {
                withAnimation(.spring(duration: 0.35, bounce: 0.5)) { _ = matched.insert(i) }
                selected = nil; wrong = nil
                Sfx.play(.pop); Haptic.success()
                if matched.count == pairs.count { done() }
            } else { wrong = i; Haptic.error() }
        } else {
            nudge += 1; Haptic.tap()
        }
    }

    private func column(_ indices: [Int], left: Bool, title: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.text(13, .heavy)).textCase(.uppercase).tracking(0.8).foregroundStyle(Color.ink2)
            ForEach(indices, id: \.self) { i in
                let complete = matched.contains(i), picked = left && selected == i, incorrect = !left && wrong == i
                // A woven pair wears its own pattern and thread, the same on both sides.
                let thread = Thread.color(i)
                Button { tap(i, left: left) } label: {
                    HStack(spacing: 8) {
                        if complete { KubaMotif(index: i, color: thread, size: 26).transition(.scale.combined(with: .opacity)) }
                        Text(left ? pairs[i].term : pairs[i].meaning(store.state.ui))
                            .font(.text(17, .bold)).foregroundStyle(Color.ink).multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minHeight: 44).padding(.horizontal, 12).padding(.vertical, 8)
                    .card(selected: picked || complete || incorrect, tint: complete ? thread : incorrect ? .coral : .grape)
                }
                .buttonStyle(.plain).allowsHitTesting(!locked && !complete)
                .scaleEffect(picked ? 1.03 : 1).animation(.spring(duration: 0.2, bounce: 0.5), value: picked)
                .accessibilityValue(complete ? L("Trouvée", "Matched") : picked ? L("Sélectionné", "Selected") : "")
                .accessibilityHint(left ? L("Puis touche son sens dans la colonne de droite.", "Then tap its meaning in the right column.") : "")
            }
        }.frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

private struct TileBoard: View {
    let tiles: [String]
    let locked: Bool
    let changed: ([String]) -> Void
    /// Indexes into `tiles`, in the order the learner placed them.
    @State private var placed: [Int]
    init(tiles: [String], locked: Bool, initial: [String], changed: @escaping ([String]) -> Void) {
        self.tiles = tiles; self.locked = locked; self.changed = changed
        var used: [Int] = []
        for word in initial { if let i = tiles.indices.first(where: { tiles[$0] == word && !used.contains($0) }) { used.append(i) } }
        _placed = State(initialValue: used)
    }
    @Namespace private var space

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Flow(spacing: 8) {
                ForEach(placed, id: \.self) { i in tile(i, placed: true) }
            }
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
            .padding(.bottom, 8)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) }
            Flow(spacing: 8) {
                ForEach(tiles.indices, id: \.self) { i in
                    if placed.contains(i) {
                        Text(tiles[i]).font(.text(17, .bold)).padding(.horizontal, 14).padding(.vertical, 11).foregroundStyle(.clear)
                            .background(RoundedRectangle(cornerRadius: 13).fill(Color.line))
                    } else { tile(i, placed: false) }
                }
            }
        }
    }

    private func tile(_ i: Int, placed isPlaced: Bool) -> some View {
        Button {
            Haptic.tap()
            withAnimation(.spring(duration: 0.3, bounce: 0.35)) {
                if isPlaced { placed.removeAll { $0 == i }; Sfx.play(.tap) } else { placed.append(i); Sfx.play(.tile, placed.count - 1) }
            }
            changed(placed.map { tiles[$0] })
        } label: {
            Text(tiles[i]).font(.text(17, .bold)).foregroundStyle(Color.ink).padding(.horizontal, 14).padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 13).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color.line, lineWidth: 2))
                .background(RoundedRectangle(cornerRadius: 13).fill(Color.line).offset(y: 3))
        }
        .buttonStyle(.plain).disabled(locked)
        .matchedGeometryEffect(id: i, in: space)
    }
}

private struct TypeField: View {
    let locked: Bool
    let submit: () -> Void
    let changed: (String) -> Void
    @State private var text: String
    init(locked: Bool, initial: String, submit: @escaping () -> Void, changed: @escaping (String) -> Void) {
        self.locked = locked; self.submit = submit; self.changed = changed
        _text = State(initialValue: initial)
    }
    @FocusState private var focused: Bool

    var body: some View {
        TextField(L("Écris ici", "Type here"), text: $text)
            .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.done)
            .focused($focused).disabled(locked).fieldStyle()
            .onChange(of: text) { changed(text) }
            .onSubmit { submit() }
            .onAppear { focused = true }
    }
}

/// Lays children out left to right, wrapping to new lines.
struct Flow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal.width ?? .infinity, subviews)
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: rows.last.map { $0.y + $0.height } ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(bounds.width, subviews) {
            for item in row.items { subviews[item.index].place(at: CGPoint(x: bounds.minX + item.x, y: bounds.minY + row.y), proposal: .unspecified) }
        }
    }

    private struct Row { var y: CGFloat = 0, height: CGFloat = 0, width: CGFloat = 0; var items: [(index: Int, x: CGFloat)] = [] }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> [Row] {
        var rows = [Row()]
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            if rows[rows.count - 1].width + size.width > width, !rows[rows.count - 1].items.isEmpty {
                let last = rows[rows.count - 1]
                rows.append(Row(y: last.y + last.height + spacing))
            }
            rows[rows.count - 1].items.append((i, rows[rows.count - 1].width))
            rows[rows.count - 1].width += size.width + spacing
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows
    }
}

// MARK: - Lesson complete

private struct CompleteView: View {
    let reward: Rules.Reward
    let accuracy: Int
    let combo: Int
    let practice: Bool
    let done: () -> Void
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var count = 0
    @State private var crouch = false
    @State private var sweep = false
    @State private var revealed = false

    private let ink = Color(hex: "201746")
    private let violet = Color(hex: "7652EA")
    private let lime = Color(hex: "DBFF54")
    private let cream = Color(hex: "FFFAF2")

    var body: some View {
        if let achievement = reward.celebration {
            ElongaResult(achievement: achievement, reward: reward, accuracy: accuracy, combo: combo, done: done)
        } else {
            standardResult
        }
    }

    private var standardResult: some View {
        ZStack {
            cream.ignoresSafeArea()
            if !revealed {
                VStack(spacing: 22) {
                    Text(practice ? L("Pratique terminée !", "Practice done!") : L("Leçon terminée !", "Lesson complete!"))
                        .font(.display(46)).multilineTextAlignment(.center)
                    Text(L("Précision", "Accuracy") + " · " + String(count) + "%")
                        .font(.text(20, .heavy)).monospacedDigit()
                        .foregroundStyle(lime).padding(.horizontal, 20).padding(.vertical, 10)
                        .background(ink, in: Capsule())
                        .accessibilityLabel(L("Précision", "Accuracy") + " " + String(accuracy) + "%")
                    pose(crouch ? "crouch" : "wave", height: 166)
                }.foregroundStyle(ink).padding()
            }
            GeometryReader { geo in
                let diameter = 2 * hypot(geo.size.width, geo.size.height)
                Circle().fill(violet).frame(width: diameter, height: diameter)
                    .scaleEffect(sweep ? 1 : 0)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.72)
            }.ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
            if revealed {
                ScrollView {
                    VStack(spacing: 18) {
                        Text(L("Autocollant débloqué", "Sticker unlocked")).font(.display(30))
                        VStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 20).fill(Color(hex: "B5A6FF"))
                                Circle().fill(lime).padding(10)
                                pose("jump", height: 212)
                                HStack {
                                    Image(systemName: "sparkle").offset(y: -56)
                                    Spacer()
                                    Image(systemName: "sparkle").foregroundStyle(ink).offset(y: 55)
                                }.padding(16).accessibilityHidden(true)
                            }.frame(height: 212)
                            Text("MALAMU!").font(.display(40))
                            Text("KAPI  /  CONGOLINGO").font(.text(14, .heavy))
                        }
                        .foregroundStyle(ink).padding(12).frame(maxWidth: 276)
                        .background(cream, in: RoundedRectangle(cornerRadius: 30))
                        .overlay(RoundedRectangle(cornerRadius: 30).strokeBorder(ink, lineWidth: 3))
                        Text("+\(reward.xp) XP").font(.display(36)).foregroundStyle(lime)
                        HStack(spacing: 14) {
                            Text("\(accuracy)% " + L("de précision", "accuracy"))
                            Text(reward.gems > 0 ? "+\(reward.gems) " + L("gemmes", "gems") : "×\(combo) Ngoma")
                        }.font(.text(16, .heavy))
                        if reward.streakExtended {
                            let days = Rules.visibleStreak(store.state, store.today)
                            Text(L("Série : \(days) j", "Streak: \(days)d")).font(.text(18, .heavy))
                        }
                    }
                    .padding(20).frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .safeAreaInset(edge: .bottom) {
                    Button(L("Continuer", "Continue"), action: done)
                        .buttonStyle(.chunky(.green)).padding().readable(560)
                }
                .foregroundStyle(.white)
                .transition(still ? .opacity : .scale(scale: 0.82).combined(with: .opacity))
            }
        }
        .task {
            Haptic.success()
            do {
                if !still {
                    for step in 1...16 {
                        try await Task.sleep(for: .milliseconds(42))
                        count = accuracy * step / 16
                    }
                } else { count = accuracy }
                try await Task.sleep(for: .milliseconds(900))
                crouch = !still
                if !still { try await Task.sleep(for: .milliseconds(180)) }
                withAnimation(still ? nil : .easeInOut(duration: 0.45)) { sweep = true }
                if !still { try await Task.sleep(for: .milliseconds(400)) }
                withAnimation(still ? nil : .spring(duration: 0.55, bounce: 0.22)) { revealed = true }
                Sfx.play(.drum)
                if reward.streakExtended {
                    try await Task.sleep(for: .milliseconds(850))
                    Sfx.play(.streak)
                }
            } catch { return }
        }
    }

    private func pose(_ name: String, height: CGFloat) -> some View {
        Image("kapi-splash-" + name)
            .resizable().interpolation(.high).scaledToFit()
            .frame(height: height).accessibilityHidden(true)
    }
}
