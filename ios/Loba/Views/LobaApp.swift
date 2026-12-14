import AVFoundation
import AuthenticationServices
import CryptoKit
import SwiftUI

@main
struct LobaApp: App {
    @UIApplicationDelegateAdaptor(UpdateDelegate.self) private var updateDelegate
    @State private var store = AppStore.shared
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.light)
                .tint(.grape)
                .task { Sfx.warmUp(); BackgroundMusic.shared.foreground(true); await store.start() }
                .task { await DRC.refresh() }
                .task(id: phase) {
                    if phase == .active { await AppUpdates.shared.refresh() }
                }
                .onChange(of: phase) { _, new in
                    BackgroundMusic.shared.foreground(new == .active)
                    if new == .active { store.tick() } else if new == .background { store.flush() }
                }
        }
    }
}

struct RootView: View {
    @Environment(AppStore.self) private var store
    @State private var launched = false
    @State private var radio: RadioLaunch?
    private func enterApp() {
        withAnimation(reduceMotion ? nil : .easeOut(duration:0.32)) { launched = true }
    }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var quietReason: QuietReason?
    private enum QuietReason { case appMuted, volume }
    @State private var showSoundNotice = false

    var body: some View {
        ZStack {
            Group {
                if !store.admitted {
                    LandingView()
                } else if !store.state.onboarded {
                    OnboardingView()
                } else {
                    TabsView()
                }
            }
            if !launched {
                SplashView(skip:enterApp) { mix in
                    radio = RadioLaunch(mix: mix, owner: store.radioKey)
                    enterApp()
                }.transition(reduceMotion ? .opacity : .opacity.combined(with:.scale(scale:1.05))).zIndex(1)
            }
        }
        .fullScreenCover(item: $radio) { session in
            KapiRadio(mix: session.mix, key: session.owner)
        }
        .task {
            // Long enough to be seen. Someone already known to this phone goes straight in; otherwise wait
            // for the server's answer (a session may exist), but never more than a few seconds.
            // Let both waves finish, with a short static greeting for Reduce Motion.
            try? await Task.sleep(for: .seconds(DebugFlags.quick ? 0 : (reduceMotion ? 2.5 : KapiClip.mbote.duration * 2 + 0.12)))
            for _ in 0..<30 where !store.admitted && !store.ready { try? await Task.sleep(for: .seconds(0.1)) }
            if !launched && !Task.isCancelled { enterApp() }
        }
        .task(id: launched && scenePhase == .active) {
            guard launched, scenePhase == .active else { return }
            while !Task.isCancelled {
                let reason: QuietReason? = BackgroundMusic.shared.mutedAll ? .appMuted :
                    AVAudioSession.sharedInstance().outputVolume <= 0 ? .volume : nil
                if reason == nil {
                    showSoundNotice = false
                } else if quietReason == nil {
                    showSoundNotice = true
                }
                quietReason = reason
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
            }
        }
        .accessibilityHidden(showSoundNotice)
        .overlay {
            if showSoundNotice, let quietReason {
                ZStack {
                    Color.black.opacity(0.58).ignoresSafeArea()
                    ViewThatFits(in: .vertical) {
                        soundCard(quietReason)
                        ScrollView { soundCard(quietReason) }
                    }.padding(20)
                }
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape, dismissSoundCard)
            }
        }
        .background(GeometryReader { geo in
            Color.clear.onAppear { Tablet.shared.size = geo.size }.onChange(of: geo.size) { _, new in Tablet.shared.size = new }
        })
        .accessibilityHidden(store.showDeletionReceipt)
        .overlay {
            if store.showDeletionReceipt {
                ZStack {
                    Color.black.opacity(0.58).ignoresSafeArea()
                    ViewThatFits(in: .vertical) {
                        deletionReceipt
                        ScrollView { deletionReceipt }
                    }.padding(20)
                }
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape) { store.showDeletionReceipt = false }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: store.admitted)
        .animation(.easeInOut(duration: 0.3), value: store.state.onboarded)
        #if DEBUG
        .modifier(DebugLaunch())
        #endif
    }

    private func dismissSoundCard() {
        showSoundNotice = false
    }

    private func soundGuidance(_ reason: QuietReason) -> String {
        switch reason {
        case .appMuted: return L("Le son est coupé dans CongoLingo. Réactive-le dans les réglages du jeu pour entendre les mots.", "CongoLingo is muted. Turn sound back on in the game settings to hear the words.")
        case .volume: return L("Ton volume est à zéro. Monte-le pour entendre Kapi.", "Your volume is at zero. Turn it up to hear Kapi.")
        }
    }

    private func soundCard(_ reason: QuietReason) -> some View {
        KapiDialogCard(title: L("Écoute avec Kapi", "Listen with Kapi")) {
            Text(soundGuidance(reason))
                .font(.text(17)).foregroundStyle(Color.ink2).multilineTextAlignment(.center)
            Button(L("C’est parti !", "Let’s play!"), action: dismissSoundCard)
                .buttonStyle(.chunky(.green))
        }
    }

    private var deletionReceipt: some View {
        KapiDialogCard(title: L("Compte supprimé", "Account deleted")) {
            Text(L("Ton compte CongoLingo et ta progression ont été supprimés.", "Your CongoLingo account and learning progress have been deleted."))
                .font(.text(16)).foregroundStyle(Color.ink2).multilineTextAlignment(.center)
            Button("OK") { store.showDeletionReceipt = false }
                .buttonStyle(.chunky(.green))
        }
    }

}

