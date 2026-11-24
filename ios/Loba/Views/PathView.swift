import SwiftUI

struct TabsView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.horizontalSizeClass) private var width
    /// An iPad gets Loba's own icons in a rail down the left side; a phone keeps the bar at the bottom.
    private var rail: Bool { width == .regular }
    @State private var tab: Int = {
        #if DEBUG
        ["practice": 1, "quests": 2, "shop": 3, "profile": 4][DebugLaunch.screen ?? ""] ?? 0
        #else
        0
        #endif
    }()

    var body: some View {
        let claimable = Rules.dailyQuests(store.state, store.today).filter { $0.done && !store.state.daily.claimed.contains($0.id.rawValue) }.count
        HStack(spacing: 0) {
            if rail {
                VStack(spacing: 6) {
                    railItem("navLearn", L("Apprendre", "Learn"), 0)
                    railItem("dumbbell", L("Pratique", "Practice"), 1)
                    railItem("target", L("Quêtes", "Quests"), 2, badge: claimable)
                    railItem("navShop", L("Boutique", "Shop"), 3)
                    railItem("navProfile", L("Profil", "Profile"), 4)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).padding(.top, 14)
                .background(Color.paper)
                .overlay(alignment: .trailing) { Rectangle().fill(Color.line).frame(width: 2).ignoresSafeArea() }
            }
            TabView(selection: $tab) {
                tabPage(PathView(), "navLearn", L("Apprendre", "Learn"), 0)
                tabPage(PracticeView(), "dumbbell", L("Pratique", "Practice"), 1)
                tabPage(QuestsView(), "target", L("Quêtes", "Quests"), 2).badge(claimable)
                tabPage(ShopView(), "navShop", L("Boutique", "Shop"), 3)
                tabPage(ProfileView(), "navProfile", L("Profil", "Profile"), 4)
            }
        }
        .background(Color.paper.ignoresSafeArea())
        .onAppear { BackgroundMusic.shared.browse(true); Self.dressTabBar() }
        .onDisappear { BackgroundMusic.shared.browse(false) }
        .onChange(of: tab) { Sfx.play(.tap); Haptic.tap() }
    }

    private func tabPage(_ view: some View, _ art: String, _ label: String, _ tag: Int) -> some View {
        VStack(spacing: 0) {
            StatsBar().frame(maxWidth: 760)
            view.frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
        }
        .background(RaffiaGround())
        .toolbar(rail ? .hidden : .automatic, for: .tabBar)
        .tabItem {
            Image(uiImage: Self.icon(art)).renderingMode(.original)
            Text(label)
        }
        .tag(tag)
    }

    private func railItem(_ art: String, _ label: String, _ tag: Int, badge: Int = 0) -> some View {
        let on = tab == tag
        return Button { tab = tag } label: {
            VStack(spacing: 4) {
                Art(name: art, size: 36)
                    .overlay(alignment: .topTrailing) {
                        if badge > 0 {
                            Text("\(badge)").font(.text(12, .heavy)).foregroundStyle(.white).frame(minWidth: 20, minHeight: 20)
                                .background(Circle().fill(Color.coral)).offset(x: 10, y: -6)
                        }
                    }
                Text(label).font(.text(13, .heavy)).foregroundStyle(on ? Color.sky : .muted).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(width: 84).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 16).fill(on ? Color.skyTint : .clear))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(on ? Color.sky.opacity(0.5) : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label).accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
    }

    /// The bar at the bottom is paper too, edged in cocoa, with cocoa labels.
    private static func dressTabBar() {
        let look = UITabBarAppearance()
        look.configureWithOpaqueBackground()
        look.backgroundColor = UIColor(Color.paper)
        look.shadowColor = UIColor(Color.cocoa.opacity(0.35))
        for item in [look.stackedLayoutAppearance, look.inlineLayoutAppearance, look.compactInlineLayoutAppearance] {
            item.selected.titleTextAttributes = [.foregroundColor: UIColor(Color.cocoa)]
            item.normal.titleTextAttributes = [.foregroundColor: UIColor(Color.cocoa.opacity(0.55))]
        }
        UITabBar.appearance().standardAppearance = look
        UITabBar.appearance().scrollEdgeAppearance = look
    }

    /// Tab bars want small fixed-size images; the artwork is drawn at 30 points.
    private static func icon(_ name: String) -> UIImage {
        let size = CGSize(width: 30, height: 30)
        guard let art = UIImage(named: "art-\(name)") else { return UIImage() }
        return UIGraphicsImageRenderer(size: size).image { _ in art.draw(in: CGRect(origin: .zero, size: size)) }.withRenderingMode(.alwaysOriginal)
    }
}

