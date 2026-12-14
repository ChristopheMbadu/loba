import SwiftUI

// MARK: - Practice

struct PracticeView: View {
    @Environment(AppStore.self) private var store
    @State private var mode: LessonBuilder.PracticeMode?
    @State private var heritage = false
    @State private var mandombe = false
    @State private var gemQuest: GemQuestSession?
    @State private var runner = false
    @State private var river = false
    @State private var wires = false
    @State private var puzzle = false
    @State private var guessing = false
    @State private var phrasebook = false
    @State private var map = false
    @State private var basics = false
    @State private var speaking = false
    // Generative conversations stay in private debug builds. Saved stories
    // and server availability cannot enable the pilot in a store build.
    private var showLive: Bool {
        #if DEBUG
        return store.learner?.email != nil
        #else
        return false
        #endif
    }
    @State private var books = false
    @State private var radio: RadioLaunch?
    @State private var beats = false
    @State private var shelf: PracticeShelf = .games

    var body: some View {
        let s = store.state, pool = Rules.unlockedWords(s, store.units)
        let due = Rules.reviewWords(s, s.lang, pool, Game.now()).count
        let seen = s.words.keys.contains { $0.hasPrefix("\(s.lang):") }
        let listen = s.voice && pool.filter { $0.audio != nil }.count >= 4
        let mix = store.todaysMix()
        let scores = PuzzleScores.all
        let menu = PracticeMenu(
            lingala: s.lang == "ln", live: showLive && store.signedIn, mix: mix,
            seen: seen, voice: s.voice, canListen: listen, due: due,
            saved: Notebook.read(Notebook.key(store)).count,
            huntStars: store.units.reduce(0) { $0 + (scores[$1.id] ?? 0) },
            numberStars: Basics.readStars(Basics.key(store)).values.reduce(0,+),
            mapStars: MapProgress.stars.values.reduce(0,+))
        ScrollView {
            PracticeRoom(menu:menu, shelf:$shelf) { activity in
                switch activity {
                case .beats: beats = true
                case .radio:
                    if let mix { radio = RadioLaunch(mix:mix, owner:store.radioKey) }
                case .call: speaking = true
                case .books: books = true
                case .heritage: heritage = true
                case .mandombe: mandombe = true
                case .gemQuest: gemQuest = GemQuestSession(store: store)
                case .runner: runner = true
                case .river: river = true
                case .wires: wires = true
                case .hunt: puzzle = true
                case .guess: guessing = true
                case .numbers: basics = true
                case .map: map = true
                case .listen: mode = .listen
                case .review: mode = .review
                case .phrase: phrasebook = true
                }
            }
        }
        .fullScreenCover(item: $mode) { LessonView(mode: .practice($0)) }
        .fullScreenCover(item: $radio) { session in
            KapiRadio(mix: session.mix, key: session.owner)
        }
        .fullScreenCover(isPresented: $heritage) { WordWires(heritage: true) }
        .fullScreenCover(isPresented: $mandombe) { WordWires(mandombe: true) }
        .fullScreenCover(item: $gemQuest) { GemQuestScreen(session: $0) }
        .fullScreenCover(isPresented: $runner) { WordWires(runner: true) }
        .fullScreenCover(isPresented: $river) { WordWires(river: true) }
        .fullScreenCover(isPresented: $wires) { WordWires() }
        .fullScreenCover(isPresented: $beats) { KapiBeats() }
        .fullScreenCover(isPresented: $books) { KidsBooksView() }
        .fullScreenCover(isPresented: $speaking) {
            KapiActivities(email: showLive && store.signedIn ? store.learner?.email : nil)
        }
        .fullScreenCover(isPresented: $basics) { BasicsGame() }
        .fullScreenCover(isPresented: $puzzle) { PuzzleHub() }
        .fullScreenCover(isPresented: $guessing) { GuessWordGame(words: pool.filter(\.guessWord), ui: s.ui, notebook: Notebook.key(store)) }
        .fullScreenCover(isPresented: $phrasebook) { PhrasebookView(key: Notebook.key(store), words: pool.filter(\.guessWord), ui: s.ui) }
        .fullScreenCover(isPresented: $map) { MapGameView() }
    }
}

