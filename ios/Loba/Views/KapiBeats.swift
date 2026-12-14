import SwiftUI
import AVFoundation

struct KapiBeats: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var game = Beats()
    @State private var audio = BeatAudio()
    @State private var french = false
    @State private var quiet = false
    @State private var silentFallback = false
    @State private var cue: Int?
    @State private var jump = false
    @State private var exportURL: URL?
    @State private var saving = false
    @State private var saveFailed = false
    @State private var revision = 0
    @State private var interrupted = false
    private var cover: Bool { game.phase == .cover }
    private var muted: Bool { quiet || silentFallback || BackgroundMusic.shared.mutedAll }
    private var active: Bool { scene == .active && !interrupted }
    private var guided: Bool { game.showWords || muted }
    private var finalWin: Bool { game.phase == .won && game.level == 3 }
    private func l(_ fr: String,_ en: String) -> String { french ? fr : en }
    private var layer: String {
        (french ? ["Congas","Basse","Guitare","Guitare solo"] : ["Congas","Bass","Guitar","Lead guitar"])[game.level]
    }

    private struct Playback: Equatable {
        let active: Bool
        let revision: Int
    }

    var body: some View {
        GeometryReader { g in
            let compact = g.size.height < 700 || g.size.width < 365
            let width = min(g.size.width, 540)
            let height = min(g.size.height, 945)
            let minStage: CGFloat = cover ? 224 : 195
            ScrollView {
                VStack(spacing:0) {
                    BeatsStage(cheer:jump,live:!cover && active && !muted)
                        .frame(minHeight:minStage,maxHeight:.infinity)
                        .overlay(alignment:.top) { header }
                    Group {
                        if cover { intro } else { controls(compact) }
                    }
                    .fixedSize(horizontal:false,vertical:true)
                    .padding(.horizontal,compact ? 14 : 20)
                    .padding(.bottom,compact ? 12 : 20)
                    .background(LinearGradient(colors:[beatPurple, Color(hex:"1A103B")],startPoint:.top,endPoint:.bottom))
                }
                .frame(width:width,height:max(height,compact ? 593 : 685),alignment:.top)
                .frame(maxWidth:.infinity,minHeight:g.size.height)
            }.scrollBounceBehavior(.basedOnSize)
        }
        .background(Color(hex:"1A103B").ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear {
            french = AppStore.shared.state.ui == .fr
            BackgroundMusic.shared.practiceSpeech(true)
            Voice.stop()
        }
        .onDisappear {
            Task { await audio.stop() }
            BackgroundMusic.shared.practiceSpeech(false)
            removeExport()
        }
        .onChange(of: muted) { _,_ in fade() }
        .onReceive(NotificationCenter.default.publisher(for:AVAudioSession.interruptionNotification)) { note in
            interrupted = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.began.rawValue
        }
        .onReceive(NotificationCenter.default.publisher(for:AVAudioSession.routeChangeNotification)) { note in
            if (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt) == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                quiet = true
            }
        }
        .task(id: Playback(active:active, revision:revision)) { await perform() }
        .task(id: finalWin) {
            jump = finalWin && !still
            if jump {
                try? await Task.sleep(for:.seconds(KapiClip.elonga.duration))
                if !Task.isCancelled { jump = false }
            }
        }
        .task(id: game.phase == .studio && game.draft.isEmpty) {
            if game.phase == .studio && game.draft.isEmpty { await prepareExport() }
        }
    }

    private var header: some View {
        HStack(spacing:8) {
            Button { dismiss() } label: { Image(systemName:"xmark") }
                .accessibilityLabel(l("Fermer","Close"))
            Image("splash-wordmark").resizable().scaledToFit().frame(maxWidth:125)
            Spacer(minLength:2)
            Button { french.toggle() } label: { Text(french ? "EN" : "FR").font(.text(14,.heavy)) }
                .accessibilityLabel(french ? "English" : "Français")
            Button {
                if BackgroundMusic.shared.mutedAll { BackgroundMusic.shared.toggleMute(); quiet = false }
                else if silentFallback { silentFallback = false; revision += 1 }
                else { quiet.toggle() }
            } label: { Image(systemName:muted ? "speaker.slash.fill" : "speaker.wave.2.fill") }
                .accessibilityLabel(muted ? l("Activer le son","Turn sound on") : l("Couper le son","Mute"))
        }.buttonStyle(BeatCircle()).padding(.horizontal,12).padding(.top,6)
    }

    private var intro: some View {
        VStack(spacing:13) {
            Text("KINSHASA  •  VOL. 01").font(.text(12,.heavy)).tracking(2).foregroundStyle(beatMint)
            (Text("Kapi ").foregroundColor(beatPaper) + Text("Beats").foregroundColor(beatGold))
                .font(.display(57)).lineLimit(1).minimumScaleFactor(0.72)
                .rotationEffect(.degrees(-3))
            Text(l("Écoute Kapi. Touche les traductions dans l’ordre pour créer un morceau en lingala.","Listen to Kapi. Tap the meanings in order to build a song in Lingala."))
                .font(.text(17,.bold)).multilineTextAlignment(.center).padding(.vertical,3)
            Button { game.next(); revision += 1 } label: {
                Label(l("Jouer","Start the session"),systemImage:"play.fill")
            }.buttonStyle(BeatAction())
            Text(muted ? l("Mode visuel • Son coupé","Visual mode • Sound off") : l("4 manches  •  Casque conseillé","4 rounds  •  Headphones welcome"))
                .font(.text(13,.bold)).foregroundStyle(Color(hex:"CFC2ED"))
        }.padding(.top,9)
    }

    private var headline: String {
        if game.playing {
            if let cue, guided { return game.line[cue].lingala }
            return game.studio ? l("Ton mix","Your mix") : l("Écoute Kapi","Listen to Kapi")
        }
        if game.studio { return game.draft.isEmpty ? l("À toi de mixer","Make it yours") : l("Choisis une phrase","Pick a phrase") }
        if finalWin { return "Elonga !" }
        if game.phase == .won {
            return l(layer + (game.level == 0 ? " débloquées !" : " débloquée !"), layer + " unlocked!")
        }
        if let wrong = game.wrong { return wrong.lingala }
        return game.step == 0 ? l("À toi de jouer","Your turn") : l("Continue !","Keep going!")
    }
    private var detail: String {
        if game.playing {
            if let cue, guided { return game.line[cue].meaning(french) }
            return l("Retiens l’ordre.","Remember the order.")
        }
        if game.studio {
            if saveFailed { return l("Impossible de préparer le fichier.","Couldn’t prepare the audio file.") }
            return game.draft.isEmpty ? l("Touche quatre pads pour changer les voix.","Tap four pads to change the vocals.") :
                l("Encore \(4-game.draft.count). Tu peux répéter.","Add \(4-game.draft.count) more. Repeats are welcome.")
        }
        if finalWin { return l("Quatre phrases et le groupe au complet.","Four phrases. One full band.") }
        if game.phase == .won { return l("Un nouvel instrument rejoint le groupe.","A new instrument joins the band.") }
        if let wrong = game.wrong { return wrong.meaning(french) + l(" · Essaie le pad allumé."," · Try the glowing pad.") }
        return l("Touche les traductions dans l’ordre.","Tap the meanings in order.")
    }

    private func controls(_ compact: Bool) -> some View {
        VStack(spacing:compact ? 9 : 13) {
            HStack(spacing:8) {
                Text(game.studio ? l("Ton mix","Your mix") : l("Manche ","Round ") + "\(game.level+1) / 4")
                ForEach(0..<4,id:\.self) { i in
                    Capsule().fill(i < game.unlocked ? beatGold : Color.white.opacity(0.21)).frame(height:7)
                }
                Text(game.studio ? "112 BPM" : layer)
            }.font(.text(13,.heavy)).lineLimit(1).minimumScaleFactor(0.72).foregroundStyle(beatGold)
            HStack {
                VStack(alignment:.leading,spacing:4) {
                    Text(headline).font(.display(compact ? 23 : 26)).lineLimit(1).minimumScaleFactor(0.65).foregroundStyle(beatPaper)
                    Text(detail).font(.text(14,.bold)).foregroundStyle(Color(hex:"D8CBF4")).lineLimit(2).minimumScaleFactor(0.82)
                }.frame(maxWidth:.infinity,alignment:.leading)
                if game.phase != .won && game.draft.isEmpty {
                    Button { game.replay(); revision += 1 } label: { Image(systemName:game.studio ? "play.fill" : "arrow.counterclockwise") }
                        .buttonStyle(BeatCircle()).disabled(game.playing).opacity(game.playing ? 0.5 : 1)
                        .accessibilityLabel(l("Réécouter","Listen again"))
                }
            }.frame(minHeight:compact ? 55 : 66)
            HStack(spacing:7) {
                ForEach(0..<game.line.count,id:\.self) { i in
                    Capsule().fill(dot(i)).frame(width:42,height:8)
                }
            }.padding(.bottom,3)
            VStack(spacing:compact ? 10 : 13) {
                HStack(spacing:12) { pad(.hello,compact);pad(.question,compact) }
                HStack(spacing:12) { pad(.fine,compact);pad(.dance,compact) }
            }
            actions.frame(minHeight:52)
        }.padding(.top,6)
    }

    private func dot(_ i: Int) -> Color {
        if game.playing { return cue == i ? beatPaper : (i < (cue ?? 0) ? beatMint : .white.opacity(0.25)) }
        let n = game.studio ? (game.draft.isEmpty ? 4 : game.draft.count) : game.step
        return i < n ? beatMint : .white.opacity(0.25)
    }

    private func highlighted(_ p: Beats.Phrase) -> Bool {
        switch game.phase {
        case .listen, .playMix: return guided && cue.map { game.line[$0] == p } == true
        case .answer: return game.wrong == nil ? game.last == p : game.line[game.step] == p
        case .studio: return game.draft.last == p
        default: return false
        }
    }

    private func pad(_ p: Beats.Phrase,_ compact: Bool) -> some View {
        let i = p.rawValue
        let color = Color(hex:["FFC466","77EFD6","FFA7C5","BBA8FF"][i])
        let side = Color(hex:["D57739","2FA699","C15289","7761C6"][i])
        let lit = highlighted(p)
        return Button {
            guard game.phase == .answer || game.phase == .studio else { return }
            game.tap(p)
            if !muted { Haptic.tap() }
            if game.phase == .won { AppStore.shared.leagueEvent("beats"); Haptic.success();fade() }
            if game.playing { revision += 1 }
            else { Task { await audio.preview(p) } }
        } label: {
            VStack(spacing:3) {
                Image(systemName:["sun.max.fill","questionmark.bubble.fill","heart.fill","music.note"][i])
                    .font(.system(size:compact ? 19 : 22,weight:.bold))
                Text(p.meaning(french)).font(.display(compact ? 17 : 19)).lineLimit(1).minimumScaleFactor(0.64)
                if guided { Text(p.lingala).font(.text(13,.bold)).lineLimit(1).minimumScaleFactor(0.66) }
            }
            .foregroundStyle(beatInk)
            .padding(.horizontal,5).frame(maxWidth:.infinity).frame(height:compact ? 81 : 98)
            .background {
                let shape = RoundedRectangle(cornerRadius:21)
                shape.fill(side).offset(y:5)
                shape.fill(color)
                shape.strokeBorder(lit ? .white : game.wrong == p ? Color.red : .clear,lineWidth:4)
            }
            .padding(.bottom,5).contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(game.playing || game.phase == .won)
    }

    @ViewBuilder private var actions: some View {
        if game.phase == .won {
            Button { game.next();revision += 1 } label: {
                Label(finalWin ? l("Remixer","Remix it") : l("Manche suivante","Next round"),systemImage:"play.fill")
            }.buttonStyle(BeatAction(small:true))
        } else if game.studio {
            HStack(spacing:18) {
                Button {
                    if game.draft.isEmpty { game.restart();revision += 1 }
                    else { game.undo() }
                } label: { Text(game.draft.isEmpty ? l("Rejouer","Play again") : l("Annuler","Undo")).font(.text(15,.bold)).frame(minHeight:44) }
                .disabled(game.playing)
                if let exportURL, game.draft.isEmpty && !game.playing {
                    ShareLink(item:exportURL) { Label(l("Enregistrer","Save mix"),systemImage:"square.and.arrow.up") }
                        .buttonStyle(BeatAction(color:beatMint,small:true))
                } else {
                    Button { Task { await prepareExport() } } label: {
                        Text(saveFailed ? l("Réessayer","Retry") : l("Enregistrer","Save mix"))
                    }.buttonStyle(BeatAction(color:beatMint,small:true)).disabled(!saveFailed || saving || game.playing || !game.draft.isEmpty).opacity(0.58)
                }
            }
        } else if game.level >= 2 && !muted {
            Button { game.hints.toggle() } label: {
                Text(game.hints ? l("Masquer les mots","Hide words") : l("Voir les mots","Show words")).font(.text(15,.bold)).frame(minHeight:44)
            }
        } else {
            Text(muted ? l("Mode visuel • Son coupé","Visual mode • Sound off") : "Kapi Beats  •  Kinshasa").font(.text(13,.bold)).foregroundStyle(beatMint)
        }
    }

    private func fade() {
        let level = game.unlocked, off = muted
        Task { await audio.volume(level:level,quiet:off) }
    }

    private func perform() async {
        cue = nil
        guard active && !cover else { await audio.stop(); return }
        let spacing = game.studio ? Beats.bar : Beats.beat*3
        var start = ProcessInfo.processInfo.systemUptime + 0.22
        do {
            try await audio.start(level:game.unlocked,quiet:muted)
            try Task.checkCancellation()
            guard game.playing else { return }
            start = try await audio.schedule(game.line,mix:game.studio,spacing:spacing)
        } catch is CancellationError { return }
        catch {
            await audio.stop()
            silentFallback = true
        }
        guard game.playing else { return }
        let sequence = game.line
        for i in 0...sequence.count {
            let endOfCall = i == sequence.count && !game.studio
            let at = start + Double(i)*spacing - (endOfCall ? spacing-1.36 : 0)
            let delay = at-ProcessInfo.processInfo.systemUptime
            if delay > 0 { try? await Task.sleep(for:.seconds(delay)) }
            guard !Task.isCancelled else { return }
            if i < sequence.count { cue = i } else { cue = nil; game.heard() }
        }
    }

    private func removeExport() {
        if let exportURL { try? FileManager.default.removeItem(at:exportURL) }
        exportURL = nil
    }

    private func prepareExport() async {
        removeExport(); saveFailed = false; saving = true
        defer { saving = false }
        do {
            let file = try await audio.export(game.mix)
            if Task.isCancelled || game.phase != .studio || !game.draft.isEmpty { try? FileManager.default.removeItem(at:file);return }
            exportURL = file
        } catch { if !Task.isCancelled { saveFailed = true } }
    }
}

private struct BeatCircle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size:16,weight:.bold)).foregroundStyle(.white)
            .frame(width:44,height:44)
            .background(beatInk.opacity(configuration.isPressed ? 1 : 0.75),in:Circle())
            .overlay(Circle().stroke(.white.opacity(0.30)))
    }
}

private struct BeatAction: ButtonStyle {
    var color = beatGold
    var small = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.display(small ? 18 : 22))
            .lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(beatInk)
            .padding(.horizontal,10).frame(maxWidth:.infinity).frame(height:small ? 48 : 56)
            .background(color,in:RoundedRectangle(cornerRadius:19))
            .background(RoundedRectangle(cornerRadius:19).fill(color == beatGold ? Color(hex:"CE782C") : Color(hex:"2FA699")).offset(y:configuration.isPressed ? 1 : 5))
            .offset(y:configuration.isPressed ? 4 : 0).padding(.bottom,5)
    }
}