// MARK: - The river path

private let unitColors: [(Color, Color)] = [(.sky, .skyShade), (.leaf, .leafShade), (.plum, .plumShade), (.coral, .coralShade), (Color(hex: "ff8a1f"), Color(hex: "d96c05"))]

struct LessonTarget: Identifiable {
    let unit: Unit
    let index: Int
    var id: String { "\(unit.id)-\(index)" }
}

struct PathView: View {
    @Environment(AppStore.self) private var store
    @State private var picked: LessonTarget?
    @State private var playing: LessonTarget?
    @State private var guide: Unit?
    @State private var noHearts = false

    var body: some View {
        let units = store.units, s = store.state, current = Rules.currentUnitIndex(s, units)
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    TodayCard()
                    ForEach(Array(units.enumerated()), id: \.element.id) { i, unit in
                        UnitSection(unit: unit, number: i + 1, colors: unitColors[i % unitColors.count], unlocked: Rules.unitUnlocked(s, units, i),
                                    isCurrent: i == current, flip: !i.isMultiple(of: 2), guide: $guide) { index in
                            picked = LessonTarget(unit: unit, index: index)
                        }
                        .id(unit.id)
                    }
                    KubaBand().padding(.top, 8)
                    Text(L("D’autres unités arrivent bientôt.", "More units are on their way.")).font(.text(15)).foregroundStyle(Color.muted).padding(24)
                }
            }
            .onAppear { if current > 0, current < units.count { proxy.scrollTo(units[current].id, anchor: .top) } }
        }
        .background { HomeRiverBackground() }
        .sheet(item: $picked) { target in
            StartSheet(target: target) {
                picked = nil
                if store.state.hearts > 0 { playing = target } else { noHearts = true }
            }
            .presentationDetents([.height(250)])
        }
        .sheet(item: $guide) { unit in GuideSheet(unit: unit).presentationDetents([.medium, .large]) }
        .fullScreenCover(item: $playing) { LessonView(mode: .lesson($0.unit, $0.index)) }
        .alert(L("Plus de cœurs", "Out of hearts"), isPresented: $noHearts) {
            if Rules.canBuy(store.state, .refill, Game.now()) {
                Button(L("Recharger (50 gemmes)", "Refill (50 gems)")) { store.buy(.refill); Sfx.play(.heart) }
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text(L("Un cœur revient toutes les 30 minutes. La pratique, elle, n’en coûte jamais.", "A heart comes back every 30 minutes. Practice never costs any."))
        }
    }
}

private struct UnitSection: View {
    @Environment(AppStore.self) private var store
    let unit: Unit
    let number: Int
    let colors: (Color, Color)
    let unlocked: Bool
    let isCurrent: Bool
    let flip: Bool
    @Binding var guide: Unit?
    let pick: (Int) -> Void

    private let spacing: CGFloat = 104
    private let top: CGFloat = 104
    private func x(_ i: Int) -> CGFloat { CGFloat(sin(Double(i) * 1.05 + 0.4)) * 62 * (flip ? -1 : 1) }
    private func point(_ i: Int, _ width: CGFloat) -> CGPoint { CGPoint(x: width / 2 + x(i), y: top + CGFloat(i) * spacing) }