enum DebugFlags {
    /// `-quick` skips the loading screen's minimum time, for screenshots while developing.
    static let quick = ProcessInfo.processInfo.arguments.contains("-quick")
}

#if DEBUG
/// For screenshots while developing: `-demo` skips sign-in and onboarding, `-screen lesson|practice` opens that screen.
struct DebugLaunch: ViewModifier {
    @Environment(AppStore.self) private var store
    @State private var cover: String?
    static var screen: String? { UserDefaults.standard.string(forKey: "screen") }

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard ProcessInfo.processInfo.arguments.contains("-demo") else { return }
                store.continueAsGuest()
                // `-screen onboarding` stops on the two questions asked before the first lesson.
                if !store.state.onboarded && Self.screen != "onboarding" { store.finishOnboarding(lang: "ln", goal: 20) }
                if ["lesson", "build", "review", "puzzle", "puzzles", "map", "phrasebook", "guess", "widgets", "widgets2", "basics", "kapicall"].contains(Self.screen ?? "") { cover = Self.screen }
                // `-landscape` turns an iPad on its side and `-portrait` stands it back up, for screenshots.
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-landscape") || args.contains("-portrait"), let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                    scene.requestGeometryUpdate(.iOS(interfaceOrientations: args.contains("-landscape") ? .landscapeRight : .portrait))
                }
            }
            .fullScreenCover(item: $cover) { name in
                if name == "kapicall" { SpeakWithKapi() }
                else if name == "basics" { BasicsGame() }
                else if name == "widgets" || name == "widgets2" { WidgetGallery(second: name == "widgets2") }
                else if name == "phrasebook" { PhrasebookView(key: Notebook.key(store), words: Rules.unlockedWords(store.state, store.units).filter(\.guessWord), ui: store.state.ui) }
                else if name == "guess" { GuessWordGame(words: Rules.unlockedWords(store.state, store.units).filter(\.guessWord), ui: store.state.ui, notebook: Notebook.key(store)) }
                else if name == "map" { MapGameView() }
                else if name == "puzzle" || name == "puzzles" { PuzzleHub(autostart: name == "puzzle") }
                else if name == "review" { LessonView(mode: .practice(.review)) }
                else if let unit = store.units.first { LessonView(mode: .lesson(unit, name == "build" ? 3 : 0)) }
            }
    }
}

extension String: @retroactive Identifiable { public var id: String { self } }

/// Every look of the home-screen widgets at their real sizes (`-screen widgets`, `-screen widgets2`),
/// because a widget cannot be put on a home screen from the command line.
struct WidgetGallery: View {
    var second = false

