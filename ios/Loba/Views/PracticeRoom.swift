import SwiftUI

/// A single featured activity followed by three short, tappable shelves.
enum PracticeShelf: CaseIterable {
    case games, voice, words

    var name: String {
        switch self {
        case .games: L("Jeux", "Games")
        case .voice: L("Voix et écoute", "Listen & speak")
        case .words: L("Mes mots", "My words")
        }
    }
}

enum PracticeActivity: String, CaseIterable {
    case runner, beats, heritage, mandombe, gemQuest, river, wires, hunt, map, numbers, guess, radio, call, listen, books, review, phrase

    var illustration: Image { GameArt.image(self == .heritage ? "books" : rawValue) }

    var palette: (surface: Color, edge: Color) {
        let tone:TileTone = switch self {
        case .runner, .hunt, .call, .review: .mint
        case .river, .map, .phrase: .blue
        case .mandombe, .numbers, .radio: .gold
        case .guess, .listen, .gemQuest: .lilac
        case .heritage, .books, .wires: .peach
        case .beats: .dusk
        }
        return tone.colors
    }
}

struct PracticeMenu {
    let lingala: Bool
    let live: Bool
    let mix: RadioMix?
    let seen: Bool
    let voice: Bool
    let canListen: Bool
    let due: Int
    let saved: Int
    let huntStars: Int
    let numberStars: Int
    let mapStars: Int

    var shelves: [PracticeShelf] { lingala ? PracticeShelf.allCases : [.games, .words] }

    var featured: PracticeActivity? { lingala ? .beats : (mix == nil ? nil : .radio) }

    func activities(_ shelf: PracticeShelf) -> [PracticeActivity] {
        switch shelf {
        case .games: return lingala ? [.runner, .heritage, .mandombe, .gemQuest, .river, .wires, .hunt, .map, .numbers, .guess] : [.runner, .heritage, .mandombe, .gemQuest, .river, .wires, .hunt, .map, .guess]
        case .voice:
            var list: [PracticeActivity] = []
            if mix != nil && featured != .radio { list.append(.radio) }
            if lingala { list.append(.call) }
            list.append(.listen)
            if lingala { list.append(.books) }
            return list
        case .words: return lingala ? [.review, .phrase] : [.review, .listen, .phrase]
        }
    }

    func title(_ activity: PracticeActivity) -> String {
        switch activity {
        case .beats: "Kapi Beats"
        case .heritage: L("Histoire et cultures", "History & culture")
        case .mandombe: L("Académie Mandombe", "Mandombe Academy")
        case .gemQuest: "Gem Quest"
        case .runner: "Kapi Run"
        case .river: L("Fleuve Congo", "Congo River")
        case .wires: L("Mots reliés", "Word Wires")
        case .hunt: L("Mots mêlés", "Word hunt")
        case .map: L("Carte du Congo", "Congo map")
        case .numbers: L("Chiffres et couleurs", "Count & colour")
        case .guess: L("Devine le mot", "Guess the word")
        case .radio: "Kapi Radio"
        case .call: live ? L("Avec Kapi", "With Kapi") : L("Appeler Kapi", "Call Kapi")
        case .listen: L("Écoute", "Listening")
        case .books: L("Livres illustrés", "Storybooks")
        case .review: L("Révision intelligente", "Smart review")
        case .phrase: L("Mon carnet", "My phrasebook")
        }
    }

    func enabled(_ activity: PracticeActivity) -> Bool {
        switch activity {
        case .review: seen
        case .listen: canListen
        default: true
        }
    }

    func stars(_ activity: PracticeActivity) -> Int {
        switch activity {
        case .hunt: huntStars
        case .map: mapStars
        case .numbers: numberStars
        default: 0
        }
    }