    var body: some View {
        let done = Rules.unitProgress(store.state, unit), ui = store.state.ui
        VStack(spacing: 0) {
            let name = unit.name(ui)
            let split = name.range(of: " — ") ?? name.range(of: "! ")
            let title = split.map { String(name[..<$0.lowerBound]) + (name[$0] == "! " ? "!" : "") } ?? name
            let subtitle = split.map { String(name[$0.upperBound...]) } ?? ""
            let forest = unlocked ? Color(hex: "10432C") : Color.muted
            let outline = unlocked ? Color(hex: "482C1A") : Color.lineShade
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(L("Unité", "Unit")) \(number) · \(unit.words.count) \(L("mots", "words"))".uppercased())
                        .font(.text(12, .heavy)).tracking(1).foregroundStyle(forest)
                    Text(title).font(.display(23)).foregroundStyle(forest)
                    if !subtitle.isEmpty {
                        Text(subtitle).font(.text(16, .bold)).foregroundStyle(outline)
                    }
                    if unlocked {
                        HStack(spacing: 0) {
                            ForEach(0..<lessonsPerUnit, id: \.self) { index in
                                if index > 0 {
                                    Rectangle().fill(index < done ? Color.sun : Color.line).frame(width: 14, height: 2)
                                }
                                Circle().fill(index < done ? Color.sun : Color.line).frame(width: 9, height: 9)
                            }
                        }
                        .padding(.top, 3)
                        .accessibilityElement(children: .ignore).accessibilityLabel("\(done)/\(lessonsPerUnit)")
                    }
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 8) {
                    HStack(spacing: 2) {
                        ForEach(0..<5) { i in
                            Image(systemName: "diamond").font(.system(size: 9, weight: .heavy))
                                .foregroundStyle(i.isMultiple(of: 2) ? forest : Color.sun)
                        }
                    }.accessibilityHidden(true)
                    if !unit.tip.isEmpty {
                        Button { Sfx.play(.tap); guide = unit } label: {
                            Label(L("Guide", "Guide"), systemImage: "book")
                                .font(.text(15, .heavy)).foregroundStyle(forest)
                                .padding(.horizontal, 13).frame(minHeight: 44)
                                .background(RoundedRectangle(cornerRadius: 15).fill(unlocked ? Color(hex: "FFDA78") : Color.line))
                        }.buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(hex: "FFF9EF")))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(outline, lineWidth: 1.5))
            .background(RoundedRectangle(cornerRadius: 16).fill(outline).offset(y: 3))
            .padding(.horizontal, 16).padding(.top, 18).zIndex(1)

            GeometryReader { geo in
                let width = geo.size.width
                ZStack {
                    riverbed(width)
                    ForEach(0..<lessonsPerUnit, id: \.self) { i in
                        let state: NodeView.State = !unlocked ? .locked : i < done ? .done : i == done ? .current : .locked
                        NodeView(state: state, index: i, colors: colors) { pick(i) }.position(point(i, width))
                    }
                    ChestView(unit: unit).position(point(lessonsPerUnit, width))
                    if isCurrent {
                        // Kapi waits on the bank beside the stone the learner is on, facing it. Nobody else is on the path.
                        let kapiLeft = x(min(done, lessonsPerUnit - 1)) > 0
                        OkapiView(mood: .idle, size: 100).scaleEffect(x: kapiLeft ? 1 : -1)
                            .position(x: kapiLeft ? 66 : width - 66, y: point(min(done, lessonsPerUnit - 1), width).y + 6)
                    } else if unlocked {
                        Text(unit.icon).font(.system(size: 42)).opacity(0.7).position(x: x(1) > 0 ? 64 : width - 64, y: point(1, width).y + 20)
                    }
                }
            }
            .frame(height: top + CGFloat(lessonsPerUnit) * spacing + 70)
        }
    }

    /// The Congo river, running under the lesson stones.
    private func riverbed(_ width: CGFloat) -> some View {
        var path = Path()
        let pts = [CGPoint(x: width / 2 + x(0) * 0.4, y: -30)] + (0...lessonsPerUnit).map { point($0, width) } + [CGPoint(x: width / 2, y: top + CGFloat(lessonsPerUnit) * spacing + 110)]
        path.move(to: pts[0])
        for i in 1..<pts.count {
            let a = pts[i - 1], b = pts[i], midY = (a.y + b.y) / 2
            path.addCurve(to: b, control1: CGPoint(x: a.x, y: midY), control2: CGPoint(x: b.x, y: midY))
        }
        return ZStack {
            path.stroke(Color.sand.opacity(0.7), style: StrokeStyle(lineWidth: 76, lineCap: .butt, lineJoin: .round))
            path.stroke(unlocked ? Color(hex: "dceefb") : Color(hex: "ecebf0"), style: StrokeStyle(lineWidth: 64, lineCap: .butt, lineJoin: .round))
            // The current: one line of dashes drifting downstream. More than that made the page restless.
            TimelineView(ambient(paused: !unlocked)) { timeline in
                Canvas { ctx, _ in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    ctx.stroke(path, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [10, 34], dashPhase: -t * 20))
                }
            }
            .allowsHitTesting(false)
        }
    }
}