    static func sample(_ mood: WidgetMoment.Mood, french: Bool) -> WidgetMoment {
        let calendar = Calendar.current, today = calendar.startOfDay(for: .now)
        func at(_ hour: Int) -> Date { calendar.date(bySettingHour: hour, minute: 0, second: 0, of: today) ?? today }
        let now = WidgetMoment.dayKey(today), yesterday = WidgetMoment.dayKey(today.addingTimeInterval(-86_400))
        var s = WidgetSnapshot(streak: 12, lastActiveDay: yesterday, goal: 20, xpDay: yesterday, xp: 30, french: french, started: true)
        switch mood {
        case .away: return WidgetMoment(nil, at: at(9))
        case .fresh: s.streak = 0; s.lastActiveDay = nil; return WidgetMoment(s, at: at(10))
        case .hello: return WidgetMoment(s, at: at(9))
        case .waiting: return WidgetMoment(s, at: at(14))
        case .worried: return WidgetMoment(s, at: at(18))
        case .lastCall: return WidgetMoment(s, at: at(22))
        case .proud: s.streak = 13; s.lastActiveDay = now; s.xpDay = now; s.xp = 25; return WidgetMoment(s, at: at(15))
        case .rest: s.streak = 13; s.lastActiveDay = now; s.xpDay = now; s.xp = 25; return WidgetMoment(s, at: at(22))
        }
    }

    var body: some View {
        let moods = WidgetMoment.Mood.allCases, half = Array(second ? moods.suffix(4) : moods.prefix(4))
        VStack(spacing: 12) {
            ForEach(half, id: \.self) { mood in
                let moment = Self.sample(mood, french: AppStore.shared.state.ui == .fr)
                HStack(spacing: 12) {
                    face(mood, width: 158) { StreakFaceSmall(moment: moment) }
                    face(mood, width: 338) { StreakFaceMedium(moment: moment) }
                }
                .scaleEffect(0.74).frame(width: 508 * 0.74, height: 158 * 0.74)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(hex: "d9d2c4"))
    }

    private func face(_ mood: WidgetMoment.Mood, width: CGFloat, @ViewBuilder content: () -> some View) -> some View {
        content().padding(16).frame(width: width, height: 158)
            .background { WidgetRiverBackground() }
            .clipShape(RoundedRectangle(cornerRadius: 23))
    }
}
#endif

// MARK: - Welcome

struct LandingView: View {
    @Environment(AppStore.self) private var store
    @State private var auth: AuthView.Mode?
    @State private var greeting = 0
    @State private var appeared = false
    @State private var bob = false

    private var greetings: [(String, String)] {
        let all = store.catalog.languages.filter { !$0.greeting.isEmpty }.map { ("\($0.greeting) !", $0.name(store.state.ui).capitalized) }
        return all.isEmpty ? [("Mbote !", "Lingala")] : all
    }