    func detail(_ activity: PracticeActivity) -> String {
        switch activity {
        case .beats: return L("Crée un morceau en lingala.", "Build a song in Lingala.")
        case .heritage: return L("Explore la RDC en famille.", "Explore the DRC together.")
        case .mandombe: return L("Trace, lis et compose des phrases.", "Trace, read and build sentences.")
        case .gemQuest: return L("Aligne trois pierres pour découvrir un mot.", "Match three gems to reveal a word.")
        case .runner: return L("Traverse Kinshasa en 2184 et ouvre les portes.", "Race through Kinshasa in 2184 and unlock the gates.")
        case .river: return L("Six niveaux sur le fleuve.", "Six levels on the river.")
        case .wires: return L("Relie les lettres ou les mots.", "Connect letters or words.")
        case .hunt: return L("Retrouve les mots cachés.", "Find the hidden words.")
        case .map: return L("Replace les 26 provinces.", "Place all 26 provinces.")
        case .numbers: return L("Fais les courses avec Kapi.", "Shop with Kapi in Lingala.")
        case .guess: return L("Jouez à deux.", "Play with a partner.")
        case .radio:
            if mix?.finished == true { return L("Réécouter le mix", "Replay today’s mix") }
            if (mix?.turn ?? 0) > 0 { return L("Reprendre le mix", "Resume your mix") }
            return L("Les 3 mots du jour", "Today’s 3 words")
        case .call: return live ? L("Parole et récits", "Chat & stories") : L("Dialogues guidés", "Guided calls")
        case .listen:
            if !voice { return L("Active la voix.", "Turn on voice audio.") }
            return canListen ? L("Tends l’oreille", "Train your ear") : L("Il faut 4 mots enregistrés.", "Needs 4 recorded words.")
        case .books: return L("Lis et écoute", "Read along")
        case .review:
            if !seen { return L("Termine une leçon pour commencer.", "Finish a lesson to unlock.") }
            if due == 0 { return L("À jour ! Rejoue quand tu veux.", "All caught up! Practise again.") }
            if due == 1 { return L("1 mot à revoir", "1 word to review") }
            return L("\(due) mots à revoir", "\(due) words to review")
        case .phrase:
            if saved == 0 { return L("Garde tes mots et tes phrases.", "Save words and phrases.") }
            if saved == 1 { return L("1 entrée enregistrée", "1 entry saved") }
            return L("\(saved) entrées enregistrées", "\(saved) entries saved")
        }
    }
}

struct PracticePress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var still
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: !still && configuration.isPressed ? 3 : 0)
            .scaleEffect(!still && configuration.isPressed ? 0.978 : 1)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(still ? nil : .spring(duration: 0.17), value: configuration.isPressed)
    }
}

