import SwiftUI

private let radioInk = Color(hex: "241540")
private let radioGold = Color(hex: "FFD260")
private let radioCream = Color(hex: "FFF7E7")
private let radioMint = Color(hex: "84F1CF")

extension Image {
    // The skyline ships as a standalone PNG, outside Assets.xcassets.
    static let radioKinshasa: Image = {
        guard let url = Bundle.main.url(forResource: "radio-kinshasa", withExtension: "png"),
              let skyline = UIImage(contentsOfFile: url.path) else { return Image("radio-kinshasa") }
        return Image(uiImage: skyline)
    }()
}

struct RadioRecord: View {
    let playing: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            TimelineView(.animation(minimumInterval: 1/30, paused: !playing || still)) { tick in
                ZStack {
                    Circle().fill(AngularGradient(colors: [Color(hex:"130A28"), Color(hex:"50416F"), Color(hex:"130A28"),
                        Color(hex:"130A28"), Color(hex:"51406B"),Color(hex:"130A28")], center:.center))
                    ForEach(1...7, id: \.self) { i in
                        Circle().stroke(.white.opacity(0.15), lineWidth: max(0.5,size/230)).padding(size * CGFloat(i) * 0.035)
                    }
                    Circle().fill(radioGold).padding(size*0.272)
                    Circle().fill(Color(hex:"E65452")).padding(size*0.307)
                    Circle().fill(radioInk).padding(size*0.45)
                }.rotationEffect(.degrees(playing && !still ? tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3)*120 : 0))
            }.frame(width:size,height:size).overlay(Circle().stroke(.white.opacity(0.26), lineWidth:1))
        }.aspectRatio(1, contentMode:.fit).accessibilityHidden(true)
    }
}