    var body: some View {
        GeometryReader { geo in
            if Tablet.shared.wide {
                HStack(spacing: 40) {
                    scene(height: min(geo.size.height * 0.72, 560)).clipShape(RoundedRectangle(cornerRadius: 36)).frame(maxWidth: .infinity)
                    VStack(spacing: 28) { topBar; pitch; actions }.frame(maxWidth: 460).frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 40).frame(maxWidth: 1100).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // The land fills the top of the screen; the words are a sheet of paper laid over its foot.
                VStack(spacing: 0) {
                    GeometryReader { land in scene(height: land.size.height + 28) }.ignoresSafeArea(edges: .top)
                        .overlay(alignment: .top) { topBar.padding(.horizontal, 20).padding(.top, 6) }
                    VStack(spacing: 18) {
                        pitch.readable(560)
                        actions.readable(520)
                    }
                    .padding(.top, 28)
                    .frame(maxWidth: .infinity)
                    .background(alignment: .top) {
                        UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30).fill(Color.paper).ignoresSafeArea(edges: .bottom)
                            .overlay(alignment: .top) { KubaBand(color: .grape, background: .sand, height: 6).opacity(0.56).padding(.horizontal, 30).offset(y: 8) }
                    }
                }
            }
        }
        .background(Color.paper.ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.4)) { appeared = true }
            withAnimation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) { bob = true }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.6))
                withAnimation(.spring(duration: 0.4, bounce: 0.4)) { greeting += 1 }
            }
        }
        .sheet(item: $auth) { AuthView(mode: $0) }
        #if DEBUG
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-signup") { auth = .signup } }
        #endif
    }

    private var topBar: some View {
        HStack {
            Text("CongoLingo").font(.display(30)).foregroundStyle(Color.ink)
                .padding(.horizontal, 14).padding(.vertical, 4).patch(.paper, radius: 16, lift: 3).rotationEffect(.degrees(-2))
            Spacer()
            UiSwitch()
        }
    }

    /// Kapi arriving by pirogue.
    private func scene(height: CGFloat) -> some View {
        let water: CGFloat = 0.34, g = greetings[greeting % greetings.count]
        return ZStack(alignment: .bottom) {
            HomeRiverBackground()
            ZStack(alignment: .bottom) {
                Pirogue().frame(width: 250, height: 52)
                KapiView(height: 176).offset(y: -17 + (bob ? -3 : 3)).rotationEffect(.degrees(bob ? -1.5 : 1.5), anchor: .bottom)
                Pirogue(front: true).frame(width: 250, height: 52).offset(y: bob ? -3 : 3).rotationEffect(.degrees(bob ? -1.5 : 1.5), anchor: .bottom)
            }
            .overlay(alignment: .topLeading) {
                Bubble {
                    VStack(spacing: 0) {
                        Text(g.0).font(.display(24)).foregroundStyle(Color.grape)
                        Text(g.1).font(.text(14)).foregroundStyle(Color.muted)
                    }
                }
                .id(greeting)
                .transition(.scale(scale: 0.6, anchor: .bottomTrailing).combined(with: .opacity))
                .offset(x: 18, y: -62)
            }
            .offset(x: 50)
            .padding(.bottom, height * water * 0.42)
            .scaleEffect(appeared ? 1 : 0.85, anchor: .bottom).opacity(appeared ? 1 : 0)
        }
        .frame(height: height).frame(maxWidth: .infinity).clipped()
    }

    private var pitch: some View {
            VStack(spacing: 10) {
                Text(L("Parle enfin la langue de la famille.", "Finally speak the family language."))
                    .font(.display(30)).foregroundStyle(Color.ink).multilineTextAlignment(.center).minimumScaleFactor(0.8)
                Text(L("Les langues du Congo, cinq minutes par jour. Gratuit, sans pub.", "The languages of Congo, five minutes a day. Free, no ads."))
                    .font(.text(17)).foregroundStyle(Color.ink2).multilineTextAlignment(.center)
            }
            .padding(.horizontal, 28)
    }

    private var actions: some View {
            VStack(spacing: 10) {
                Button(L("Commencer", "Get started")) { auth = .signup }.buttonStyle(.chunky(.green))
                Button(L("J’ai déjà un compte", "I already have an account")) { auth = .login }.buttonStyle(.chunky(.outline))
                Button(L("Plus tard, sans compte", "Later, without an account")) { store.continueAsGuest() }
                .font(.text(14, .bold)).foregroundStyle(Color.cocoa).padding(.top, 4)
            }
            .padding(.horizontal, 24).padding(.bottom, 12)
    }
}

/// A dugout canoe. Drawn twice: the whole hull behind Loba, then the near side in front, so Loba sits inside it.
struct Pirogue: View {
    var front = false
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            var hull = Path()
            hull.move(to: CGPoint(x: 0, y: h * 0.18))
            hull.addQuadCurve(to: CGPoint(x: w, y: h * 0.18), control: CGPoint(x: w / 2, y: h * 0.5))
            hull.addQuadCurve(to: CGPoint(x: w * 0.9, y: h * 0.78), control: CGPoint(x: w * 0.98, y: h * 0.55))
            hull.addQuadCurve(to: CGPoint(x: w * 0.1, y: h * 0.78), control: CGPoint(x: w / 2, y: h * 1.12))
            hull.addQuadCurve(to: CGPoint(x: 0, y: h * 0.18), control: CGPoint(x: w * 0.02, y: h * 0.55))
            if !front {
                var inside = Path()
                inside.move(to: CGPoint(x: 0, y: h * 0.18))
                inside.addQuadCurve(to: CGPoint(x: w, y: h * 0.18), control: CGPoint(x: w / 2, y: -h * 0.12))
                inside.addQuadCurve(to: CGPoint(x: 0, y: h * 0.18), control: CGPoint(x: w / 2, y: h * 0.5))
                ctx.fill(inside, with: .color(Color(hex: "6b3f1c")))
                return
            }
            ctx.fill(hull, with: .color(Color(hex: "8c4f1f")))
            var rim = Path()
            rim.move(to: CGPoint(x: 0, y: h * 0.18))
            rim.addQuadCurve(to: CGPoint(x: w, y: h * 0.18), control: CGPoint(x: w / 2, y: h * 0.5))
            ctx.stroke(rim, with: .color(Color(hex: "b5682a")), style: StrokeStyle(lineWidth: 7, lineCap: .round))
            var band = Path()
            band.move(to: CGPoint(x: w * 0.12, y: h * 0.5))
            band.addQuadCurve(to: CGPoint(x: w * 0.88, y: h * 0.5), control: CGPoint(x: w / 2, y: h * 0.82))
            ctx.stroke(band, with: .color(.sun), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
        }
    }
}