extension LessonBuilder.PracticeMode: Identifiable { var id: Int { self == .review ? 0 : 1 } }

// MARK: - Quests

struct QuestsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let quests = Rules.dailyQuests(store.state,store.today)
        let done = quests.filter(\.done).count
        let ready = quests.filter { $0.done && !claimed($0) }.reduce(0) { $0 + $1.reward }
        ScrollView {
            VStack(spacing:15) {
                GameHeading(L("Quêtes","Quests"),L("Aujourd’hui","Today"))
                RewardScene(title:L("\(done) sur \(quests.count)","\(done) of \(quests.count)"),
                    detail:ready > 0 ? L("\(ready) gemmes à récupérer","\(ready) gems to claim") :
                        (done == quests.count ? L("À demain !","All done for today!") : L("Quêtes terminées","Quests complete")), art:"cup")
                ForEach(quests) { q in
                    QuestRow(title:title(q), art:art(q.id), value:q.value, goal:q.goal, reward:q.reward, claimed:claimed(q)) {
                        store.claim(q.id)
                        Sfx.play(.coin); Haptic.success()
                    }
                }
            }.padding(.horizontal,18).padding(.vertical,16)
        }
    }
    private func claimed(_ q:Rules.Quest) -> Bool {
        store.state.daily.day == store.today && store.state.daily.claimed.contains(q.id.rawValue)
    }
    private func art(_ id:Rules.QuestId) -> String {
        switch id {case .xp: "bolt"; case .lessons: "book"; case .combo: "flame"; case .perfect: "target"}
    }
    private func title(_ q: Rules.Quest) -> String {
        switch q.id {
        case .xp: L("Gagne \(q.goal) XP", "Earn \(q.goal) XP")
        case .lessons: L("Termine \(q.goal) leçons", "Finish \(q.goal) lessons")
        case .combo: L("\(q.goal) bonnes réponses d’affilée", "\(q.goal) right answers in a row")
        case .perfect: L("Une leçon sans faute", "One flawless lesson")
        }
    }
}

// MARK: - Shop

struct QuestRow:View {
    let title:String
    let art:String
    let value:Int
    let goal:Int
    let reward:Int
    let claimed:Bool
    let collect:()->Void

    var body:some View {
        let done = value >= goal
        HStack(spacing:12) {
            Art(name:art,size:39).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:8) {
                Text(title).font(.display(18)).foregroundStyle(Color.ink).fixedSize(horizontal:false,vertical:true)
                HStack(spacing:8) {
                    Meter(value:Double(value)/Double(max(1,goal)),color:done ? .leaf : .grape,height:10)
                    Text("\(min(value,goal))/\(goal)").font(.text(13,.heavy)).foregroundStyle(Color.ink2).fixedSize()
                }
            }.frame(maxWidth:.infinity,alignment:.leading)
            if claimed {
                Image(systemName:"checkmark.circle.fill").font(.system(size:30))
                    .foregroundStyle(Color(hex:"156849")).frame(minWidth:48)
                    .accessibilityLabel(L("Récupéré","Claimed"))
            } else if done {
                Button(action:collect) { bounty }.buttonStyle(.chunky(.sun,small:true))
                    .accessibilityLabel(L("Récupérer \(reward) gemmes","Claim \(reward) gems"))
            } else {
                bounty.frame(minWidth:48).accessibilityElement(children:.ignore)
                    .accessibilityLabel(L("\(reward) gemmes","\(reward) gems"))
            }
        }
        .padding(14).frame(minHeight:86)
        .gameTile(claimed ? .mint : done ? .gold : .ivory)
        .accessibilityElement(children:.contain)
    }

    private var bounty:some View {
        HStack(spacing:3) {
            Art(name:"gem",size:19)
            Text("+\(reward)").font(.display(16)).foregroundStyle(Color.ink)
        }.fixedSize()
    }
}