struct PracticeRoom: View {
    let menu: PracticeMenu
    @Binding var shelf: PracticeShelf
    let open: (PracticeActivity) -> Void
    @Namespace private var track
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 15) {
            HStack(spacing: 8) {
                Text(L("Pratique","Practice")).font(.display(32)).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                HStack(spacing: 5) {
                    Art(name: "heart", size: 18).accessibilityHidden(true)
                    Text(L("Aucun cœur perdu", "No hearts lost")).font(.text(14,.heavy)).foregroundStyle(Color.ink2)
                }.fixedSize(horizontal:false, vertical:true).multilineTextAlignment(.trailing)
            }
            LeagueEntry()
            if let featured = menu.featured {
                Button { play(featured) } label: {
                    PracticeSpotlight(title:menu.title(featured), detail:menu.detail(featured))
                }
                .buttonStyle(PracticePress())
                .accessibilityLabel(menu.title(featured)).accessibilityHint(menu.detail(featured))
            }
            selector
            let activities = menu.activities(currentShelf)
            Grid(horizontalSpacing: 14, verticalSpacing: 15) {
                if currentShelf == .words || typeSize.isAccessibilitySize {
                    ForEach(activities, id: \.self) { activity in
                        tile(activity, wide:true)
                    }
                } else {
                    ForEach(Array(stride(from: 0, to: activities.count, by: 2)), id: \.self) { index in
                        if index + 1 < activities.count {
                            GridRow {
                                tile(activities[index])
                                tile(activities[index+1])
                            }
                        } else {
                            tile(activities[index],wide:true)
                        }
                    }
                }
            }
            .id(currentShelf)
            .transition(still ? .identity : .opacity)
        }
        .buttonStyle(PracticePress()).foregroundStyle(Color.ink)
        .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 38)
        .frame(maxWidth:600).frame(maxWidth:.infinity)
    }

    private func play(_ item: PracticeActivity) {
        Haptic.tap()
        open(item)
    }

    private var currentShelf: PracticeShelf { menu.shelves.contains(shelf) ? shelf : .words }

    private var selector: some View {
        HStack(spacing: 3) {
            ForEach(menu.shelves,id: \.self) { item in
                let picked = item == currentShelf
                Button {
                    guard !picked else { return }
                    Haptic.tap()
                    withAnimation(still ? nil : .spring(duration:0.26,bounce:0.12)) { shelf = item }
                } label: {
                    Text(item.name).font(.text(16,.heavy))
                        .multilineTextAlignment(.center).lineLimit(typeSize >= .xxLarge ? 2 : 1).minimumScaleFactor(0.78)
                        .foregroundStyle(picked ? Color(hex:"462584") : Color.ink2)
                        .fixedSize(horizontal:false,vertical:true)
                        .frame(minWidth:item == .voice ? 120 : 0,maxWidth:.infinity,minHeight:44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment:.bottom) {
                    if picked {
                        Capsule().fill(Color(hex:"5930A0")).frame(height:4)
                            .matchedGeometryEffect(id:"underline",in:track)
                    }
                }
                .accessibilityAddTraits(picked ? .isSelected : [])
            }
        }
        .background(alignment:.bottom) { Capsule().fill(Color.line).frame(height:2) }
    }

    private func tile(_ activity: PracticeActivity, wide: Bool = false) -> some View {
        let active = menu.enabled(activity)
        let earned = menu.stars(activity)
        let tone = activity.palette
        let outline = RoundedRectangle(cornerRadius:22,style:.continuous)
        let art = Color.clear.aspectRatio(160.0/88.0, contentMode: .fit)
            .overlay {
                let image = activity.illustration.resizable().interpolation(.high)
                if activity == .gemQuest {
                    image.scaledToFit().clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    image.aspectRatio(160.0/88.0, contentMode: .fit)
                }
            }.accessibilityHidden(true)
        let title = Text(menu.title(activity)).font(.display(19))
            .fixedSize(horizontal:false,vertical:true)
        let subtitle = Text(menu.detail(activity)).font(.text(14,.bold))
            .foregroundStyle(Color.ink2).fixedSize(horizontal:false,vertical:true)
        return Button { play(activity) } label: {
            Group {
                if wide {
                    HStack(spacing: 8) {
                        art.frame(width:typeSize.isAccessibilitySize ? 70 : 100)
                        VStack(alignment:.leading, spacing:4) { title; subtitle }
                            .multilineTextAlignment(.leading).frame(maxWidth:.infinity,alignment:.leading)
                        Image(systemName:active ? "chevron.right" : "lock.fill")
                            .font(.system(size:16,weight:.heavy)).accessibilityHidden(true)
                    }.padding(.leading,6).padding(.trailing,16).padding(.vertical,16)
                        .frame(minHeight:108)
                } else {
                    VStack(spacing: 3) {
                        art.frame(maxWidth:currentShelf == .voice ? 128 : 177).padding(.horizontal, 6)
                        title.minimumScaleFactor(0.84).lineLimit(2).padding(.horizontal,7)
                        if currentShelf == .voice { subtitle.padding(.horizontal,6) }
                    }
                    .multilineTextAlignment(.center)
                    .padding(.top,9).padding(.bottom,13)
                    .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.top)
                }
            }
            .background {
                outline.fill(tone.edge).offset(y:4)
                outline.fill(tone.surface)
                outline.strokeBorder(tone.edge.opacity(0.8),lineWidth:1.5)
            }
            .overlay(alignment:.topTrailing) {
                if earned > 0 {
                    HStack(spacing:2) {
                        Art(name:"star",size:15)
                        Text("\(earned)").font(.text(13,.black))
                    }
                    .padding(.horizontal,6).padding(.vertical,3)
                    .background(Color.paper,in:Capsule()).offset(x:3,y:-5)
                } else if !active && !wide {
                    Image(systemName:"lock.fill").font(.system(size:13,weight:.bold)).padding(10)
                }
            }
            .contentShape(outline)
        }
        .disabled(!active).saturation(active ? 1 : 0.3)
        .accessibilityLabel(menu.title(activity))
        .accessibilityValue(earned > 0 ? L("\(earned) étoiles", "\(earned) stars") : "")
        .accessibilityHint(menu.detail(activity))
        .accessibilityIdentifier("practice."+activity.rawValue)
    }
}

private struct PracticeSpotlight: View {
    let title: String
    let detail: String
    @Environment(\.dynamicTypeSize) private var typeSize
    private let shape = RoundedRectangle(cornerRadius:26,style:.continuous)