/// Moving water: three bands of waves sliding past each other.
struct River: View {
    var body: some View {
        TimelineView(ambient()) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.sky))
                for (i, y) in [0.3, 0.55, 0.8].enumerated() {
                    var wave = Path()
                    let phase = t * (0.6 + Double(i) * 0.25)
                    for x in stride(from: 0.0, through: Double(size.width), by: 6) {
                        let p = CGPoint(x: x, y: size.height * y + sin(x / 26 + phase + Double(i)) * 4)
                        if x == 0 { wave.move(to: p) } else { wave.addLine(to: p) }
                    }
                    ctx.stroke(wave, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                }
            }
        }
    }
}

// MARK: - Sign up, sign in

struct AuthView: View {
    enum Mode: String, Identifiable { case signup, login; var id: String { rawValue } }
    @State var mode: Mode
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var error = ""
    @State private var busy = false
    @State private var google = GoogleSignIn()
    @State private var recovering = false
    @State private var resetComplete = false

    private var valid: Bool {
        email.contains("@") && password.count >= 8 && (mode == .login || !name.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GameScene {
                    HStack(spacing:0) {
                        VStack(alignment:.leading,spacing:6) {
                            Text(mode == .signup ? L("Crée ton compte", "Create your account") : L("Connexion", "Sign in"))
                                .font(.display(27)).foregroundStyle(Color.creamInk).accessibilityAddTraits(.isHeader)
                            Text(mode == .signup ? L("Retrouve tes progrès sur tous tes appareils.", "Keep your progress on every device.") : L("Reprends là où tu t’es arrêté.", "Pick up where you left off."))
                                .font(.text(15,.bold)).foregroundStyle(.white)
                        }.fixedSize(horizontal:false,vertical:true).frame(maxWidth:.infinity,alignment:.leading)
                            .padding(.leading,18).padding(.vertical,20)
                        Color.clear.frame(width:124,height:142).overlay(alignment:.top) {
                            beatPortrait.resizable().scaledToFit().frame(width:126).padding(.top,10)
                        }.accessibilityHidden(true)
                    }
                }
                if mode == .signup {
                    Label(L("Pour entendre les mots, désactive le mode silencieux et monte le volume.", "To hear each word, turn off Silent Mode and turn up the volume."), systemImage: "speaker.wave.2")
                        .font(.text(15,.bold)).foregroundStyle(Color.ink)
                        .fixedSize(horizontal:false,vertical:true).padding(14).gameTile(.blue)
                }

                if store.googleAvailable {
                    Button {
                        Task { await run { try await google.signIn() } }
                    } label: { Label(L("Continuer avec Google", "Continue with Google"), systemImage: "g.circle.fill") }
                        .buttonStyle(.chunky(.outline)).disabled(busy)
                }

                if mode == .signup { field(L("Prénom", "First name"), text: $name, content: .givenName) }
                field("Email", text: $email, content: .emailAddress, keyboard: .emailAddress)
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("Mot de passe", "Password")).font(.text(15, .bold)).foregroundStyle(Color.ink)
                    SecureField(mode == .signup ? L("8 caractères ou plus", "8 characters or more") : "", text: $password)
                        .textContentType(mode == .signup ? .newPassword : .password).fieldStyle()
                }
                if mode == .login {
                    Button(L("Mot de passe oublié ?", "Forgot password?")) {
                        resetComplete = false
                        recovering = true
                    }.disabled(busy)
                    if resetComplete {
                        Text(L("Mot de passe modifié. Connecte-toi.", "Password updated. Sign in with your new password."))
                    }
                }
                if !error.isEmpty {
                    Text(error).font(.text(15, .bold)).foregroundStyle(Color.coralShade).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.coralTint))
                }
                Button(busy ? "…" : mode == .signup ? L("Créer mon compte", "Create my account") : L("Me connecter", "Sign in")) {
                    Task { await run(submit) }
                }
                .buttonStyle(.chunky(.green)).disabled(!valid || busy)

                Button(mode == .signup ? L("J’ai déjà un compte", "I already have an account") : L("Nouveau ? Créer un compte", "New here? Create an account")) {
                    error = ""
                    withAnimation { mode = mode == .signup ? .login : .signup }
                }
                .font(.text(15, .heavy)).foregroundStyle(Color.grape).frame(maxWidth: .infinity)

                if mode == .signup {
                    Link(L("En créant un compte, tu acceptes notre politique de confidentialité.", "By creating an account you accept our privacy policy."), destination: API.url("/privacy.html"))
                        .font(.text(13)).foregroundStyle(Color.muted).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                }
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.paper)
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(busy)
        .sheet(isPresented: $recovering) {
            RecoveryForm(email: $email) {
                password = ""
                error = ""
                resetComplete = true
                recovering = false
            }
        }
        .onDisappear { google.cancel() }
    }

    private func field(_ label: String, text: Binding<String>, content: UITextContentType, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.text(15, .bold)).foregroundStyle(Color.ink)
            TextField("", text: text).textContentType(content).keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words).autocorrectionDisabled().fieldStyle()
        }
    }

    private func submit() async throws {
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        if mode == .signup {
            let trimmed = name.trimmingCharacters(in: .whitespaces)
            // Progress made before signing up is kept with the new account.
            store.signedUp(try await API.signup(name: trimmed, email: mail, password: password, state: store.state.xp > 0 ? store.state.json : nil))
        } else {
            store.signedInWith(try await API.login(email: mail, password: password))
        }
    }

    private func run(_ work: () async throws -> Void) async {
        guard !busy else { return }
        busy = true
        error = ""
        do {
            try await work()
            Sfx.play(.coin); Haptic.success()
            dismiss()
        } catch let e as APIError {
            error = e.offline ? L("Impossible de joindre CongoLingo. Vérifie ta connexion.", "Can’t reach CongoLingo. Check your connection.") : e.message
            Haptic.error()
        } catch is CancellationError {
        } catch {
            self.error = L("La connexion a échoué. Réessaie.", "Sign-in failed. Please try again.")
        }
        busy = false
    }
}

