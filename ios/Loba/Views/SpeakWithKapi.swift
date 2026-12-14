import SwiftUI
import AVFoundation

private let callGold = Color(hex: "#FFDB77")
private let callMint = Color(hex: "#72F1C4")
private let callInk = Color(hex: "#221343")
private let callSky = LinearGradient(colors: [Color(hex: "#211045"), Color(hex: "#5425A9"), Color(hex: "#362074")], startPoint: .topLeading, endPoint: .bottomTrailing)
private var callTitle: String { L("Appeler Kapi", "Call Kapi") }
private var kapiTitle: String { L("Avec Kapi", "With Kapi") }

// The high-resolution splash portrait is bundled as a PNG outside Assets.xcassets.
private let callPortrait: Image = {
    if let url = Bundle.main.url(forResource: "kapi-wave-portrait", withExtension: "png"),
       let portrait = UIImage(contentsOfFile: url.path) {
        return Image(uiImage: portrait)
    }
    return Image("kapi-greeting-badge")
}()

private struct KapiOrbit: View {
    let call: KapiCall
    let diameter: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var up = false
    var body: some View {
        let live = call.phase == .listening
        let tint = live ? callMint : callGold
        let volume: CGFloat = reduce ? 0 : call.level
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle().stroke(tint.opacity(0.36-Double(i)*0.10), lineWidth: i == 0 ? 2 : 1)
                    .scaleEffect(1.04 + CGFloat(i)*0.092 + volume*0.12).animation(.easeOut(duration: 0.14), value: volume)
            }
            Circle().fill(LinearGradient(colors: [Color(hex: "#FFB06A"), callGold], startPoint: .top, endPoint: .bottom))
                .shadow(color: tint.opacity(0.32), radius: 25)
                .overlay(alignment: .top) {
                    callPortrait.resizable().interpolation(.high).scaledToFit()
                        .frame(width: diameter*0.97, height: diameter*1.455).offset(y: diameter * (up ? 0.016 : 0.04))
                        .animation(reduce ? nil : .easeInOut(duration: 2.35).repeatForever(autoreverses: true), value: up)
                }
                .clipShape(Circle())
            ForEach(0..<4, id: \.self) { i in
                let x: [CGFloat] = [-0.49,0.54,-0.53,0.39], y: [CGFloat] = [-0.31,-0.2,0.16,0.44]
                Image(systemName: "sparkle").foregroundStyle(i % 2 == 0 ? callGold : .white)
                    .font(.system(size: diameter * (i % 2 == 0 ? 0.1 : 0.064)))
                    .offset(x: diameter*x[i], y: diameter*y[i])
            }
        }.frame(width: diameter, height: diameter).onAppear { up = !reduce }.accessibilityHidden(true)
    }
}