private struct NodeView: View {
    enum State { case done, current, locked }
    let state: State
    let index: Int
    let colors: (Color, Color)
    let action: () -> Void
    @SwiftUI.State private var pulse = false

    var body: some View {
        let face: Color = state == .locked ? .line : state == .done ? .sun : colors.0
        let edge: Color = state == .locked ? .lineShade : state == .done ? .sunShade : colors.1
        Button(action: { Sfx.play(.tap); Haptic.tap(); action() }) {
            ZStack {
                if state == .current {
                    // Ripples spreading from the stone the learner is on.
                    ForEach(0..<2, id: \.self) { i in
                        Ellipse().stroke(colors.0.opacity(pulse ? 0 : 0.55), lineWidth: 4)
                            .frame(width: 78, height: 70).scaleEffect(pulse ? 1.75 : 1).offset(y: 4)
                            .animation(.easeOut(duration: 1.8).repeatForever(autoreverses: false).delay(Double(i) * 0.9), value: pulse)
                    }
                }
                Ellipse().fill(edge).frame(width: 78, height: 70).offset(y: 8)
                Ellipse().fill(face).frame(width: 78, height: 70)
                Ellipse().fill(.white.opacity(0.28)).frame(width: 30, height: 16).offset(x: -12, y: -18)
                Image(systemName: state == .locked ? "lock.fill" : state == .done ? "checkmark" : ["star.fill", "book.fill", "speaker.wave.2.fill", "dumbbell.fill"][index % 4])
                    .font(.system(size: 26, weight: .heavy)).foregroundStyle(state == .locked ? Color.muted : .white)
            }
        }
        .buttonStyle(NodePress())
        .disabled(state == .locked)
        .overlay(alignment: .top) {
            if state == .current {
                Text(L("Commencer", "Start")).font(.text(13, .heavy)).textCase(.uppercase).foregroundStyle(colors.0)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 11).fill(.white).shadow(color: .black.opacity(0.12), radius: 0, y: 3))
                    .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(Color.line, lineWidth: 2))
                    .fixedSize().offset(y: pulse ? -44 : -38).allowsHitTesting(false)
            }
        }
        .onAppear { if state == .current { withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true } } }
    }
}

private struct NodePress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.offset(y: configuration.isPressed ? 5 : 0).animation(.spring(duration: 0.12), value: configuration.isPressed)
    }
}

private struct ChestView: View {
    @Environment(AppStore.self) private var store
    let unit: Unit
    @State private var burst = false

    var body: some View {
        let ready = Rules.unitDone(store.state, unit), opened = store.state.chests.contains(unit.id)
        Button {
            store.openChest(unit)
            Sfx.play(.chest); Haptic.success()
            burst = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { burst = false }
        } label: {
            GoldenChest(open: opened, animateOpening: burst, size: 78, locked: !opened && !ready)
                .rotationEffect(.degrees(ready && !opened ? 4 : 0))
                .animation(ready && !opened ? .easeInOut(duration: 0.5).repeatForever(autoreverses: true) : .default, value: ready)
        }
        .buttonStyle(NodePress())
        .accessibilityLabel(L("Coffre au trésor", "Treasure chest"))
        .disabled(!ready || opened)
        .overlay(alignment: .top) {
            if burst {
                Label("+\(Game.chestReward)", systemImage: "diamond.fill").font(.text(18, .heavy)).foregroundStyle(Color.sky)
                    .padding(8).background(Capsule().fill(.white).shadow(radius: 4, y: 2)).fixedSize().offset(y: -44)
                    .transition(.scale.combined(with: .move(edge: .bottom)).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.5), value: burst)
    }
}

private struct StartSheet: View {
    @Environment(AppStore.self) private var store
    let target: LessonTarget
    let start: () -> Void