extension View {
    func fieldStyle() -> some View {
        font(.text(17)).padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.lineShade, lineWidth: 1.5))
    }
}

/// Google sign-in happens in the system browser sheet; the server then hands a one-time code back to the app.
@MainActor
final class GoogleSignIn: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var session: ASWebAuthenticationSession?
    private var completion: CheckedContinuation<URL, Error>?
    private var attemptID: String?

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor()
    }

    private func finish(_ id: String, _ result: Result<URL, Error>) {
        guard attemptID == id else { return }
        attemptID = nil
        let pending = completion
        completion = nil
        session = nil
        pending?.resume(with: result)
    }

    func cancel() {
        guard let id = attemptID else { return }
        let active = session
        finish(id, .failure(CancellationError()))
        active?.cancel()
    }

    func signIn() async throws {
        guard session == nil else { throw CancellationError() }
        let request = GoogleAuthRequest()
        let callback: URL = try await withTaskCancellationHandler {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { done in
                completion = done
                attemptID = request.state
                let active = ASWebAuthenticationSession(url: request.startURL(origin: API.origin), callbackURLScheme: "loba") { [weak self] url, error in
                    Task { @MainActor in
                        if let url { self?.finish(request.state, .success(url)) }
                        else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin {
                            self?.finish(request.state, .failure(CancellationError()))
                        } else {
                            // Record only the system error category; never log callback URLs or credentials.
                            if let error {
                                let systemError = error as NSError
                                print("[GoogleSignIn] browser failure: \(systemError.domain) / \(systemError.code)")
                            }
                            self?.finish(request.state, .failure(APIError(status: 400, message: L("Le navigateur n’a pas terminé la connexion. Réessaie. [GOOGLE-BROWSER]", "The browser could not finish signing in. Try again. [GOOGLE-BROWSER]"))))
                        }
                    }
                }
                // Retain the browser session until it completes, including cancellation and failed starts.
                session = active
                active.presentationContextProvider = self
                active.prefersEphemeralWebBrowserSession = false
                if !active.start() { finish(request.state, .failure(APIError(status: 400, message: L("Impossible d’ouvrir la connexion Google. [GOOGLE-START]", "Could not open Google sign-in. [GOOGLE-START]")))) }
            }
        } onCancel: {
            Task { @MainActor in
                if self.attemptID == request.state { self.cancel() }
            }
        }
        try Task.checkCancellation()
        let code: String
        do { code = try request.code(from: callback) }
        catch GoogleAuthRequest.Failure.invalidCallback(let issue) {
            throw APIError(status: 400, message: L("Le lien de retour de connexion est invalide. Réessaie. [GOOGLE-CALLBACK-\(issue.rawValue)]", "The sign-in return link is invalid. Try again. [GOOGLE-CALLBACK-\(issue.rawValue)]"))
        } catch GoogleAuthRequest.Failure.invalidState {
            throw APIError(status: 400, message: L("Cette tentative de connexion a expiré ou ne correspond pas. Réessaie. [GOOGLE-STATE]", "This sign-in attempt expired or did not match. Try again. [GOOGLE-STATE]"))
        } catch GoogleAuthRequest.Failure.invalidCode {
            throw APIError(status: 400, message: L("Le code de connexion reçu est invalide. Réessaie. [GOOGLE-CODE]", "The received sign-in code is invalid. Try again. [GOOGLE-CODE]"))
        } catch GoogleAuthRequest.Failure.provider(let reason) {
            if reason == "google_cancelled" { throw CancellationError() }
            throw APIError(status: 400, message: reason == "google_existing"
                ? L("Un compte existe déjà avec cette adresse. Connecte-toi avec ton mot de passe, puis relie Google depuis le site.", "An account already exists with this email. Sign in with your password, then link Google from the website.")
                : L("La connexion Google a échoué. Réessaie.", "Google sign-in failed. Please try again."))
        }
        AppStore.shared.signedInWith(try await API.redeemGoogle(code: code, verifier: request.verifier))
    }
}