struct ShopView: View {
    @Environment(AppStore.self) private var store
    var body:some View {
        let s = store.state
        let now = Game.now()
        let full = Rules.syncHearts(s,now).hearts >= Game.maxHearts
        let active = now < s.doubleXpUntil
        ScrollView {
            VStack(alignment:.leading,spacing:15) {
                GameHeading(L("Boutique","Shop"))
                RewardScene(title:L("\(s.gems) gemmes","\(s.gems) gems"),
                            detail:L("Gagne des gemmes avec les quêtes.","Earn gems from quests."),art:"purse")
                ForEach(Rules.ShopItem.allCases,id:\.self) { item in
                    let available = Rules.canBuy(s,item,now)
                    let detail = switch item {
                    case .refill: full ? L("Tous tes cœurs sont pleins.","Your hearts are full.") : L("Retrouve tes \(Game.maxHearts) cœurs.","Restore all \(Game.maxHearts) hearts.")
                    case .freeze: L("Un jour manqué sans perdre ta série. \(s.freezes)/\(Game.maxFreezes) en réserve.","Skip a day and keep your streak. \(s.freezes)/\(Game.maxFreezes) saved.")
                    case .doubleXp: active ? L("Bonus en cours !","Boost active!") : L("Deux fois plus d’XP pendant 15 min.","Earn twice the XP for 15 min.")
                    }
                    let title = switch item {
                    case .refill: L("Recharge de cœurs","Heart refill")
                    case .freeze: L("Gel de série","Streak freeze")
                    case .doubleXp: L("Double XP","Double XP")
                    }
                    StoreTile(title:title,detail:detail,
                        art:item == .refill ? "refill" : item == .freeze ? "ice" : "boost",
                        tone:item == .refill ? .peach : item == .freeze ? .blue : .gold,
                        price:item.price, enabled:available, shortfall:max(0,item.price-s.gems)) {
                            store.buy(item)
                            Sfx.play(item == .refill ? .heart : .coin); Haptic.success()
                        }
                }
            }.padding(.horizontal,18).padding(.vertical,16)
        }
    }
}

struct StoreTile:View {
    let title:String
    let detail:String
    let art:String
    let tone:TileTone
    let price:Int
    let enabled:Bool
    let shortfall:Int
    let buy:()->Void
    private var info:some View {
        VStack(alignment:.leading,spacing:4) {
            Text(title).font(.display(20)).foregroundStyle(Color.ink)
            Text(detail).font(.text(14,.bold)).foregroundStyle(Color.ink2)
            if shortfall > 0 {
                Text(L("Il manque \(shortfall) gemmes","\(shortfall) more gems needed")).font(.text(13,.heavy)).foregroundStyle(Color.grape)
            }
        }.fixedSize(horizontal:false,vertical:true).frame(maxWidth:.infinity,alignment:.leading)
    }

    private var priceButton:some View {
        Button(action:buy) {
            HStack(spacing:4) {
                Art(name:"gem",size:20)
                Text("\(price)").font(.display(17))
            }.fixedSize()
        }.buttonStyle(.chunky(.outline,small:true)).disabled(!enabled)
            .accessibilityLabel(L("Acheter \(title) pour \(price) gemmes","Buy \(title) for \(price) gems"))
    }

    var body:some View {
        ViewThatFits(in:.horizontal) {
            HStack(spacing:5) {
                GameArt(art).frame(width:80)
                info
                priceButton
            }.frame(minWidth:314,idealWidth:314,maxWidth:.infinity)
            HStack(spacing:10) {
                VStack(spacing:6) {
                    GameArt(art).frame(width:80)
                    priceButton
                }
                info
            }.padding(.leading,6)

        }
        .padding(.leading,4).padding(.trailing,12).padding(.vertical,15)
        .frame(minHeight:110)
        .gameTile(tone)
    }
}

// MARK: - Profile

struct ProfileView: View {
    @Environment(AppStore.self) private var store
    @State private var page = 0
    @State private var widgetGuide = false
    @State private var reminder = Reminder.isOn
    @State private var editing = false
    @State private var auth: AuthView.Mode?
    @State private var confirmErase = false
    @State private var confirmSignOut = false
    @State private var confirmDelete = false
    @State private var deleting = false
    @State private var needsGoogleSignIn = false
    @State private var password = ""
    @State private var accountError = ""