    var body: some View {
        let replay = target.index < Rules.unitProgress(store.state, target.unit)
        VStack(alignment: .leading, spacing: 10) {
            Text(target.unit.name(store.state.ui)).font(.display(24)).foregroundStyle(Color.ink)
            Text("\(L("Leçon", "Lesson")) \(target.index + 1) \(L("sur", "of")) \(lessonsPerUnit) · " + [L("Découvre les premiers mots", "Meet the first words"), L("Découvre la suite", "Meet the rest"), L("Mélange et premières phrases", "Mix and first sentences"), L("Écris et construis", "Type and build")][target.index % 4])
                .font(.text(16)).foregroundStyle(Color.ink2)
            Spacer(minLength: 4)
            Button(replay ? L("Refaire · +10 XP", "Replay · +10 XP") : L("Commencer · +10 XP", "Start · +10 XP"), action: start).buttonStyle(.chunky(.green))
        }
        .padding(24)
    }
}

private struct GuideSheet: View {
    @Environment(AppStore.self) private var store
    let unit: Unit
    @State private var playing: Int?
    @State private var heard = Set<Int>()
    private let forest = Color(hex: "0d4128")
    private let outline = Color(hex: "422519")
    private var total: Int { unit.words.filter { $0.audio != nil }.count }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 14) {
                    HStack {
                        Image(decorative: "guide-dj").resizable().scaledToFit().frame(width: 116)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(unit.name(store.state.ui)).font(.display(29))
                            Text(L("Touche une case pour écouter.", "Tap a pad to hear the word.")).font(.text(15, .bold))
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.foregroundStyle(forest)
                    HStack {
                        if total > 0 && total <= 12 {
                            ForEach(0..<total, id: \.self) { i in
                                Circle().fill(i < heard.count ? Color.coral : Color.paper).frame(width: 8, height: 8)
                            }
                        }
                        Spacer()
                        Text(L("\(heard.count) sur \(total) écoutés", "\(heard.count) of \(total) heard"))
                            .font(.text(15, .heavy)).foregroundStyle(.white)
                    }.padding(12).background(forest, in: Capsule())
                }.padding(16).padding(.top, 8).background(Color(hex: "ffc324"))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 14) {
                    ForEach(unit.words.indices, id: \.self) { i in pad(i) }
                }.padding(.horizontal, 14)
                KubaBand(color: forest, background: .sand, height: 10)
                if !unit.tip.isEmpty { Text(unit.tip).font(.text(15)).foregroundStyle(Color.cocoa).padding(.horizontal) }
            }.padding(.bottom, 18)
        }.background(Color.paper).presentationDragIndicator(.visible)
        .onDisappear { Voice.stop() }
    }

    private func pad(_ i: Int) -> some View {
        let word = unit.words[i], active = playing == i
        let shape = RoundedRectangle(cornerRadius: 18)
        return Button {
            Voice.stop()
            playing = i
            Voice.say(word) { completed in
                playing = nil
                if completed && heard.insert(i).inserted && heard.count == total { Sfx.play(.drum) }
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Spacer()
                    Image(systemName: active ? "waveform" : heard.contains(i) ? "checkmark.circle.fill" : word.audio == nil ? "speaker.slash" : "speaker.wave.2.fill")
                }
                Text(word.term).font(.display(22))
                Text(word.meaning(store.state.ui)).font(.text(15))
            }.padding(12).frame(maxWidth: .infinity, minHeight: 108, alignment: .leading)
            .foregroundStyle(active ? .white : forest)
            .background(active ? Color(hex: "087555") : Color.paper, in: shape)
            .overlay(shape.strokeBorder(outline, lineWidth: 2))
            .background(shape.fill(outline).offset(y: active ? 1 : 4))
            .offset(y: active ? 3 : 0)
        }.buttonStyle(.plain).disabled(word.audio == nil)
    }
}

/// Today at a glance: the daily goal filling up, and the week's streak.
private struct TodayCard: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let s = store.state, xp = s.daily.day == store.today ? s.daily.xp : 0, done = xp >= s.goal
        // One quiet row: the goal on the left, the week on the right. The river below is the picture on this page.
        HStack(spacing: 12) {
            GoalRing(value: Double(xp) / Double(max(1, s.goal)), size: 46, track: .line)
            VStack(alignment: .leading, spacing: 1) {
                Text(done ? L("Objectif atteint !", "Goal reached!") : L("Objectif du jour", "Today’s goal")).font(.display(17)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8)
                Text("\(min(xp, s.goal)) / \(s.goal) XP").font(.text(14, .bold)).foregroundStyle(Color.muted).contentTransition(.numericText())
            }
            Spacer(minLength: 8)
            WeekDots()
        }
        .padding(.horizontal, 14).padding(.vertical, 12).card()
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 2)
    }
}