// MARK: - First run: language and daily goal

struct OnboardingView: View {
    @Environment(AppStore.self) private var store
    @State private var step = 0
    @State private var lang = ""
    @State private var goal = 20

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if step == 1 { Button { withAnimation { step = 0 } } label: { Image(systemName: "chevron.left").font(.system(size: 20, weight: .heavy)).foregroundStyle(Color.muted) } }
                LessonTrail(solved: step + 1, total: 3, combo: 0, stumbled: false, last: step == 1)
                UiSwitch()
            }
            .padding(.horizontal, 20).padding(.vertical, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .bottom, spacing: 4) {
                        FriendView(clip: step == 0 ? .bonoboWelcome : .pangolinThinking, size: 104, pause: 0.8)
                        Bubble {
                            Text(step == 0 ? L("Quelle langue veux-tu apprendre ?", "Which language do you want to learn?") : L("Combien veux-tu apprendre par jour ?", "How much do you want to learn each day?"))
                                .font(.text(17, .bold)).foregroundStyle(Color.ink)
                        }
                        .padding(.bottom, 24)
                    }
                    if step == 0 {
                        ForEach(store.catalog.languages) { l in
                            Button { Sfx.play(.tile, store.catalog.languages.firstIndex(of: l) ?? 0); lang = l.code } label: {
                                HStack(spacing: 14) {
                                    LangBadge(code: l.code, color: Color(hex: l.color))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(l.name(store.state.ui).capitalized).font(.text(19, .heavy)).foregroundStyle(Color.ink)
                                        Text(l.region(store.state.ui)).font(.text(14)).foregroundStyle(Color.ink2).multilineTextAlignment(.leading)
                                    }
                                    Spacer()
                                    if lang == l.code { Image(systemName:"checkmark.circle.fill").foregroundStyle(Color(hex:"156849")).accessibilityHidden(true) }
                                }
                                .padding(16).gameTile(lang == l.code ? .mint : .ivory)
                            }
                            .accessibilityAddTraits(lang == l.code ? .isSelected : [])
                            .buttonStyle(.plain)
                        }
                    } else {
                        ForEach(Game.goals, id: \.self) { g in
                            Button { Sfx.play(.tile, Game.goals.firstIndex(of: g) ?? 0); goal = g } label: {
                                HStack {
                                    Art(name: "bolt", size: 28)
                                    Text("\(g) XP").font(.display(20)).foregroundStyle(Color.ink)
                                    Spacer()
                                    Text([L("Tranquille", "Easy"), L("Régulier", "Regular"), L("Sérieux", "Serious"), L("Intense", "Intense")][Game.goals.firstIndex(of: g) ?? 0])
                                        .font(.text(15)).foregroundStyle(Color.ink2)
                                    if goal == g { Image(systemName:"checkmark.circle.fill").foregroundStyle(Color(hex:"156849")).accessibilityHidden(true) }
                                }
                                .padding(16).gameTile(goal == g ? .mint : .ivory)
                            }
                            .accessibilityAddTraits(goal == g ? .isSelected : [])
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            Button(step == 0 ? L("Continuer", "Continue") : L("C’est parti !", "Let’s go!")) {
                if step == 0 { withAnimation { step = 1 } } else { Sfx.play(.streak); store.finishOnboarding(lang: lang, goal: goal) }
            }
            .buttonStyle(.chunky(.green)).disabled(lang.isEmpty).padding(20)
        }
        .readable(640)
        .background(RaffiaGround())
        .onAppear {
            lang = store.catalog.curriculum[store.state.lang] != nil ? store.state.lang : store.catalog.languages.first?.code ?? ""
            goal = store.state.goal
        }
    }
}