    var body: some View {
        let s = store.state, ui = s.ui
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                GameHeading(L("Profil","Profile"))
                Button { editing = true } label: {
                    GameScene {
                        HStack(spacing:14) {
                            Group {
                                if s.avatar == "🦜" { Art(name:"navProfile",size:62) }
                                else { Text(s.avatar).font(.system(size:43)) }
                            }.frame(width:78,height:78).background(Color.creamInk,in:Circle())
                                .overlay(Circle().strokeBorder(Color.mango,lineWidth:3)).accessibilityHidden(true)
                            VStack(alignment:.leading,spacing:6) {
                                Text(s.name.isEmpty ? (store.learner?.name ?? L("Apprenant","Learner")) : s.name)
                                    .font(.display(26)).foregroundStyle(Color.creamInk).multilineTextAlignment(.leading)
                                Label(L("Modifier le profil","Edit profile"),systemImage:"pencil")
                                    .font(.text(15,.heavy)).foregroundStyle(Color.mango)
                            }.frame(maxWidth:.infinity,alignment:.leading)
                        }.padding(18)
                    }
                }.buttonStyle(PracticePress())
                GameSwitch(names:[L("Progrès","Progress"),L("Réglages","Settings")],index:$page)
                if page == 0 {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                        stat("flame", "\(Rules.visibleStreak(s, store.today))", L("Jours de série", "Day streak"))
                        stat("bolt", "\(s.xp)", "XP")
                        stat("word", "\(Rules.wordsLearned(s, s.lang))", L("Mots appris", "Words learned"))
                        stat("trophy", "\(s.bestStreak)", L("Meilleure série", "Best streak"))
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("Cette semaine", "This week")).font(.display(22)).foregroundStyle(Color.ink)
                        WeekStrip().padding(.vertical, 12).padding(.horizontal, 6).card()
                    }

                } else {
                    section("Congolingo") { UpdateSettings() }
                    section(L("Apprentissage","Learning")) {
                        Button { widgetGuide = true } label: {
                            Label(L("Ajouter le widget Kapi à l’écran d’accueil", "Add the Kapi Home Screen widget"), systemImage: "square.grid.2x2")
                        }.buttonStyle(.chunky(.outline))
                        .sheet(isPresented: $widgetGuide) {
                            KapiDialogSheet(title: L("Kapi sur ton écran d’accueil", "Kapi on your Home Screen")) {
                                Text(L("1. Maintiens le doigt sur une zone vide de l’écran d’accueil.", "1. Touch and hold an empty spot on your Home Screen."))
                                Text(L("2. Touche Modifier, puis Ajouter un widget (ou +).", "2. Tap Edit, then Add Widget (or +)."))
                                Text(L("3. Recherche CongoLingo, choisis une taille pour Kapi, puis touche Ajouter le widget.", "3. Search for CongoLingo, choose a size for Kapi, then tap Add Widget."))
                                Button(L("Compris", "Got it")) { widgetGuide = false }.buttonStyle(.chunky(.green))
                            }
                        }
                        row(L("J’apprends", "I’m learning")) {
                            Picker("", selection: Binding(get: { s.lang }, set: { store.setLang($0) })) {
                                ForEach(store.catalog.languages) { Text($0.name(ui).capitalized).tag($0.code) }
                            }
                            .tint(.grape)
                        }
                        row(L("Langue de l’interface", "Interface language")) { UiSwitch() }
                        row(L("Objectif du jour", "Daily goal")) {
                            Picker("", selection: Binding(get: { s.goal }, set: { store.setGoal($0) })) {
                                ForEach(Game.goals, id: \.self) { Text("\($0) XP").tag($0) }
                            }
                            .tint(.grape)
                        }
                        toggle(L("Rappel du soir (19 h)", "Evening reminder (7 pm)"), reminder) { Task { reminder = await Reminder.set(!reminder) } }
                    }
                    section(L("Audio","Audio")) {
                        toggle(L("Couper tous les sons", "Mute all audio"), BackgroundMusic.shared.mutedAll) { BackgroundMusic.shared.toggleMute() }
                        VStack(alignment:.leading,spacing:10) {
                            Text(L("Ambiance musicale", "Music style")).font(.text(16,.bold)).foregroundStyle(Color.ink)
                            Picker(L("Ambiance musicale", "Music style"), selection:Binding(get:{BackgroundMusic.shared.style},set:{BackgroundMusic.shared.setStyle($0)})) {
                                Text(L("Rumba", "Rumba")).tag("groove")
                                Text(L("Instrumentales", "Game instrumentals")).tag("instrumental")
                            }.pickerStyle(.segmented)
                            Text(L("Rumba congolaise ou mélodies de jeu sans paroles. Le mode silencieux garde ton choix.", "Congolese rumba or game tunes without vocals. Muting keeps your choice.")).font(.text(12)).foregroundStyle(Color.muted)
                        }.padding(.vertical,12)
                        toggle(L("Ambiance sonore", "Background audio"), BackgroundMusic.shared.enabled) { BackgroundMusic.shared.toggle() }
                        toggle(L("Effets sonores", "Sound effects"), s.sound) { store.toggleSound() }
                        toggle(L("Enregistrements audio", "Audio recordings"), s.voice) { store.toggleVoice() }
                    }

                    section(L("Compte", "Account")) {
                        if let learner = store.learner {
                            row(learner.name, sub: learner.email) { Button(L("Déconnexion", "Sign out")) { confirmSignOut = true }.buttonStyle(.chunky(.outline, small: true)) }
                        } else {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(L("Ta progression est gardée sur ce téléphone. Crée un compte pour la retrouver partout.", "Your progress is kept on this phone. Create an account to find it everywhere."))
                                    .font(.text(15)).foregroundStyle(Color.ink2)
                                Button(L("Créer un compte", "Create an account")) { auth = .signup }.buttonStyle(.chunky(.green))
                                Button(L("J’ai déjà un compte", "I already have an account")) { auth = .login }.buttonStyle(.chunky(.outline))
                            }
                            .padding(.vertical, 12)
                        }
                    }

                    Link(L("Politique de confidentialité", "Privacy policy"), destination: API.url("/privacy.html")).font(.text(15, .bold))
                    Button(L("Effacer ma progression", "Erase my progress")) { confirmErase = true }.font(.text(14, .heavy)).foregroundStyle(Color.coralShade).frame(minHeight:44)
                    if store.signedIn {
                        Button(L("Supprimer mon compte", "Delete my account")) { password = ""; accountError = ""; needsGoogleSignIn = false; confirmDelete = true }.font(.text(14, .heavy)).foregroundStyle(Color.coralShade).frame(minHeight:44)
                    }
                }
            }
            .padding(.horizontal,18).padding(.vertical,16)
        }
        .disabled(deleting)
        .sheet(isPresented: $editing) { EditProfile().presentationDetents([.medium, .large]) }
        .sheet(item: $auth) { AuthView(mode: $0) }
        .alert(L("Effacer ta progression ?", "Erase your progress?"), isPresented: $confirmErase) {
            Button(L("Tout effacer", "Erase everything"), role: .destructive) { store.eraseProgress() }
            Button(L("Annuler", "Cancel"), role: .cancel) {}
        } message: { Text(L("XP, série, mots appris : tout repart de zéro.", "XP, streak, words learned: everything starts over.")) }
        .alert(L("Se déconnecter ?", "Sign out?"), isPresented: $confirmSignOut) {
            Button(L("Déconnexion", "Sign out"), role: .destructive) { Task { await store.signOut() } }
            Button(L("Annuler", "Cancel"), role: .cancel) {}
        } message: { Text(L("Ta progression reste sur ton compte.", "Your progress stays on your account.")) }
        .sheet(isPresented: $confirmDelete, onDismiss: { password = "" }) {
            KapiDialogSheet(title: needsGoogleSignIn
                ? L("Reconnecte-toi avec Google", "Sign in with Google again")
                : L("Supprimer ton compte ?", "Delete your account?")) {
                if needsGoogleSignIn {
                    Text(L("Reconnecte-toi au même compte Google, puis retourne dans Profil pour confirmer la suppression.", "Sign back in with the same Google account, then return to Profile to confirm deletion."))
                    Button(L("Se déconnecter", "Sign out")) {
                        deleting = true
                        Task { await store.signOut(); deleting = false }
                    }.buttonStyle(.chunky(.sky))
                } else {
                    Text(L("Ton compte CongoLingo et toute ta progression seront définitivement supprimés.", "Your CongoLingo account and all your learning progress will be permanently deleted."))
                    if store.learner?.passwordLogin != false {
                        SecureField(L("Mot de passe", "Password"), text: $password)
                            .textContentType(.password).fieldStyle()
                    }
                    if !accountError.isEmpty {
                        Text(accountError).font(.text(15, .bold)).foregroundStyle(Color.coralShade)
                    }
                    Button(deleting ? L("Suppression…", "Deleting…") : L("Supprimer définitivement", "Delete permanently"), role: .destructive) {
                        deleteAccount()
                    }
                    .buttonStyle(.chunky(.danger))
                    .disabled(store.learner?.passwordLogin != false && password.isEmpty)
                }
                Button(L("Annuler", "Cancel"), role: .cancel) { confirmDelete = false }
                    .buttonStyle(.chunky(.outline))
            }
            .font(.text(16)).foregroundStyle(Color.ink2)
            .multilineTextAlignment(.center)
            .disabled(deleting)
            .interactiveDismissDisabled(deleting)
        }
    }

    private func deleteAccount() {
        guard !deleting else { return }
        deleting = true
        accountError = ""
        Task {
            defer { deleting = false }
            do {
                try await store.deleteAccount(password: password)
            } catch let error as APIError where error.status == 401 && store.learner?.passwordLogin == false {
                needsGoogleSignIn = true
            } catch {
                accountError = (error as? APIError)?.message ?? L("La suppression a échoué.", "Deletion failed.")
            }
        }
    }

    private func stat(_ art: String, _ value: String, _ label: String) -> some View {
        HStack(spacing: 12) {
            Art(name: art, size: 34)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(.display(22)).foregroundStyle(Color.ink)
                Text(label).font(.text(13,.heavy)).foregroundStyle(Color.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(12).frame(minHeight:86)
        .gameTile(art == "flame" ? .peach : art == "bolt" ? .gold : art == "word" ? .mint : .lilac)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.display(22)).foregroundStyle(Color.ink).padding(.bottom, 4)
            VStack(alignment:.leading,spacing:0) { content() }
                .padding(12).frame(maxWidth:.infinity,alignment:.leading).gameTile(.ivory)
        }
    }

    private func row(_ label: String, sub: String? = nil, @ViewBuilder trailing: () -> some View) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.text(17, .bold)).foregroundStyle(Color.ink)
                if let sub { Text(sub).font(.text(14)).foregroundStyle(Color.muted) }
            }
            Spacer()
            trailing()
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }
    }

    private func toggle(_ label: String, _ on: Bool, _ flip: @escaping () -> Void) -> some View {
        row(label) { Toggle("", isOn: Binding(get: { on }, set: { _ in Sfx.play(.tap); flip() } )).labelsHidden().accessibilityLabel(label).tint(.grape) }
    }
}

