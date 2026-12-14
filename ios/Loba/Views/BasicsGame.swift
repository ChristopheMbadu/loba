import SwiftUI

/// Mituya na langi: counting and colours. Each level shows its words first, then asks eight questions:
/// count the shapes, read the word, build a number from its parts, pick the right paint.
/// Stars are kept on this phone; no XP, hearts or synced progress change here.
struct BasicsGame: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    private enum Phase { case hub, learn, play, done }
    private enum Status { case answering, right, wrong }

    @State private var market = false
    @State private var groupStart = 21
    @State private var data: BasicsData?
    @State private var stars: [String: Int] = [:]
    @State private var phase = Phase.hub
    @State private var level = Basics.levels[0]
    @State private var asks: [Basics.Ask] = []
    @State private var index = 0
    @State private var status = Status.answering
    @State private var picked: Int?
    @State private var built: [Int] = []
    @State private var mistakes = 0
    @State private var combo = 0
    /// One patch of cloth for each question: the colour answered, or nil for a miss.
    @State private var cloth: [Color?] = []

    private var ui: UiLang { store.state.ui }
    private var key: String { Basics.key(store) }

    var body: some View {
        ZStack {
            RaffiaGround()
            if let data {
                switch phase {
                case .hub: hub(data)
                case .learn: learn(data)
                case .play: play(data)
                case .done: done
                }
            } else {
                VStack(spacing: 14) {
                    FriendView(clip: .elephantResting, size: 150)
                    Text(L("Ce jeu arrive bientôt pour cette langue.", "This game is coming soon for this language.")).font(.text(17, .bold)).foregroundStyle(Color.ink2).multilineTextAlignment(.center)
                    Button(L("Retour", "Back")) { dismiss() }.buttonStyle(.chunky(.outline))
                }
                .padding(30)
            }
        }
        .fullScreenCover(isPresented: $market) {
            if let data { WordWires(market: data) }
        }
        .onAppear {
            data = Basics.bundled(store.state.lang)
            data?.applyStudio(store.units.flatMap(\.words))
            stars = Basics.readStars(key)
            #if DEBUG
            // `-basics n3` opens that level's words, `-basics n3.play` its questions, `-basics n3.done` its end,
            // and `-basics n3.auto` plays it through by itself, missing the third question.
            if let ask = UserDefaults.standard.string(forKey: "basics"), let found = Basics.levels.first(where: { ask.hasPrefix($0.id) }), data != nil {
                level = found
                if ask.hasSuffix(".play") { start() } else if ask.hasSuffix(".done") { start(); mistakes = 1; phase = .done }
                else if ask.hasSuffix(".auto") { start(); autoplay() } else { phase = .learn }
            }
            #endif
        }
    }

    private func title(_ level: Basics.Level) -> String {
        if level.colours { return L("Langi · Les couleurs", "Langi · Colours") }
        return "\(level.numbers.first ?? 0) – \(level.numbers.last ?? 0)"
    }

    private func close(_ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: "xmark").font(.system(size: 18, weight: .heavy)).foregroundStyle(Color.ink2).frame(width: 44, height: 44) }
            .accessibilityLabel(L("Fermer", "Close"))
    }

    // MARK: the levels

    private func hub(_ data: BasicsData) -> some View {
        VStack(spacing: 0) {
            HStack { close { dismiss() }; Spacer() }.padding(.horizontal, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    GameIntro(art:"numbers",title:L("Le marché de Kapi","Kapi’s Market"),detail:L("Compte les fruits, trouve ton bus et paie en jetons. En lingala, à ton rythme.","Count fruit, catch a bus and pay in tokens. Try it in Lingala at your own pace."),tone:.gold)
                    Button(L("Explorer le marché","Explore the market")) { market = true }.buttonStyle(.chunky(.green))
                    Text(L("Leçons · Mituya na langi","Lessons · Mituya na langi")).font(.text(15,.bold)).foregroundStyle(Color.ink2)
                    Text(L("Mituya · Les nombres", "Mituya · Numbers")).font(.display(22)).foregroundStyle(Color.ink)
                    ForEach(Basics.levels.filter { !$0.colours }) { card($0, data) }
                    Text(L("Langi · Les couleurs", "Langi · Colours")).font(.display(22)).foregroundStyle(Color.ink).padding(.top, 6)
                    ForEach(Basics.levels.filter(\.colours)) { card($0, data) }
                }
                .padding(.horizontal, 18).padding(.bottom, 30).readable(560)
            }
        }
    }

    private func card(_ level: Basics.Level, _ data: BasicsData) -> some View {
        let open = Basics.open(level, stars: stars), won = stars[level.id] ?? 0
        let taste = level.colours ? data.colors.prefix(3).map(\.term).joined(separator: " · ") : level.numbers.prefix(3).map { Basics.word($0, data.numbers) }.joined(separator: " · ")
        return Button {
            Sfx.play(.tap); self.level = level; phase = .learn
        } label: {
            HStack(spacing: 14) {
                if level.colours {
                    HStack(spacing: -10) { ForEach(data.colors.prefix(3), id: \.id) { Circle().fill(Color(hex: $0.hex)).frame(width: 30, height: 30).overlay(Circle().stroke(Color.cocoa.opacity(0.35), lineWidth: 1.5)) } }.frame(width: 62)
                } else {
                    DiamondBadge(text: "\(level.numbers.first ?? 0)", color: open ? .sky : .muted, filled: won > 0).frame(width: 62)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(level.colours ? L("Les six couleurs", "The six colours") : title(level)).font(.display(19)).foregroundStyle(Color.ink)
                    Text(open ? taste + "…" : L("Gagne une étoile au niveau précédent.", "Earn a star on the level before.")).font(.text(14)).foregroundStyle(Color.muted).lineLimit(1)
                }
                Spacer(minLength: 0)
                if open {
                    HStack(spacing: 1) { ForEach(0..<3, id: \.self) { Art(name: "star", size: 20).opacity($0 < won ? 1 : 0.22).saturation($0 < won ? 1 : 0) } }
                } else {
                    Art(name: "chestLocked", size: 30)
                }
            }
            .padding(14).gameTile(won > 0 ? .mint : .ivory)
        }
        .buttonStyle(.plain).disabled(!open).opacity(open ? 1 : 0.6)
        .accessibilityLabel("\(title(level)), \(won)/3")
    }

    // MARK: the words, before the questions

    private func learn(_ data: BasicsData) -> some View {
        VStack(spacing: 0) {
            HStack { close { phase = .hub }; Text(title(level)).font(.display(22)).foregroundStyle(Color.ink); Spacer() }.padding(.horizontal, 10)
            ScrollView {
                VStack(spacing: 10) {
                    if level.colours {
                        ForEach(data.colors, id: \.id) { paint in
                            HStack(spacing: 14) {
                                listen(paint.recording)
                                pot(paint, size: 46)
                                Text(paint.term).font(.display(22)).foregroundStyle(Color.ink)
                                Spacer()
                                Text(ui == .fr ? paint.fr : paint.en).font(.text(16)).foregroundStyle(Color.muted)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 10).patch(.white, radius: 18, lift: 3)
                        }
                    } else {
                        if level.numbers.count > 10 {
                            // Explain the pattern before the longer list.
                            Text(L("Dizaine, puis « \(data.numbers.and) », puis unité.", "Tens, then “\(data.numbers.and)”, then the unit.")).font(.text(16, .bold)).foregroundStyle(Color.ink2)
                        }
                        if level.numbers.count > 10 {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3)) {
                                ForEach(Array(stride(from: 21, through: 91, by: 10)), id: \.self) { start in
                                    Button {
                                        groupStart = start
                                    } label: {
                                        Text("\(start)–\(start == 91 ? 100 : start + 8)").font(.text(15,.bold))
                                            .frame(maxWidth:.infinity,minHeight:44)
                                            .foregroundStyle(groupStart == start ? Color.white : Color.ink)
                                            .background(groupStart == start ? Color.skyShade : Color.white, in: RoundedRectangle(cornerRadius:14))
                                    }.accessibilityAddTraits(groupStart == start ? [.isSelected] : [])
                                }
                            }
                            Text(L("Le quiz mélange tous les groupes.","The quiz mixes all groups.")).font(.text(14)).foregroundStyle(Color.ink2)
                        }
                        ForEach(level.numbers.filter { level.numbers.count <= 10 || (groupStart...(groupStart + 9)).contains($0) }, id: \.self) { n in
                            HStack(spacing: 14) {
                                Text("\(n)").font(.display(26)).foregroundStyle(Color.skyShade).frame(width: 52, alignment: .leading)
                                Text(Basics.word(n, data.numbers)).font(.display(21)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                                Spacer(minLength: 0)
                                listen(data.numbers.entries[n])
                            }
                            .padding(.horizontal, 16).padding(.vertical, 10).patch(.white, radius: 18, lift: 3)
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 8).readable(560)
            }
            Button(L("C’est parti", "Let’s go")) { start() }.buttonStyle(.chunky(.green)).padding(.horizontal, 18).padding(.vertical, 12).readable(560)
        }
    }

    @ViewBuilder
    private func listen(_ word: Word?) -> some View {
        if let word, word.audio != nil {
            Button { Voice.say(word) } label: {
                Image(systemName: "speaker.wave.2.fill").frame(width: 44, height: 44)
            }
            .accessibilityLabel(L("Écouter", "Listen") + " · " + word.term)
        }
    }

    private func start() {
        guard let data else { return }
        var rng = SystemRandomNumberGenerator()
        asks = Basics.round(level, data, using: &rng)
        index = 0; status = .answering; picked = nil; built = []; mistakes = 0; combo = 0; cloth = []
        phase = .play
    }

    // MARK: the questions

    private func pot(_ paint: BasicsData.Paint, size: CGFloat) -> some View {
        Circle().fill(Color(hex: paint.hex)).frame(width: size, height: size)
            .overlay(Circle().strokeBorder(Color.cocoa.opacity(0.45), style: StrokeStyle(lineWidth: 2, dash: [5, 4])).padding(-5))
            .overlay(Circle().stroke(Color.cocoa.opacity(0.25), lineWidth: 1.5))
            .padding(5)
    }

    private func play(_ data: BasicsData) -> some View {
        let ask = asks[index]
        return VStack(spacing: 0) {
            HStack(spacing: 6) {
                close { phase = .hub }
                LessonTrail(solved: index + (status == .right ? 1 : 0), total: asks.count, combo: combo, stumbled: status == .wrong, last: index == asks.count - 1)
            }
            .padding(.horizontal, 10)
            if level.colours {
                // The cloth being dyed: one patch for each answer.
                HStack(spacing: 5) {
                    ForEach(0..<asks.count, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 6).fill(i < cloth.count ? (cloth[i] ?? Color.sand) : Color.sand.opacity(0.6))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.cocoa.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [3, 3])))
                            .frame(height: 22)
                    }
                }
                .padding(.horizontal, 20).padding(.top, 4)
            }
            KubaBand(color: .cocoa, background: .sand, height: 10).opacity(0.85).padding(.top, 6)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    question(ask, data)
                }
                .padding(.horizontal, 20).padding(.top, 16).readable(560)
            }
            footer(ask, data)
        }
        .animation(.spring(duration: 0.3, bounce: 0.3), value: status)
        .animation(.spring(duration: 0.25, bounce: 0.3), value: built)
    }

    private func heading(_ text: String) -> some View { Text(text).font(.display(25)).foregroundStyle(Color.ink) }

    @ViewBuilder
    private func question(_ ask: Basics.Ask, _ data: BasicsData) -> some View {
        switch ask {
        case .count(let n, let options):
            heading(L("Combien y en a-t-il ?", "How many are there?"))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(0..<n, id: \.self) { KubaMotif(index: $0 % 6, color: Thread.color($0), size: 44) }
            }
            .padding(14).frame(maxWidth: .infinity).patch(.sand, radius: 20, lift: 3)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(n)")
            words(options.map { Basics.word($0, data.numbers) }, answer: options.firstIndex(of: n) ?? 0)
        case .read(let n, let options):
            heading(L("Quel nombre est-ce ?", "Which number is this?"))
            said(Basics.word(n, data.numbers))
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, value in
                    choice(i, answer: options.firstIndex(of: n) ?? 0) { Text("\(value)").font(.display(34)).foregroundStyle(Color.ink).frame(maxWidth: .infinity).padding(.vertical, 14) }
                }
            }
        case .build(let n, let tray):
            heading(L("Écris ce nombre", "Build this number"))
            Text("\(n)").font(.display(64)).foregroundStyle(Color.skyShade).frame(maxWidth: .infinity)
            // What has been put down so far.
            FlowRow(spacing: 8) {
                ForEach(built, id: \.self) { i in
                    Button { if status == .answering { built.removeAll { $0 == i }; Sfx.play(.tap) } } label: { tile(tray[i]) }.buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading).padding(10).patch(.sand, radius: 18, lift: 3)
            FlowRow(spacing: 8) {
                ForEach(Array(tray.enumerated()), id: \.offset) { i, word in
                    Button { if status == .answering, !built.contains(i) { built.append(i); Sfx.play(.tile, built.count) } } label: { tile(word).opacity(built.contains(i) ? 0.25 : 1) }
                        .buttonStyle(.plain).disabled(built.contains(i))
                }
            }
        case .paint(let c, let options):
            heading(L("Trouve cette couleur", "Find this colour"))
            said(data.colors[c].term)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, value in
                    choice(i, answer: options.firstIndex(of: c) ?? 0) { pot(data.colors[value], size: 62).frame(maxWidth: .infinity).padding(.vertical, 8) }
                        .accessibilityLabel(ui == .fr ? data.colors[value].fr : data.colors[value].en)
                }
            }
        case .name(let c, let options):
            heading(L("Quelle couleur est-ce ?", "Which colour is this?"))
            pot(data.colors[c], size: 96).frame(maxWidth: .infinity)
                .accessibilityLabel(ui == .fr ? data.colors[c].fr : data.colors[c].en)
            words(options.map { data.colors[$0].term }, answer: options.firstIndex(of: c) ?? 0)
        }
    }

    /// The word being asked about, said by Loba.
    private func said(_ word: String) -> some View {
        HStack(spacing: 2) {
            KapiView(height: 84)
            Bubble { Text(word).font(.text(22, .heavy)).foregroundStyle(Color.ink) }
        }
    }

    private func tile(_ word: String) -> some View {
        Text(word).font(.text(18, .heavy)).foregroundStyle(Color.ink).padding(.horizontal, 14).padding(.vertical, 10).card()
    }

    private func words(_ options: [String], answer: Int) -> some View {
        VStack(spacing: 10) {
            ForEach(Array(options.enumerated()), id: \.offset) { i, word in
                choice(i, answer: answer) {
                    HStack(spacing: 12) {
                        DiamondBadge(text: "\(i + 1)", color: picked == i ? .sky : .cocoa, filled: picked == i)
                        Text(word).font(.text(18, .bold)).foregroundStyle(Color.ink)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                }
            }
        }
    }

    /// One of the answers to tap. It is marked as soon as it is touched: green if right, red if not, and the right one shown.
    private func choice(_ i: Int, answer: Int, @ViewBuilder label: () -> some View) -> some View {
        let shown = status != .answering, right = shown && i == answer, wrong = shown && picked == i && i != answer
        return Button { grade(i == answer, picked: i) } label: {
            label().card(selected: right || wrong, tint: right ? .leaf : .coral)
        }
        .buttonStyle(.plain).disabled(shown).opacity(shown && !right && !wrong ? 0.55 : 1)
    }

    private func grade(_ right: Bool, picked: Int? = nil) {
        guard status == .answering, let data else { return }
        self.picked = picked
        status = right ? .right : .wrong
        if right {
            let term:String
            switch asks[index] {
            case .count(let n,_), .read(let n,_), .build(let n,_): term=Basics.word(n,data.numbers)
            case .paint(let c,_), .name(let c,_): term=data.colors[c].term
            }
            AppStore.shared.leagueEvent("word",term:term)
        }
        if right { combo += 1; Sfx.play(.correct, combo); Haptic.success() } else { combo = 0; mistakes += 1; Sfx.play(.wrong); Haptic.error() }
        if level.colours, case .paint(let c, _) = asks[index] { cloth.append(right ? Color(hex: data.colors[c].hex) : nil) }
        else if level.colours, case .name(let c, _) = asks[index] { cloth.append(right ? Color(hex: data.colors[c].hex) : nil) }
    }

    private func solution(_ ask: Basics.Ask, _ data: BasicsData) -> String {
        switch ask {
        case .count(let n, _), .build(let n, _): Basics.word(n, data.numbers)
        case .read(let n, _): "\(n)"
        case .paint(let c, _): ui == .fr ? data.colors[c].fr : data.colors[c].en
        case .name(let c, _): data.colors[c].term
        }
    }

    @ViewBuilder
    private func footer(_ ask: Basics.Ask, _ data: BasicsData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if status != .answering {
                HStack(alignment: .top, spacing: 12) {
                    FriendView(clip: status == .wrong ? .bonoboTryAgain : .bonoboCorrect, size: 72).id(status)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(status == .wrong ? L("Pas tout à fait", "Not quite") : "Malamu mingi !").font(.display(21)).foregroundStyle(status == .wrong ? Color.coralShade : .leafShade)
                        if status == .wrong { Text("\(L("Réponse", "Answer")) : \(solution(ask, data))").font(.text(16, .bold)).foregroundStyle(Color.coralShade) }
                    }
                    Spacer(minLength: 0)
                }
                switch ask {
                case .count(let n, _), .read(let n, _), .build(let n, _): listen(data.numbers.entries[n])
                case .paint(let c, _), .name(let c, _): listen(data.colors[c].recording)
                }
                Button(L("Continuer", "Continue")) { next() }.buttonStyle(.chunky(status == .wrong ? .danger : .green))
            } else if case .build(let n, let tray) = ask {
                Button(L("Vérifier", "Check")) { grade(built.map { tray[$0] } == Basics.parts(n, data.numbers)) }
                    .buttonStyle(.chunky(.green)).disabled(built.isEmpty).opacity(built.isEmpty ? 0.5 : 1)
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 12).frame(maxWidth: .infinity)
        .background((status == .wrong ? Color.coralTint : status == .right ? Color.leafTint : Color.clear).ignoresSafeArea(edges: .bottom))
    }

    private func next() {
        if index + 1 < asks.count {
            index += 1; status = .answering; picked = nil; built = []
        } else {
            let won = Basics.stars(mistakes: mistakes, of: asks.count)
            Basics.keep(won, for: level, key)
            stars = Basics.readStars(key)
            if won>0 { AppStore.shared.leagueEvent("numbers") }
            Sfx.play(won > 0 ? .complete : .whoosh)
            phase = .done
        }
    }

    #if DEBUG
    /// Plays the level by itself, for checking the whole round without a finger: every answer right but the third.
    private func autoplay() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            guard phase == .play, let data else { return }
            if status != .answering { next() } else {
                let miss = index == 2
                switch asks[index] {
                case .count(let n, let options), .read(let n, let options):
                    let right = options.firstIndex(of: n) ?? 0
                    grade(!miss, picked: miss ? (right + 1) % options.count : right)
                case .paint(let c, let options), .name(let c, let options):
                    let right = options.firstIndex(of: c) ?? 0
                    grade(!miss, picked: miss ? (right + 1) % options.count : right)
                case .build(let n, let tray):
                    var left = Array(tray.enumerated())
                    built = Basics.parts(n, data.numbers).compactMap { part in left.firstIndex { $0.element == part }.map { left.remove(at: $0).offset } }
                    if miss { built.reverse() }
                    grade(built.map { tray[$0] } == Basics.parts(n, data.numbers))
                }
            }
            autoplay()
        }
    }
    #endif

    // MARK: the end of a level

    private var done: some View {
        let won = Basics.stars(mistakes: mistakes, of: max(1, asks.count))
        let following = Basics.levels.firstIndex(of: level).flatMap { $0 + 1 < Basics.levels.count && !level.colours && !Basics.levels[$0 + 1].colours ? Basics.levels[$0 + 1] : nil }
        return VStack(spacing: 16) {
            Spacer()
            ZStack {
                SunRays().frame(width: 280, height: 280).opacity(won > 0 ? 0.55 : 0)
                FriendView(clip: won > 0 ? .elephantCompleted : .bonoboTryAgain, size: 170)
            }
            .frame(height: 190)
            HStack(spacing: 6) { ForEach(0..<3, id: \.self) { Art(name: "star", size: 46).opacity($0 < won ? 1 : 0.22).saturation($0 < won ? 1 : 0) } }
            Text(won > 0 ? "Malamu mingi !" : L("Encore un essai ?", "One more try?")).font(.display(32)).foregroundStyle(Color.ink)
            Text(L("\(asks.count - mistakes) bonnes réponses sur \(asks.count)", "\(asks.count - mistakes) right out of \(asks.count)")).font(.text(17, .bold)).foregroundStyle(Color.ink2)
            KubaBand(color: .cocoa, background: .sand, height: 12).padding(.horizontal, 20)
            Spacer()
            VStack(spacing: 10) {
                if won > 0, let following {
                    Button(L("Niveau suivant", "Next level")) { level = following; phase = .learn }.buttonStyle(.chunky(.green))
                    Button(L("Rejouer", "Play again")) { start() }.buttonStyle(.chunky(.outline))
                } else {
                    Button(L("Rejouer", "Play again")) { start() }.buttonStyle(.chunky(.green))
                }
                Button(L("Tous les niveaux", "All levels")) { phase = .hub }.font(.text(16, .heavy)).foregroundStyle(Color.sky).frame(minHeight: 44)
            }
            .padding(.horizontal, 20).padding(.bottom, 14)
        }
        .readable(560)
    }
}

/// Lays its children out left to right, wrapping onto new lines.
struct FlowRow: Layout {
    var spacing: CGFloat = 8

    private func rows(_ subviews: Subviews, width: CGFloat) -> [(y: CGFloat, items: [(Int, CGFloat, CGSize)])] {
        var out: [(y: CGFloat, items: [(Int, CGFloat, CGSize)])] = [], x: CGFloat = 0, y: CGFloat = 0, tall: CGFloat = 0
        var line: [(Int, CGFloat, CGSize)] = []
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { out.append((y, line)); line = []; x = 0; y += tall + spacing; tall = 0 }
            line.append((i, x, size)); x += size.width + spacing; tall = max(tall, size.height)
        }
        if !line.isEmpty { out.append((y, line)) }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320, laid = rows(subviews, width: width)
        let height = laid.last.map { $0.y + ($0.items.map(\.2.height).max() ?? 0) } ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in rows(subviews, width: bounds.width) {
            for (i, x, size) in row.items { subviews[i].place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + row.y), proposal: ProposedViewSize(size)) }
        }
    }
}