private struct RecoveryForm: View {
    @Binding var email: String
    let completed: () -> Void
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var sent = false
    @State private var busy = false
    @State private var code = ""
    @State private var password = ""
    @State private var confirmation = ""
    @State private var error = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(L("Réinitialiser le mot de passe", "Reset your password")).font(.display(26))
                if sent {
                    Text(L("Si un compte utilise cette adresse, un code a été envoyé à", "If this address has a password account, we sent a code to") + " " + email)
                    TextField(L("Code reçu par e-mail", "Code from your email"), text: $code)
                        .textContentType(.oneTimeCode).textInputAutocapitalization(.never).autocorrectionDisabled().fieldStyle()
                    SecureField(L("Nouveau mot de passe (8 caractères minimum)", "New password (at least 8 characters)"), text: $password)
                        .textContentType(.newPassword).fieldStyle()
                    SecureField(L("Confirmer le mot de passe", "Confirm password"), text: $confirmation)
                        .textContentType(.newPassword).fieldStyle()
                    if !confirmation.isEmpty && password != confirmation { Text(L("Les mots de passe diffèrent.", "Passwords don’t match.")) }
                } else {
                    TextField("Email", text: $email).textContentType(.emailAddress).keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().fieldStyle()
                }
                if !error.isEmpty { Text(error).foregroundStyle(Color.coralShade) }
                Button(busy ? "…" : sent ? L("Enregistrer", "Save new password") : L("Envoyer le code", "Send reset code")) {
                    Task { await submit() }
                }.buttonStyle(.chunky(.green))
                    .disabled(sent ? code.trimmingCharacters(in: .whitespacesAndNewlines).count != 16 || !(8...256).contains(password.utf16.count) || password != confirmation : !email.contains("@"))
                if sent {
                    Button(L("Demander un nouveau code", "Request another code")) {
                        sent = false; code = ""; error = ""
                    }
                }
                Button(L("Retour à la connexion", "Back to sign in")) { dismiss() }
            }.padding(24).disabled(busy)
        }.background(Color.paper).presentationDragIndicator(.visible).interactiveDismissDisabled(busy)
    }

    @MainActor private func submit() async {
        guard !busy else { return }
        busy = true; error = ""
        defer { busy = false }
        do {
            if sent {
                try await API.resetPassword(email: email, code: code, password: password)
                completed()
            } else {
                try await API.requestReset(email: email, language: store.state.ui.rawValue)
                sent = true
            }
        } catch let problem as APIError {
            if problem.offline { error = L("Vérifie ta connexion et réessaie.", "Check your connection and try again.") }
            else if problem.status == 429 { error = L("Réessaie dans 15 minutes.", "Try again in 15 minutes.") }
            else if problem.status == 400 && sent { error = L("Code invalide ou expiré. Demande un nouveau code.", "Invalid or expired code. Request a new code.") }
            else { error = problem.localizedDescription }
        } catch {
            self.error = error.localizedDescription
        }
    }
}