struct RadioBanner: View {
    let mix: RadioMix
    var body: some View {
        HStack(spacing: 12) {
            RadioRecord(playing:false).frame(width: 48,height:48)
            VStack(alignment: .leading, spacing: 2) {
                Text("Kapi Radio").font(.display(23))
                    .lineLimit(1).minimumScaleFactor(0.75)
                Text(mix.finished ? L("Réécouter le mix", "Replay today’s mix") :
                        mix.turn > 0 ? L("Reprendre le mix", "Resume your mix") : L("3 mots du jour", "Your 3 words today"))
                    .font(.text(14, .bold)).foregroundStyle(radioInk.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName:"play.fill").font(.system(size:18,weight:.heavy)).foregroundStyle(.white)
                .frame(width:42,height:42).background(radioInk,in:Circle())
        }
        .foregroundStyle(radioInk).padding(.horizontal,16).padding(.vertical,12)
        .background {
            // Keep the raised edge behind the card so the text and icons draw only once.
            let card = RoundedRectangle(cornerRadius: 26)
            card.fill(radioInk).offset(y: 4)
            card.fill(radioGold)
            card.strokeBorder(radioInk, lineWidth: 2)
        }
        .contentShape(Rectangle())
    }
}

struct RadioLaunch: Identifiable {
    let id = UUID()
    let mix: RadioMix
    let owner: String
}

struct KapiRadio: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var mix: RadioMix
    let key: String
    @State private var choice: Int?
    @State private var next: RadioMix?
    @State private var playing = false
    @State private var failed = false
    @State private var token = UUID()
    init(mix: RadioMix, key: String) {
        _mix = State(initialValue: mix)
        self.key = key
    }
    private func stop() {
        token = UUID()
        playing = false
        Voice.stop()
    }
    private func speak(_ word: Word, automatic: Bool = false) {
        stop()
        let request = token
        if automatic && (!store.state.voice || BackgroundMusic.shared.mutedAll) { return }
        failed = false
        playing = true
        Voice.say(word, automatic: automatic, localClip: mix.clip(word)) { success in
            guard request == token else { return }
            playing = false
            failed = !success
        }
    }
    private func choose(_ index: Int) {
        guard choice == nil, let target = mix.target else { return }
        stop()
        var after = mix
        guard after.answer(index) else { return }
        store.keepRadio(&after,key:key)
        next = after
        choice = index
        if index == target { Haptic.success(); Sfx.play(.correct, mix.turn+1) }
        else { Haptic.error(); Sfx.play(.wrong) }
    }
    private func canPlay(_ word: Word) -> Bool { mix.clip(word) != nil || word.audio != nil }
    var body: some View {
        ZStack {
            Color(hex:"1E0C49").ignoresSafeArea()
            GeometryReader { g in
                Image.radioKinshasa.resizable().scaledToFill()
                    .frame(width:g.size.width,height:g.size.height,alignment:.center).clipped()
                    .overlay(LinearGradient(colors:[.black.opacity(0.16), Color(hex:"251059").opacity(0.25), Color(hex:"190935")],startPoint:.top,endPoint:.bottom))
            }.ignoresSafeArea()
            VStack(spacing: 8) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName:"xmark").font(.system(size:17,weight:.heavy)).frame(width:44,height:44)
                            .background(.white.opacity(0.14),in:Circle())
                    }.accessibilityLabel(L("Fermer","Close"))
                    Spacer()
                    Text("Kapi Radio").font(.display(25))
                    Spacer()
                    Image(systemName:"waveform").font(.system(size:22,weight:.heavy)).foregroundStyle(radioGold).frame(width:44)
                }.foregroundStyle(.white)
                ScrollView {
                    if let target = mix.target {
                        let word = mix.words[target]
                        VStack(spacing:16) {
                            Text(mix.reverse ? L("RAPPEL", "REMIX") + "  /  0\(mix.turn-2)" : L("PISTE","TRACK") + "  0\(mix.turn+1)  /  03")
                                .font(.text(13,.heavy)).tracking(1.8).foregroundStyle(radioMint)
                            HStack(spacing:6) {
                                ForEach(0..<3,id:\.self) { i in
                                    Capsule().fill(i < mix.turn ? radioMint : i == target ? radioGold : .white.opacity(0.23)).frame(height:5)
                                }
                            }.frame(width:136)
                            Button { speak(word) } label: {
                                ZStack {
                                    RadioRecord(playing:playing).frame(width:134,height:134)
                                    if canPlay(word) && (!mix.reverse || choice != nil) {
                                        Image(systemName:playing ? "waveform" : "speaker.wave.2.fill")
                                            .font(.system(size:21,weight:.bold)).foregroundStyle(radioInk)
                                            .frame(width:48,height:48).background(radioGold,in:Circle())
                                    }
                                }.shadow(color:.black.opacity(0.25),radius:9,y:6)
                            }.disabled(!canPlay(word) || (mix.reverse && choice == nil))
                                .accessibilityLabel(L("Réécouter","Play again"))
                            Text(mix.reverse ? word.meaning(mix.ui) : word.term)
                                .font(.display(36)).foregroundStyle(.white).multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
                            if failed { Text(L("Audio indisponible. Continue avec le texte.", "Audio unavailable. You can still read along.")).font(.text(15)).foregroundStyle(.white) }
                            VStack(spacing:10) {
                                Text(mix.reverse ? L("Comment le dire ?", "How do you say it?") : L("Qu’est-ce que ça veut dire ?", "What does it mean?"))
                                    .font(.text(18,.heavy)).foregroundStyle(radioInk).padding(.bottom,2)
                                ForEach(mix.order,id:\.self) { i in
                                    let correct = choice != nil && i == target
                                    let wrong = choice == i && i != target
                                    Button { choose(i) } label: {
                                        HStack {
                                            Text(mix.reverse ? mix.words[i].term : mix.words[i].meaning(mix.ui))
                                                .font(.text(18,.heavy)).multilineTextAlignment(.leading).fixedSize(horizontal:false,vertical:true)
                                            Spacer()
                                            Image(systemName:correct ? "checkmark.circle.fill" : wrong ? "xmark.circle.fill" : "circle")
                                        }.foregroundStyle(radioInk).padding(15).frame(minHeight:56)
                                            .background(correct ? radioMint : wrong ? Color(hex:"FFC4BB") : .white,in:RoundedRectangle(cornerRadius:18))
                                            .overlay(RoundedRectangle(cornerRadius:18).stroke(radioInk.opacity(0.18),lineWidth:1.6))
                                    }.buttonStyle(.plain).disabled(choice != nil)
                                }
                                if let choice {
                                    Text(choice == target ? (mix.reverse ? L("Retrouvé !","You got it back!") : L("Bien joué !","You got it!")) :
                                            mix.reverse ? L("À revoir ensemble.","Keep this one for review.") : L("Ce mot reviendra à l’envers.", "This word will come back in reverse."))
                                        .font(.text(15,.heavy)).foregroundStyle(radioInk).multilineTextAlignment(.center)
                                }
                            }.padding(17).background(radioCream,in:RoundedRectangle(cornerRadius:28))
                        }.id(mix.turn).padding(.vertical,10)
                    } else { recap }
                }.scrollIndicators(.hidden).id(mix.turn)
                if let next {
                    Button(next.finished ? L("Mes résultats","See results") : L("Continuer","Continue")) {
                        stop(); failed = false; choice = nil; self.next = nil
                        withAnimation(still ? nil : .easeOut(duration:0.22)) { mix = next }
                    }.buttonStyle(.chunky(.green))
                } else if mix.finished {
                    Button(L("Terminer","Done")) { dismiss() }.buttonStyle(.chunky(.green))
                }
            }.padding(.horizontal,20).padding(.bottom,12).frame(maxWidth:540)
        }
        .task(id: mix.turn) {
            guard let target = mix.target, !mix.reverse, canPlay(mix.words[target]) else { return }
            do { try await Task.sleep(for:.milliseconds(280)) } catch { return }
            if choice == nil && phase == .active && !playing { speak(mix.words[target],automatic:true) }
        }
        .task(id: choice) {
            guard mix.reverse, choice != nil, let target = mix.target, canPlay(mix.words[target]) else { return }
            do { try await Task.sleep(for:.milliseconds(380)) } catch { return }
            if phase == .active && !playing { speak(mix.words[target],automatic:true) }
        }
        .onChange(of:store.radioKey) { _,value in if value != key { dismiss() } }
        .onChange(of:phase) { _,value in if value != .active { stop() } }
        .onDisappear { stop() }
    }
    private var recap: some View {
        VStack(spacing:16) {
            RadioRecord(playing:playing).frame(width:126,height:126)
            Text(L("Mix terminé !","Mix complete!")).font(.display(34)).foregroundStyle(.white)
            Text(L("\(mix.firstPass)/3 du premier coup", "\(mix.firstPass)/3 on the first try") + (mix.rescued > 0 ? L(" · \(mix.rescued) rattrapé(s)", " · \(mix.rescued) recovered") : ""))
                .font(.text(17,.heavy)).foregroundStyle(.white)
            if let xp = mix.draft.earned { Text(L("Aujourd’hui +\(xp) XP","Today +\(xp) XP")).font(.display(23)).foregroundStyle(radioGold) }
            ForEach(mix.words,id:\.term) { w in
                Button { speak(w) } label: {
                    HStack {
                        VStack(alignment:.leading) {
                            Text(w.term).font(.display(22))
                            Text(w.meaning(mix.ui)).font(.text(16))
                        }.multilineTextAlignment(.leading)
                        Spacer()
                        if canPlay(w) { Image(systemName:"speaker.wave.2.fill") }
                    }.padding(16).foregroundStyle(radioInk).background(radioCream,in:RoundedRectangle(cornerRadius:20))
                }.buttonStyle(.plain).disabled(!canPlay(w))
            }
        }.padding(.top,16)
    }
}