/// The last seven days as small dots: filled on the days with a lesson, ringed for today.
private struct WeekDots: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let calendar = Calendar.current, today = Date()
        let active = (0..<7).filter { store.state.activeDays.contains(Game.dayKey(calendar.date(byAdding: .day, value: -$0, to: today)!)) }.count
        HStack(spacing: 7) {
            ForEach((0..<7).reversed(), id: \.self) { back in
                let day = calendar.date(byAdding: .day, value: -back, to: today)!
                let lit = store.state.activeDays.contains(Game.dayKey(day))
                VStack(spacing: 5) {
                    Text(day.formatted(.dateTime.weekday(.narrow).locale(Locale(identifier: store.state.ui.rawValue)))).font(.text(11, .heavy)).foregroundStyle(back == 0 ? Color.sunShade : .muted)
                    Circle().fill(lit ? Color.sun : Color.line).frame(width: 12, height: 12)
                        .overlay(Circle().strokeBorder(back == 0 && !lit ? Color.sun : .clear, lineWidth: 2))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("\(active) jours actifs sur 7", "\(active) active days out of 7"))
    }
}

/// What grows along the river: a few pale bushes and a palm now and then, faint enough to stay behind the stones.
/// Kept clear of the water.
private struct Riverbanks: View {
    let seed: Int
    let flip: Bool
    let alive: Bool
    /// How far the river swings from the middle at each stone.
    let river: (Int) -> CGFloat
    let top: CGFloat
    let spacing: CGFloat

    private func chance(_ i: Int) -> CGFloat {
        let v = sin(Double(i + seed * 37) * 12.9898) * 43758.5453
        return CGFloat(v - floor(v))
    }

    var body: some View {
        Canvas { ctx, size in
            let bush = alive ? Color.leaf : Color(hex: "cfcad8"), dark = alive ? Color.leafShade : Color(hex: "b9b3c6")
            var n = 0
            var y: CGFloat = 26
            while y < size.height - 20 {
                // where the river is at this height, between two stones
                let step = (y - top) / spacing, a = Int(floor(step)), f = step - CGFloat(a)
                let centre = size.width / 2 + river(a) * (1 - f) + river(a + 1) * f
                for side in [-1.0, 1.0] {
                    n += 1
                    guard chance(n) > 0.6 else { continue }
                    let room = side < 0 ? centre - 62 : size.width - centre - 62
                    guard room > 34 else { continue }
                    let x = side < 0 ? 8 + chance(n + 3) * (room - 30) : size.width - 8 - chance(n + 3) * (room - 30)
                    let r = 13 + chance(n + 5) * 12
                    var c = ctx
                    c.opacity = alive ? 0.26 : 0.4
                    if chance(n + 9) > 0.78 {
                        // a palm
                        var stem = Path()
                        stem.move(to: CGPoint(x: x, y: y + 14)); stem.addQuadCurve(to: CGPoint(x: x + 5, y: y - 26), control: CGPoint(x: x - 5, y: y - 4))
                        c.stroke(stem, with: .color(alive ? Color(hex: "7a4a2a") : dark), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        for degrees in [-165.0, -130, -95, -60, -25] {
                            let t = degrees * .pi / 180, tip = CGPoint(x: x + 5 + cos(t) * 26, y: y - 26 + sin(t) * 15 + 9)
                            var leaf = Path()
                            leaf.move(to: CGPoint(x: x + 5, y: y - 26))
                            leaf.addQuadCurve(to: tip, control: CGPoint(x: x + 5 + cos(t) * 16, y: y - 26 + sin(t) * 22 - 4))
                            c.stroke(leaf, with: .color(dark), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        }
                    } else {
                        c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.7, width: r * 2, height: r * 1.4)), with: .color(bush))
                        c.fill(Path(ellipseIn: CGRect(x: x - r * 0.2, y: y - r * 1.05, width: r * 1.5, height: r * 1.3)), with: .color(dark))
                        c.fill(Path(ellipseIn: CGRect(x: x - r * 1.2, y: y - r * 0.3, width: r * 1.3, height: r)), with: .color(dark))
                    }
                }
                y += 46
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct HomeRiverBackground: View {
    var body: some View {
        GeometryReader { geo in
            Image(decorative: "home-river").resizable().scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