struct KapiActivities: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduce
    let email: String?
    @State private var selected: String?

    init(email: String?) {
        self.email = email
        _selected = State(initialValue: email == nil ? "guided" : nil)
    }

    var body: some View {
        if let selected {
            SpeakWithKapi(liveEmail: selected == "guided" ? nil : email,
                          initialMode: selected, chooseActivity: email == nil ? nil : goBack)
                .id(selected)
        } else {
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.headline.bold()).frame(width: 44, height: 44)
                            .background(.white.opacity(0.14), in: Circle())
                    }.accessibilityLabel(L("Fermer", "Close"))
                    Spacer()
                    Text(kapiTitle).font(.display(25))
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                ScrollView {
                    VStack(spacing: 12) {
                        ZStack {
                            Circle().stroke(callGold.opacity(0.28),lineWidth: 1).padding(3)
                            Circle().fill(callGold).padding(12).overlay(alignment: .top) {
                                callPortrait.resizable().scaledToFit().frame(width: 160, height: 240).offset(y: 15)
                            }.clipShape(Circle())
                        }.frame(width: 155, height: 155).accessibilityHidden(true)
                        Text("Mbote!").font(.display(34)).foregroundStyle(callGold).padding(.bottom, 5)
                        activity("chat", "guess", .mint, L("Discuter", "Free chat"),
                                 L("Parle à Kapi avec tes propres mots.", "Talk to Kapi in your own words."))
                        activity("guided", "call", .gold, L("Appel guidé", "Guided call"),
                                 L("Choisis une scène et aide-toi des répliques.", "Try a scene with suggested replies."))
                        activity("story", "books", .peach, L("Inventer une histoire", "Create a story"),
                                 L("Tes réponses changent le récit.", "Your answers shape what happens."))
                        activity("listen", "listen", .blue, L("Écouter une histoire", "Listen to a story"),
                                 L("Kapi raconte, ton micro reste coupé.", "Kapi narrates with your mic off."))
                    }.padding(.vertical, 14)
                }.scrollBounceBehavior(.basedOnSize)
            }.padding(.horizontal, 20).padding(.top, 8).frame(maxWidth: 520).frame(maxWidth: .infinity)
                .foregroundStyle(.white).background(callSky.ignoresSafeArea()).preferredColorScheme(.dark)
        }
    }

    private func goBack() {
        withAnimation(reduce ? nil : .snappy) { selected = nil }
    }

    private func activity(_ id: String, _ art: String, _ tone: TileTone, _ title: String, _ subtitle: String) -> some View {
        Button {
            Haptic.tap()
            withAnimation(reduce ? nil : .snappy) { selected = id }
        } label: {
            HStack(spacing: 6) {
                GameArt(art).frame(width:78)
                VStack(alignment:.leading,spacing:4) {
                    Text(title).font(.display(20)).foregroundStyle(Color.ink)
                    Text(subtitle).font(.text(14,.bold)).foregroundStyle(Color.ink2)
                }.frame(maxWidth:.infinity,alignment:.leading).multilineTextAlignment(.leading)
                Image(systemName:"chevron.right").font(.subheadline.bold()).foregroundStyle(Color.ink).accessibilityHidden(true)
            }.padding(.leading,4).padding(.trailing,14).padding(.vertical,14).frame(minHeight:92)
                .gameTile(tone)
        }.buttonStyle(PracticePress())
    }
}