    var body: some View {
        HStack(spacing:0) {
            VStack(alignment:.leading,spacing:5) {
                Text(title).font(.display(30)).foregroundStyle(Color(hex:"FFF6D9"))
                    .minimumScaleFactor(0.78).lineLimit(typeSize >= .xxLarge ? 2 : 1)
                Text(detail).font(.text(15,.bold)).foregroundStyle(.white)
                    .fixedSize(horizontal:false,vertical:true)
                HStack(spacing:7) {
                    Image(systemName:"play.fill").font(.system(size:14,weight:.bold))
                    Text(L("Jouer","Play")).font(.display(18))
                }.foregroundStyle(Color(hex:"2C1846"))
                    .padding(.horizontal,22).frame(minHeight:39)
                    .background {
                        Capsule().fill(Color(hex:"D77B21")).offset(y:3)
                        Capsule().fill(Color(hex:"FFD55C"))
                    }.padding(.top,9)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth:.infinity,alignment:.leading)
            .padding(.leading,18).padding(.vertical,18)
            Color.clear.frame(maxWidth:.infinity).frame(height:1)
        }
        .frame(minHeight:168)
        .background {
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                let portraitWidth = min(w * 0.50, h * 0.99)
                ZStack(alignment:.bottomTrailing) {
                    Image.radioKinshasa.resizable().scaledToFill()
                        .frame(width:w,height:h).clipped()
                        .overlay(LinearGradient(stops:[
                            .init(color:Color(hex:"291552"),location:0.01),
                            .init(color:Color(hex:"35176D").opacity(0.95),location:0.34),
                            .init(color:Color(hex:"38165C").opacity(0.0),location:0.74)],
                            startPoint:.leading,endPoint:.trailing))
                    beatPortrait.resizable().interpolation(.high).scaledToFit()
                        .frame(width:portraitWidth,height:portraitWidth*1.5,alignment:.top)
                        .position(x:w*0.76,y:max(h*0.075,h-portraitWidth*1.25)+portraitWidth*0.75)
                    Image(systemName:"music.note").font(.system(size:20,weight:.black))
                        .foregroundStyle(Color(hex:"FFDB5B")).rotationEffect(.degrees(-17))
                        .position(x:w*0.52,y:h*0.47)
                    Image(systemName:"music.quarternote.3").font(.system(size:18,weight:.bold))
                        .foregroundStyle(Color(hex:"89F6D7")).rotationEffect(.degrees(10))
                        .position(x:w*0.94,y:h*0.42)
                    PracticeDeck().frame(width:min(268,w*0.565),height:min(44,h*0.24))
                        .rotationEffect(.degrees(w > 430 ? -2.5 : -4),anchor:.leading)
                        .offset(x:10,y:14)
                }.frame(width:w,height:h).clipped()
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color(hex:"351953"),lineWidth:1.5))
        .background(shape.fill(Color(hex:"271543")).offset(y:4))
        .contentShape(shape)
    }
}

/// Keep motion confined to the mixer. No audio starts on this screen.
private struct PracticeDeck: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.scenePhase) private var phase
    var body: some View {
        let active = !still && phase == .active
        HStack(spacing: 5) {
            platter
            TimelineView(.animation(minimumInterval:1/15,paused:!active)) { frame in
                let t = active ? frame.date.timeIntervalSinceReferenceDate * 5.86 : 0
                HStack(alignment:.bottom,spacing:2) {
                    ForEach(0..<7,id:\.self) { i in
                        Capsule().fill(i.isMultiple(of:2) ? Color(hex:"FFE275") : Color(hex:"6DFBD4"))
                            .frame(width:3,height:4+10*abs(sin(t+Double(i)*0.79)))
                    }
                }.frame(height:15,alignment:.bottom).padding(4)
                    .background(Color(hex:"170C32"),in:RoundedRectangle(cornerRadius:5))
            }
            platter
        }
        .padding(.horizontal,8).frame(maxWidth:.infinity,maxHeight:.infinity)
        .background(LinearGradient(colors:[Color(hex:"B17CF5"),Color(hex:"623596"),Color(hex:"271543")],startPoint:.top,endPoint:.bottom),
                    in:RoundedRectangle(cornerRadius:11))
    }
    private var platter: some View {
        Color.clear.overlay {
            GeometryReader { g in
                RadioRecord(playing:false).overlay(Circle().stroke(Color(hex:"FFCC4B"),lineWidth:2.5))
                    .frame(width:g.size.width,height:g.size.width).scaleEffect(x:1,y:0.34)
                    .position(x:g.size.width/2,y:g.size.height*0.43)
            }
        }
    }
}