private struct EditProfile: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var avatar = "🦜"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(L("Ton profil", "Your profile")).font(.display(26)).foregroundStyle(Color.ink)
                TextField(L("Ton prénom", "Your first name"), text: $name).fieldStyle()
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                    ForEach(Game.avatars, id: \.self) { a in
                        Button { Sfx.play(.tile, Game.avatars.firstIndex(of: a) ?? 0); avatar = a } label: {
                            Group { if a == "🦜" { Art(name: "navProfile", size: 34) } else { Text(a).font(.system(size: 28)) } }.frame(maxWidth: .infinity, minHeight: 50)
                                .background(RoundedRectangle(cornerRadius: 14).fill(avatar == a ? Color.skyTint : .surface))
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(avatar == a ? Color.sky : .line, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button(L("Enregistrer", "Save")) {
                    let trimmed = name.trimmingCharacters(in: .whitespaces)
                    store.setProfile(name: trimmed, avatar: avatar)
                    if store.signedIn, !trimmed.isEmpty { Task { try? await store.rename(trimmed) } }
                    dismiss()
                }
                .buttonStyle(.chunky(.green))
            }
            .padding(22)
        }
        .onAppear { name = store.state.name.isEmpty ? (store.learner?.name ?? "") : store.state.name; avatar = store.state.avatar }
    }
}