struct SpeakWithKapi: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var call: KapiCall
    private let chooseActivity: (() -> Void)?
    init(liveEmail: String? = nil, initialMode: String = "chat", chooseActivity: (() -> Void)? = nil) {
        let live = liveEmail.map { KapiLive(email: $0) }
        live?.mode = initialMode
        _call = State(initialValue: KapiCall(live:live))
        self.chooseActivity = chooseActivity
    }

    var body: some View {
        GeometryReader { g in
            let compact = g.size.height < 670
            let diameter = min(g.size.width*0.58, max(104, min(call.live == nil ? 248 : 142, g.size.height * (compact ? 0.23 : 0.28))))
            VStack(spacing: 0) {
                header.padding(.bottom, 6)
                if call.phase == .finished {
                    if let live = call.live { liveSummary(live) } else { summary }
                } else {
                    ScrollView {
                        VStack(spacing: compact ? 10 : 17) {
                            KapiOrbit(call: call, diameter: diameter).padding(.vertical, diameter*0.11)
                            if call.phase == .lobby, let live = call.live { liveLobby(live) }
                            else if call.phase == .lobby { lobby }
                            else if call.phase == .paused { paused }
                            else if call.phase == .connecting { connecting }
                            else if let live = call.live { liveCaption(live) }
                            else { captions }
                        }.frame(maxWidth: .infinity).padding(.bottom, 8)
                    }.scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
                    controls.padding(.top, 6)
                }
            }.padding(.horizontal, 19).padding(.vertical, 8).frame(maxWidth: 550).frame(maxWidth: .infinity)
        }
        .foregroundStyle(.white).multilineTextAlignment(.center)
        .background {
            ZStack {
                callSky
                RadialGradient(colors: [Color(hex: "#9F6CFF").opacity(0.85),.clear], center: UnitPoint(x: 0.47, y: 0.28), startRadius: 5, endRadius: 310)
                VStack { Spacer(); KubaBand(color: .white, background: .clear, height: 22).opacity(0.1) }
            }.ignoresSafeArea()
        }
        .preferredColorScheme(.dark).interactiveDismissDisabled(call.inProgress)
        .onChange(of:call.phase) { _,next in
            if next == .finished && (!call.dialogue.history.isEmpty || call.live?.pages.isEmpty == false) {
                AppStore.shared.leagueEvent("voice")
            }
        }
        .task(id: call.phase == .lobby) { if call.phase == .lobby { await call.check() } }
        .onAppear { BackgroundMusic.shared.practiceSpeech(true); Voice.stop() }
        .onDisappear { call.stop(); BackgroundMusic.shared.practiceSpeech(false) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background || (phase == .inactive && call.phase != .connecting) { call.pause(.interrupted) }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { note in
            if note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue { call.pause(.interrupted) }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { note in
            if note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { call.pause(.interrupted) }
        }
    }

    private var engine: String {
        call.cloud ? "Meta OmniASR" : L("Sur cet iPhone", "On this iPhone")
    }
    private var header: some View {
        let back = chooseActivity != nil && (call.phase == .lobby || call.phase == .finished)
        return HStack {
            Button {
                call.stop()
                if back { chooseActivity?() } else { dismiss() }
            } label: {
                Image(systemName: back ? "chevron.left" : "xmark").font(.headline.bold()).frame(width: 44,height: 44).background(.white.opacity(0.14), in: Circle())
            }.accessibilityLabel(back ? L("Retour", "Back") : L("Fermer", "Close"))
            Spacer()
            VStack(spacing: 2) {
                Text("Kapi").font(.display(26))
                Text(call.live.map { $0.isReplay ? L("Réécoute","Replay") : $0.mode == "listen" ? L("Écoute · micro coupé","Listen · mic off") : $0.mode == "story" ? L("Inventer une histoire","Create a story") : L("Discuter","Free chat") } ?? (call.phase == .lobby ? L("Appel guidé en lingala", "Guided Lingala call") : engine))
                    .font(.text(14,.bold)).foregroundStyle(callGold)
            }
            Spacer()
            if let start = call.startTime, call.inProgress {
                Text(start,style: .timer).monospacedDigit().font(.system(size: 13,weight: .semibold))
                    .frame(width: 48).minimumScaleFactor(0.72)
            } else { Color.clear.frame(width: 44,height: 44) }
        }
    }
    private var lobby: some View {
        VStack(spacing: 13) {
            Text(L("On parle de quoi ?", "What shall we talk about?")).font(.display(25))
            HStack(spacing: 11) {
                scenario(.dancing, "music.note", L("Sortir danser", "Going dancing"))
                scenario(.market, "basket.fill", L("Au marché", "At the market"))
            }
            Text(call.dialogue.scene == .dancing
                 ? L("Propose un rendez-vous ou reporte la sortie à demain.", "Make plans with Kapi or put them off until tomorrow.")
                 : L("Choisis ton repas, puis négocie le prix.", "Choose your food, then try to get a better price."))
                .font(.text(16,.bold)).fixedSize(horizontal: false, vertical: true)
            if call.checking { ProgressView().tint(.white) }
            else if call.connected {
                Picker(L("Reconnaissance", "Speech recognition"),selection: $call.cloud) {
                    Text("Meta OmniASR").tag(true)
                    Text(L("Sur cet iPhone", "On this iPhone")).tag(false)
                }.pickerStyle(.segmented)
            } else {
                Label(L("Mode local · Meta indisponible", "On-device mode · Meta unavailable"),systemImage: "iphone")
                    .font(.text(14,.heavy)).foregroundStyle(callMint)
            }
            if !call.checking {
                Text(call.cloud
                     ? L("Kapi parle en premier. Chaque réponse (8 s max.) est envoyée automatiquement à CongoLingo et transcrite sur Modal. Rien n’est ajouté à ton profil.", "Kapi speaks first. Each reply (up to 8s) is automatically sent to CongoLingo for transcription on Modal. Nothing is added to your profile.")
                     : L("Kapi parle en premier. Réponds avec l’une des phrases proposées. Le micro écoute 8 s maximum par tour. Ta voix reste sur cet iPhone.", "Kapi speaks first. Say one of the suggested phrases. Your mic listens for up to 8s per turn. Your voice stays on this iPhone."))
                    .font(.text(14)).foregroundStyle(.white.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    private func scenario(_ scene: KapiDialogue.Scene, _ icon: String, _ title: String) -> some View {
        let selected = scene == call.dialogue.scene
        return Button {
            Haptic.tap()
            withAnimation(reduce ? nil : .snappy) { call.select(scene) }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2.bold())
                Text(title).font(.text(16,.heavy)).lineLimit(2).minimumScaleFactor(0.82)
            }.padding(.vertical, 14).frame(maxWidth: .infinity)
                .foregroundStyle(selected ? callInk : .white)
                .background(selected ? callGold : .white.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
                .overlay(alignment: .topTrailing) {
                    if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(callInk).padding(8).accessibilityHidden(true) }
                }
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var connecting: some View {
        VStack(spacing: 15) {
            ProgressView().tint(callGold).controlSize(.large)
            Text(call.checkingModel ? L("Connexion à Meta OmniASR…", "Connecting to Meta OmniASR…") : L("Appel de Kapi…","Calling Kapi…")).font(.display(23))
            if call.checkingModel {
                Text(L("Le micro est coupé. On vérifie la connexion avec un extrait du cours. Le premier appel peut prendre une minute.", "Your mic is off. We’re checking the model with a lesson clip. The first call may take a minute."))
                    .font(.text(16)).foregroundStyle(.white.opacity(0.87))
            }
        }
    }
    private var status: String {
        switch call.phase {
        case .connecting: return L("Connexion…", "Connecting…")
        case .speaking: return L("Kapi parle", "Kapi is speaking")
        case .listening: return L("À toi de parler", "Your turn to speak")
        case .processing: return call.cloud ? L("Transcription par Meta…", "Meta is transcribing…") : L("Analyse sur l’iPhone…", "Matching on iPhone…")
        default: return ""
        }
    }

    private var captions: some View {
        VStack(spacing: 13) {
            HStack(spacing: 9) {
                if call.phase == .processing || call.phase == .connecting { ProgressView().tint(.white) }
                else {
                    HStack(spacing: 3) {
                        ForEach(0..<7, id: \.self) { i in
                            Capsule().frame(width: 3, height: 5 + (reduce ? 8 : call.level * CGFloat(6 + (i*11)%18)))
                        }
                    }.frame(height: 29).animation(.easeOut(duration: 0.08), value: call.level).accessibilityHidden(true)
                }
                Text(status).font(.text(17,.heavy))
            }.foregroundStyle(call.phase == .listening ? callMint : callGold).frame(minHeight: 29)
                .accessibilityAddTraits(.updatesFrequently)
            VStack(spacing: 6) {
                Text(call.dialogue.line.ln).font(.display(26)).minimumScaleFactor(0.8)
                let line = call.dialogue.line
                Text(L(line.fr,line.en)).font(.text(16)).foregroundStyle(.white.opacity(0.88))
            }.id(call.dialogue.history.count).transition(.opacity)
            if !call.lastHeard.isEmpty {
                Text((call.transcriptFromMeta ? L("Meta a entendu", "Meta heard") : L("Phrase reconnue", "Phrase matched")) + "  ·  " + call.lastHeard)
                    .font(.text(15,.bold)).foregroundStyle(callMint).lineLimit(2)
            }
            if call.coaching {
                Text(L("Je n’ai pas compris. Essaie une des réponses.", "I didn’t catch that. Try one of these replies.")).font(.text(15,.heavy)).foregroundStyle(callGold)
            }
            if call.dialogue.step != .done {
                if call.hints || !call.cloud {
                    VStack(spacing: 7) {
                        Text(L("Tu peux dire", "You can say")).font(.text(13,.heavy)).foregroundStyle(callGold)
                        ForEach(Array(call.dialogue.choices.prefix(call.dialogue.step == .food ? 3 : 2)),id: \.self) { key in
                            HStack {
                                Text(KapiCall.title(key)).font(.text(17,.heavy)).multilineTextAlignment(.leading)
                                Spacer()
                                Text(KapiCall.gloss(key)).font(.text(14)).multilineTextAlignment(.trailing)
                            }.padding(.horizontal, 14).padding(.vertical, 9)
                                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
                        }
                    }
                }
                if call.phase == .listening && call.dialogue.history.isEmpty {
                    Text(L("Dis « Loba lisusu » pour réécouter.", "Say “Loba lisusu” to hear it again."))
                        .font(.text(14)).foregroundStyle(.white.opacity(0.85))
                }
                if call.cloud {
                    Button(call.hints ? L("Masquer les indices","Hide hints") : L("Voir un indice","Show a hint")) { call.hints.toggle() }
                        .font(.text(15,.bold)).foregroundStyle(callGold).frame(minHeight: 38)
                }
            }
        }.animation(reduce ? nil : .easeInOut(duration: 0.22),value: call.dialogue.history.count)
    }

    private var paused: some View {
        VStack(spacing: 14) {
            Text(L("Appel en pause", "Call paused")).font(.display(27))
            if let live = call.live, !live.pages.isEmpty, live.mode != "chat" { saveButton(live) }
            Text(pauseNote).font(.text(17)).fixedSize(horizontal: false, vertical: true)
            if call.issue == .permission {
                Button(L("Ouvrir Réglages","Open Settings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }.font(.text(17,.heavy)).foregroundStyle(callGold)
            } else if call.live == nil && call.cloud && (call.issue == .unavailable || call.issue == .limit || call.issue == .login) {
                Button(L("Continuer avec les phrases sur cet iPhone", "Continue with on-device phrases")) {
                    call.cloud = false; call.hints = true; call.start()
                }.font(.text(16,.heavy)).foregroundStyle(callMint)
            }
        }
    }

    private var pauseNote: String {
        switch call.issue {
        case .login: return L("Reconnecte-toi pour utiliser Meta.", "Sign in again to use Meta.")
        case .limit: return L("Limite atteinte. Réessaie dans 15 minutes.", "Online limit reached. Try again in 15 minutes.")
        case .unavailable: return L("Connexion interrompue. Réessaie pour continuer.", "Connection interrupted. Retry to continue.")
        case .expiry: return L("Ce signet a expiré. Tu peux réécouter les pages.", "This bookmark expired. You can still replay the pages.")
        case .topic: return L("Essaie un autre sujet, sans détails personnels.", "Try another topic without personal details.")
        case .audio: return L("Vérifie le micro et la sortie audio puis réessaie.", "Check your microphone and audio output, then try again.")
        case .muted: return L("Réactive le son dans CongoLingo pour entendre Kapi.", "Turn sound on in CongoLingo to hear Kapi.")
        case .volume: return L("Monte le volume pour entendre Kapi.", "Turn up your volume so you can hear Kapi.")
        case .permission: return L("Autorise CongoLingo à utiliser ton micro pour répondre à Kapi.", "Allow microphone access to answer Kapi.")
        case .noVoice: return L("Je n’ai pas bien entendu. Reprenons la même question.", "I didn’t catch that. Let’s try the same question again.")
        case .interrupted, nil: return L("Le micro est coupé. Kapi t’attend.", "Your microphone is off. Kapi’s waiting for you.")
        }
    }
    @ViewBuilder private var controls: some View {
        if call.phase == .lobby, let live = call.live {
            if live.allowed && !call.checking {
                mainButton(live.mode == "listen" ? L("Écouter","Listen") : L("Démarrer avec le micro","Start with mic"),icon:live.mode == "listen" ? "headphones" : "mic.fill") { call.start() }
            } else if !call.checking {
                mainButton(L("Vérifier l’accès","Check access"),icon:"arrow.clockwise") { Task { await call.check() } }
            }
        } else if call.phase == .lobby {
            mainButton(callTitle, icon: "phone.fill") { call.start() }.disabled(call.checking).opacity(call.checking ? 0.55 : 1)
        } else if call.phase == .connecting {
            Button { call.reset() } label: {
                Label(L("Annuler", "Cancel"), systemImage: "phone.down.fill").font(.text(18, .heavy))
                    .frame(maxWidth:.infinity, minHeight:54).background(Color(hex:"#C72649"),in: Capsule())
            }.buttonStyle(.plain)
        } else if call.phase == .paused {
            VStack(spacing: 6) {
                if call.issue == .expiry || (call.issue == .topic && call.live?.pages.isEmpty == true) {
                    mainButton(L("Recommencer","Start over"),icon:"arrow.clockwise") { call.reset() }
                } else {
                    mainButton(L("Reprendre","Resume"), icon: "play.fill") { repeatCurrent() }
                }
                Button(L("Raccrocher","End call")) { call.end() }.foregroundStyle(.white).font(.text(16,.heavy)).frame(minHeight: 44)
            }
        } else {
            HStack {
                control("mic.slash.fill", L("Pause","Pause")) { call.pause() }
                Spacer()
                control("phone.down.fill",L("Fin","End"),red:true) { call.end() }
                Spacer()
                control("arrow.counterclockwise",L("Répéter","Repeat")) { repeatCurrent() }
                    .disabled(call.phase != .listening && call.phase != .speaking)
                Spacer()
                control("tortoise.fill",call.slow ? "0.8×" : "1×", active: call.slow) {
                    call.slow.toggle()
                    if call.phase == .listening || call.phase == .speaking { repeatCurrent() }
                }.accessibilityLabel(L("Parler plus lentement","Speak more slowly"))
            }.padding(.horizontal,7).padding(.top,6)
        }
    }
    private func control(_ icon: String, _ label: String, red: Bool = false, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: red ? 24 : 21, weight: .semibold)).foregroundStyle(active ? callInk : .white)
                    .frame(width: 54,height: 54).background(red ? Color(hex: "#D93053") : active ? callGold : .white.opacity(0.16), in: Circle())
                Text(label).font(.text(13,.bold))
            }
        }.buttonStyle(.plain)
    }
    private func mainButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title,systemImage: icon).font(.display(22)).frame(maxWidth: .infinity).frame(minHeight: 57)
                .foregroundStyle(callInk).background(callMint, in: Capsule())
                .shadow(color: callMint.opacity(0.18), radius: 15,y: 5)
        }.buttonStyle(.plain)
    }
    private var summary: some View {
        VStack(spacing: 15) {
            ScrollView {
                VStack(spacing: 15) {
                    KapiOrbit(call: call, diameter: 130).padding(.vertical,17)
                    Text(call.dialogue.step == .done ? "Matondo!" : L("Appel terminé","Call ended")).font(.display(31))
                    Text(L("Réponses comprises", "Replies understood") + "  ·  \(call.dialogue.history.count)").font(.text(18,.heavy)).foregroundStyle(callMint)
                    // SwiftUI can finish rendering a row after New call resets the conversation.
                    ForEach(call.dialogue.history) { turn in
                        VStack(alignment: .leading,spacing: 5) {
                            Text(turn.prompt.ln).font(.text(15)).foregroundStyle(.white.opacity(0.84))
                            Label(turn.heard, systemImage: "checkmark.circle.fill").font(.text(18,.heavy)).foregroundStyle(callMint)
                        }.frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                            .padding(16).background(.white.opacity(0.1),in: RoundedRectangle(cornerRadius: 19))
                    }
                    Text(L("On vérifie le sens de tes réponses. Ton accent n’est pas noté.", "This checks the meaning of your replies. Your accent isn’t graded.")).font(.text(14))
                }
            }
            mainButton(L("Nouvel appel","New call"), icon:"phone.fill") {
                if let chooseActivity { chooseActivity() } else { call.reset() }
            }
            Button(L("Terminer","Done")) { dismiss() }.font(.text(16,.bold)).frame(minHeight: 42)
        }
    }
}

extension SpeakWithKapi {
    private func repeatCurrent() {
        if let live = call.live, live.isReplay {
            call.start(replay:live.playing.map { [$0] } ?? live.pages)
        } else { call.start() }
    }

    private var themes: [(String,String,String)] {
        [("kinshasa","tram.fill","Kinshasa"),
         ("adventure","leaf.fill",L("Aventure","Adventure")),
         ("folktale","book.fill",L("Conte","Folktale")),
         ("friendship","heart.fill",L("Amitié","Friendship")),
         ("culture","music.note",L("Culture","Culture")),
         ("bedtime","moon.stars.fill",L("Au coucher","Bedtime"))]
    }

    private func liveLobby(_ model: KapiLive) -> some View {
        @Bindable var live = model
        return VStack(spacing:14) {
            Text(live.mode == "chat" ? L("On parle de quoi ?", "What shall we talk about?") :
                 L("Choisis un thème", "Choose a story theme")).font(.display(22))
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:9) {
                ForEach(themes,id:\.0) { theme in
                    let selected = live.topic == theme.0
                    Button { live.topic = theme.0; Haptic.tap() } label: {
                        Label(theme.2,systemImage:theme.1).font(.text(15,.bold))
                            .frame(maxWidth:.infinity,minHeight:46)
                            .foregroundStyle(selected ? callInk : .white)
                            .background(selected ? callGold : .white.opacity(0.14),in:RoundedRectangle(cornerRadius:16))
                    }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            TextField(L("Ton idée (facultatif)","Your idea (optional)"),text:$live.idea)
                .submitLabel(.done).padding(13).background(.white.opacity(0.12),in:RoundedRectangle(cornerRadius:15))
                .onChange(of:live.idea) { _,value in
                    if value.utf16.count > 100 { live.idea = String(decoding:value.utf16.prefix(100),as:UTF16.self) }
                }
            Picker(L("Niveau","Level"),selection:$live.difficulty) {
                Text(L("Débutant","Starter")).tag("starter")
                Text(L("Courant","Everyday")).tag("everyday")
                Text(L("Avancé","Challenge")).tag("challenge")
            }.pickerStyle(.segmented)
            if !live.review.isEmpty {
                Button { live.review = "" } label: {
                    Label(L("À revoir","Review") + " · " + live.review,systemImage:"xmark.circle")
                }.foregroundStyle(callGold)
            }
            if call.checking { ProgressView().tint(callGold) }
            else if !live.allowed {
                Label(L("Mode indisponible. Reviens en arrière pour un appel guidé.","Unavailable right now. Go back to try a guided call."),systemImage:"lock.fill")
                    .font(.text(16,.bold)).foregroundStyle(callGold)
            }
            Text(L("Si tu actives le micro, après chaque passage, ta réponse (8 s max.) est transcrite sur Modal. OpenAI reçoit le sujet et le texte de la discussion. ElevenLabs lit le récit. En écoute seule, le micro reste coupé. Évite les détails personnels. L’IA peut se tromper.",
                   "With the mic on, each reply (up to 8s) goes to Modal for transcription. OpenAI processes the topic and conversation text. ElevenLabs voices Kapi. Listen mode keeps the mic off. Avoid personal details. AI can make mistakes."))
                .font(.text(14)).foregroundStyle(.white.opacity(0.88)).fixedSize(horizontal:false,vertical:true)
            if let book = live.saved {
                VStack(spacing:8) {
                    Text(L("Mon histoire","My story")).font(.display(19)).foregroundStyle(callGold)
                    Text(book.pages.first?.lines.first ?? "").font(.text(16,.bold))
                    Button { live.restore(book); call.start(replay:book.pages) } label: {
                        Label(L("Réécouter sans micro","Replay with mic off"),systemImage:"headphones").frame(minHeight:44)
                    }
                    if book.pages.last?.cursor != nil && live.allowed && !call.checking {
                        Button { live.restore(book); call.start() } label: {
                            Label(book.mode == "story" ? L("Reprendre avec le micro","Resume with mic") : L("Continuer le récit","Continue listening"),systemImage:book.mode == "story" ? "mic.fill" : "play.fill").frame(minHeight:44)
                        }
                    }
                    Button(L("Effacer de cet appareil","Delete from this device"),role:.destructive) { live.remove() }.frame(minHeight:44)
                }.font(.text(16,.bold)).padding().frame(maxWidth:.infinity).background(.white.opacity(0.1),in:RoundedRectangle(cornerRadius:18))
            }
            if live.saveError { Text(L("Échec de l’enregistrement","Couldn’t update the saved story.")) }
        }
    }

    private func liveCaption(_ live: KapiLive) -> some View {
        VStack(spacing:12) {
            HStack {
                if call.phase == .processing { ProgressView().tint(callGold) }
                else { Image(systemName:call.phase == .listening ? "mic.fill" : "waveform") }
                Text(call.phase == .processing && (live.pages.isEmpty || live.pending != nil)
                     ? L("Kapi prépare la suite…","Kapi is creating…") : status)
            }.font(.text(17,.heavy)).foregroundStyle(call.phase == .listening ? callMint : callGold)
            if let page = live.current {
                ProgressView(value:Double(page.step),total:Double(page.total)).tint(callGold)
                Text((live.mode == "chat" ? L("Tour","Turn") : "Page") + " \(page.step) / \(page.total)").font(.text(14,.bold))
                VStack(alignment:.leading,spacing:8) {
                    ForEach(page.lines.indices,id:\.self) { i in
                        Text(page.lines[i]).font(.display(live.mode == "chat" ? 25 : 21))
                            .foregroundStyle(live.sentence == i ? callGold : .white)
                    }
                    if live.translated { Text(page.translation).font(.text(16)).foregroundStyle(.white.opacity(0.86)) }
                }.multilineTextAlignment(.leading).frame(maxWidth:.infinity,alignment:.leading)
                    .padding(16).background(.white.opacity(0.11),in:RoundedRectangle(cornerRadius:20)).id(page.step)
                if !call.lastHeard.isEmpty && !live.isReplay {
                    Text(L("Meta a entendu","Meta heard") + " · " + call.lastHeard).font(.text(15,.bold)).foregroundStyle(callMint)
                }
                if !page.tip.isEmpty { Label(page.tip,systemImage:"lightbulb.fill").font(.text(16)).foregroundStyle(callGold) }
                if call.hints && !page.hint.isEmpty && !live.isReplay { Text(page.hint).font(.display(20)).foregroundStyle(callMint) }
                HStack(spacing:22) {
                    Button(live.translated ? L("Masquer","Hide translation") : L("Traduire","Translate")) { live.translated.toggle() }.frame(minHeight:44)
                    if !page.hint.isEmpty && !live.isReplay {
                        Button(call.hints ? L("Masquer l’indice","Hide hint") : L("Indice","Hint")) { call.hints.toggle() }.frame(minHeight:44)
                    }
                }.font(.text(16,.bold))
            }
        }
    }

    private func saveButton(_ live: KapiLive) -> some View {
        let saved = live.saved?.pages.last?.audio == live.pages.last?.audio
        return Button { live.save() } label: {
            Label(live.saveError ? L("Réessayer","Retry save") : saved ? L("Enregistré sur cet appareil","Saved on this device") :
                live.saved == nil ? L("Garder cette histoire","Save this story") : L("Remplacer l’histoire gardée","Replace saved story"),
                  systemImage:saved ? "checkmark.circle.fill" : "bookmark.fill")
                .font(.text(16,.heavy)).foregroundStyle(callGold).frame(minHeight:44)
        }.disabled(saved)
    }

    private func liveSummary(_ live: KapiLive) -> some View {
        VStack(spacing:12) {
            ScrollView {
                VStack(spacing:14) {
                    Text(live.pages.last?.cursor == nil && !live.pages.isEmpty ? "Matondo!" : L("À bientôt","See you soon")).font(.display(30))
                    if !live.pages.isEmpty {
                        Button { call.start(replay:live.pages) } label: {
                            Label(L("Tout réécouter sans micro","Replay all with mic off"),systemImage:"headphones").frame(minHeight:44)
                        }.font(.text(18,.heavy)).foregroundStyle(callMint)
                        if live.mode != "chat" { saveButton(live) }
                    }
                    ForEach(live.pages) { page in
                        VStack(alignment:.leading,spacing:7) {
                            Button { call.start(replay:[page]) } label: {
                                Label(page.lines.joined(separator:" "),systemImage:"speaker.wave.2.fill").font(.text(18,.heavy)).frame(minHeight:44)
                            }.buttonStyle(.plain)
                            Text(page.translation).font(.text(15))
                            if !page.tip.isEmpty { Text(page.tip).foregroundStyle(callGold).font(.text(15,.bold)) }
                            if live.allowed {
                                Button { call.reset(); live.mode = "chat"; live.review = page.word } label: {
                                    Label(page.word + " · " + page.meaning,systemImage:"arrow.triangle.2.circlepath").font(.text(15,.heavy)).foregroundStyle(callMint).frame(minHeight:44)
                                }.accessibilityHint(L("Réviser dans la prochaine discussion","Review in the next chat"))
                            }
                        }.multilineTextAlignment(.leading).frame(maxWidth:.infinity,alignment:.leading).padding(15)
                            .background(.white.opacity(0.11),in:RoundedRectangle(cornerRadius:18))
                    }
                }
            }
            mainButton(L("Nouvelle session","New session"),icon:"sparkles") {
                if let chooseActivity { chooseActivity() } else { call.reset() }
            }
            Button(L("Terminer","Done")) { dismiss() }.font(.text(17,.bold)).frame(minHeight:44)
        }
    }
}

