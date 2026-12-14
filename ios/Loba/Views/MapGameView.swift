import SwiftUI

/// Mboka na biso ("our country"): the map of the DRC as a puzzle, a quiz, an atlas and a little book.
struct MapGameView: View {
    enum Screen: Equatable { case hub, passport, puzzle(String, first:String? = nil), quiz([String]), atlas, book }
    @Environment(\.dismiss) private var dismiss
    @State private var screen: Screen = .hub

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { if screen == .hub { dismiss() } else { go(.hub) } } label: {
                    Image(systemName: screen == .hub ? "xmark" : "chevron.left").font(.system(size: 17, weight: .heavy)).foregroundStyle(Color.ink)
                        .frame(width: 42, height: 42).background(RoundedRectangle(cornerRadius: 13).fill(Color.surface))
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("Mboka na biso").font(.display(20)).lineLimit(1).minimumScaleFactor(0.69).foregroundStyle(Color.ink)
                    Text(L("Carte de la RDC", "DR Congo map")).font(.text(13, .bold)).foregroundStyle(Color.ink2)
                }
                Spacer(minLength:0)
                UiSwitch()
            }
            .padding(.horizontal, 16).padding(.vertical, 8)

            switch screen {
            case .hub: MapHub(go: go)
            case .passport: MapPassport(go:go)
            case .puzzle(let level,let first): MapPuzzle(level:level,first:first,go:go).id(level)
            case .quiz(let ids): MapQuiz(ids: ids, go: go).id(ids)
            case .atlas: MapAtlas()
            case .book: MapBook()
            }
        }
        .readable(Tablet.shared.wide ? 1240 : 720)
        .background(RaffiaGround())
        .onAppear {
            Sfx.prepareMap()
            #if DEBUG
            if let level = UserDefaults.standard.string(forKey: "maplevel") { screen = ["atlas": .atlas, "book": .book, "quiz": .quiz(Array(DRC.shared.ids.shuffled().prefix(8)))][level] ?? .puzzle(level) }
            #endif
        }
    }

    private func go(_ next: Screen) {
        Sfx.play(.whoosh)
        withAnimation(.easeInOut(duration: 0.25)) { screen = next }
    }
}

// MARK: - The map

enum MapTone { case placed, slot, quiet, hint, right, wrong, open }

/// The country drawn in one canvas: satellite image, a veil over the neighbours, then each province in its tone.
struct MapCanvas: View {
    var window: CGRect = DRC.shared.whole
    var outlines = true
    var satellite = false
    var labels: Set<String> = []
    let tone: (String) -> MapTone
    var onTap: ((String?) -> Void)?
    private let drc = DRC.shared

    var body: some View {
        let pulsing = drc.ids.contains { tone($0) == .hint }
        GeometryReader { geo in
            let scale = geo.size.width / window.width
            TimelineView(ambient(paused: !pulsing)) { timeline in
                let beat = pulsing ? (sin(timeline.date.timeIntervalSinceReferenceDate * 6) + 1) / 2 : 0
                Canvas { ctx, size in
                    ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: "0d2a45")))
                    var map = ctx
                    map.scaleBy(x: scale, y: scale)
                    map.translateBy(x: -window.minX, y: -window.minY)
                    var country = Path()
                    for id in drc.ids { country.addPath(drc.paths[id]!) }
                    if satellite, let picture = Satellite.shared.image {
                        map.draw(Image(uiImage: picture), in: drc.whole)
                        var outside = Path(drc.whole)
                        outside.addPath(country)
                        var veil = map
                        veil.clip(to: outside, style: FillStyle(eoFill: true))
                        veil.fill(Path(drc.whole), with: .color(.white.opacity(0.62)))
                        veil.stroke(country, with: .color(.white), style: StrokeStyle(lineWidth: 7 * window.width / 640, lineJoin: .round))
                    } else {
                        map.draw(Journey.image("relief"),in:drc.whole)
                    }
                    let line = 2.0 * window.width / 640
                    for id in drc.ids {
                        let path = drc.paths[id]!, color = drc.color(id)
                        switch tone(id) {
                        case .placed: map.fill(path, with: .color(color.opacity(satellite ? 0.60 : 0.91))); map.stroke(path, with: .color(.white), lineWidth: line)
                        case .right: map.fill(path, with: .color(.leaf)); map.stroke(path, with: .color(.white), lineWidth: line)
                        case .wrong: map.fill(path, with: .color(.coral)); map.stroke(path, with: .color(.white), lineWidth: line)
                        case .hint: map.fill(path, with: .color(Color.sun.opacity(0.5 + beat * 0.4))); map.stroke(path, with: .color(.sun), lineWidth: line * 2.4)
                        case .quiet: map.fill(path, with: .color(Color(hex:"64442f").opacity(0.42))); map.stroke(path, with: .color(.white.opacity(0.7)), lineWidth: line)
                        case .open: map.stroke(path, with: .color(Color(hex:"875026")), lineWidth: line)
                        case .slot:
                            if outlines { map.fill(path, with: .color(.white.opacity(0.14))); map.stroke(path, with: .color(Color(hex:"875026").opacity(0.90)), lineWidth: line) }
                        }
                    }
                    for id in labels {
                        let p = drc.province(id)
                        let at = CGPoint(x: (p.centre.x - window.minX) * scale, y: (p.centre.y - window.minY) * scale)
                        let text = Text(p.name).font(.display(max(11, 15 * scale * window.width / 640)))
                        for (dx, dy) in [(-1.0, 0.0), (1, 0), (0, -1), (0, 1), (-0.7, -0.7), (0.7, 0.7), (-0.7, 0.7), (0.7, -0.7)] {
                            ctx.draw(text.foregroundStyle(Color(hex: "14203a").opacity(0.8)), at: CGPoint(x: at.x + dx * 1.4, y: at.y + dy * 1.4))
                        }
                        ctx.draw(text.foregroundStyle(.white), at: at)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { location in
                onTap?(drc.province(at: CGPoint(x: window.minX + location.x / scale, y: window.minY + location.y / scale)))
            }
        }
        .aspectRatio(window.width / window.height, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .allowsHitTesting(onTap != nil)
    }
}

/// One province as a puzzle piece.
struct PieceShape: View {
    let id: String
    var body: some View {
        let p = DRC.shared.province(id), box = p.bounds
        GeometryReader { geo in
            let scale = min(geo.size.width / box.width, geo.size.height / box.height)
            let path = DRC.shared.paths[id]!
                .applying(CGAffineTransform(translationX: -box.minX, y: -box.minY))
                .applying(CGAffineTransform(scaleX: scale, y: scale))
                .applying(CGAffineTransform(translationX: (geo.size.width - box.width * scale) / 2, y: (geo.size.height - box.height * scale) / 2))
            path.fill(DRC.shared.color(id))
            path.stroke(.white, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        }
    }
}

/// An iPad on its side: the map on the left, as large as the height allows, and everything else beside it.
private struct MapSplit<Map: View, Side: View>: View {
    var window: CGRect = DRC.shared.whole
    @ViewBuilder var map: Map
    @ViewBuilder var side: Side
    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 8) { map }.frame(width: min(geo.size.width * 0.58, (geo.size.height - 28) * window.width / window.height))
                side.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, 16).padding(.bottom, 8)
    }
}

private struct MapStars: View {
    let n: Int
    var size: CGFloat = 20
    var body: some View {
        HStack(spacing: 2) { ForEach(0..<3, id: \.self) { i in Art(name: "star", size: size).saturation(i < n ? 1 : 0).opacity(i < n ? 1 : 0.28) } }
    }
}

private struct FactCard: View {
    let p: Province
    var full = false
    @Environment(AppStore.self) private var store
    var body: some View {
        let ui = store.state.ui, tint = DRC.shared.color(p.id)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Journey.image(DRC.shared.region(of:p.id).id).resizable().scaledToFit().frame(width:66,height:60).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(p.name).font(.display(23)).foregroundStyle(Color.ink)
                    HStack(spacing: 6) {
                        Text(L("Chef-lieu", "Capital")).font(.text(12, .heavy)).textCase(.uppercase).foregroundStyle(Color.muted)
                        Text(p.capital).font(.text(16, .heavy)).foregroundStyle(Color.ink)
                    }
                }
            }
            Text(p.fact(ui)).font(.text(16, .bold)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            row(L("Une langue locale", "A local language"), p.language.capitalized)
            if full {
                row(L("Peuples", "Peoples"), p.peoples.joined(separator: ", "))
                row(L("Superficie", "Area"), "\(p.area.formatted(.number.locale(Locale(identifier: ui.rawValue)))) km²")
                row(L("Ancienne province", "Former province"), p.former)
                row(L("Voisins", "Neighbours"), p.borders.isEmpty ? L("aucun", "none") : p.borders.joined(separator: ", "))
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).card(selected: true, tint: tint)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label).font(.text(13, .heavy)).foregroundStyle(Color.muted).frame(width: 124, alignment: .leading)
            Text(value).font(.text(14, .bold)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Mboka na biso

/// Coordinates on the 640 × 540 board. Keep the illustrated stops separate from
/// the north-up province shapes used to judge puzzle answers.
private enum Journey {
    static let marks: [String: CGPoint] = [
        "ouest": .init(x: 202,y: 296), "equateur": .init(x: 281,y: 157),
        "nord-est": .init(x: 411,y: 111), "est": .init(x: 471,y: 239),
        "centre": .init(x: 317,y: 318), "sud-est": .init(x: 412,y: 440)
    ]
    static let models:[String:CGPoint] = [
        "ouest": .init(x:148,y:217), "equateur": .init(x:242,y:104),
        "nord-est": .init(x:476,y:73), "est": .init(x:523,y:209),
        "centre": .init(x:341,y:256), "sud-est": .init(x:456,y:385)
    ]
    static let pictures = NSCache<NSString,UIImage>()
    static func image(_ name: String) -> Image {
        let key = name as NSString
        if let value = pictures.object(forKey: key) { return Image(uiImage:value) }
        let file = name == "wires-kapi" ? name : "mboka_" + name.replacingOccurrences(of:"-",with:"_")
        guard let url = Bundle.main.url(forResource:file,withExtension:"png"),
              let value = UIImage(contentsOfFile:url.path) else { return GameArt.image("map") }
        pictures.setObject(value,forKey:key)
        return Image(uiImage:value)
    }
    static func caption(_ id: String) -> String {
        switch id {
        case "ouest": L("De Kinshasa à l’Atlantique","Kinshasa to the Atlantic")
        case "equateur": L("En pirogue sur le fleuve","By canoe on the Congo")
        case "nord-est": L("Les okapis de l’Ituri","Okapis of Ituri")
        case "est": L("Les volcans du Kivu","Volcanoes of Kivu")
        case "centre": L("Les tissus du Kasaï","Raffia art of Kasaï")
        case "sud-est": L("Les chutes de la Lofoï","Lofoi Falls")
        default: L("Carte du Congo","Congo map")
        }
    }
}

/// A narrow moving layer below the land. The waves, hull and taps all use board units.
private struct RiverTraffic: View {
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(ambient(paused:still)) { timeline in
            let t = still ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context,size in
                context.scaleBy(x:size.width/640,y:size.height/540)
                let x=245 + 48*sin(t*0.44)
                let y=489 + 2.4*sin(t*2.6)
                for i in 0..<4 {
                    let phase = t*3 + Double(i)*1.57
                    let w = 94 + 18*cos(phase)
                    let frame=CGRect(x:x-w*0.5-8,y:y+14+Double(i)*4,width:w,height:2.6)
                    context.fill(Path(ellipseIn:frame),with:.color(.white.opacity(0.38+0.25*sin(phase))))
                }
                var boat=context
                boat.translateBy(x:x,y:y)
                boat.rotate(by:.radians(0.041*sin(t*2.6+0.9)))
                boat.draw(Journey.image("ferry"),in:CGRect(x:-50,y:-36,width:100,height:59.375))
                for (i,p) in [CGPoint(x:154,y:440),.init(x:330,y:489),.init(x:110,y:109),.init(x:613,y:318),.init(x:392,y:32)].enumerated() {
                    let r=1.4+6.2*pow(max(0,cos(t*2.3+Double(i)*2.5)),3)
                    var star=Path()
                    star.move(to:CGPoint(x:p.x-r,y:p.y))
                    star.addLine(to:CGPoint(x:p.x+r,y:p.y))
                    star.move(to:CGPoint(x:p.x,y:p.y-r*1.4))
                    star.addLine(to:CGPoint(x:p.x,y:p.y+r*1.4))
                    context.stroke(star,with:.color(.white.opacity(0.78)),style:StrokeStyle(lineWidth:2.6,lineCap:.round))
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

private struct JourneyBoard: View {
    let regions: [MapRegion]
    let ui: UiLang
    let selected: Int
    let stars: [String:Int]
    let select: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var glow = false
    var body: some View {
        Journey.image("board").resizable().interpolation(.high)
            .aspectRatio(640.0/540,contentMode:.fit).accessibilityHidden(true)
            .overlay(alignment: .bottomLeading) {
                GeometryReader { geo in
                    let size = geo.size
                    Color.clear.contentShape(Rectangle()).onTapGesture { pt in
                        let x=pt.x*640/size.width, y=pt.y*540/size.height
                        if let id=Journey.models.first(where: { hypot(x-$0.value.x,y-$0.value.y)<47 })?.key,
                           let index=regions.firstIndex(where: { $0.id==id }) {
                            select(index)
                            return
                        }
                        guard let id=DRC.shared.province(at:CGPoint(x:x,y:(y-12)/0.76)),
                              let index=regions.firstIndex(where: { $0.provinces.contains(id) }) else { return }
                        select(index)
                    }.accessibilityHidden(true)
                    RiverTraffic()
                    Journey.image("wires-kapi").resizable().scaledToFit()
                        .frame(width:size.width*0.24).position(x:size.width*0.133,y:size.height*0.935)
                        .accessibilityHidden(true).allowsHitTesting(false)
                    ForEach(Array(regions.enumerated()),id: \.element.id) { i,region in
                        if let pt = Journey.marks[region.id] {
                            let active = i == selected
                            let done = stars[region.id] != nil
                            Button { select(i) } label: {
                                ZStack {
                                    if active {
                                        Circle().stroke(.white.opacity(still ? 0.75 : glow ? 0.14 : 0.8),lineWidth:2)
                                            .scaleEffect(still ? 1 : glow ? 1.18 : 0.86)
                                    }
                                    Circle().fill(Color.nightEdge.opacity(0.8)).frame(width:active ? 38:30).offset(y:3)
                                    Circle().fill(active ? Color.mango : done ? Color.leafShade : Color.dusk)
                                        .overlay(Circle().strokeBorder(.white,lineWidth:2.5))
                                        .frame(width:active ? 38:30)
                                    if done {
                                        Image(systemName:"checkmark").font(.system(size:15,weight:.black))
                                    } else {
                                        Text("\(i+1)").font(.display(active ? 22:17))
                                    }
                                }.foregroundStyle(active ? Color.nightEdge : .white)
                                .frame(width:46,height:46).contentShape(Circle())
                            }.buttonStyle(PracticePress())
                                .accessibilityLabel(region.name(ui))
                                .accessibilityValue("\(stars[region.id] ?? 0) / 3 " + L("étoiles","stars"))
                                .accessibilityAddTraits(active ? .isSelected : [])
                                .position(x:size.width*pt.x/640,y:size.height*pt.y/540)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius:24,style:.continuous))
            .onAppear {
                if !still { withAnimation(.easeInOut(duration:1.35).repeatForever(autoreverses:true)) { glow = true } }
            }
    }
}

private struct MapHub: View {
    @State private var heritage = false
    let go: (MapGameView.Screen) -> Void
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var selection: Int?
    private let drc = DRC.shared

    var body: some View {
        let ui = store.state.ui, stars = MapProgress.stars
        let stamps = drc.ids.filter(Set(MapProgress.stamps).contains)
        let i = selection ?? drc.regions.firstIndex { stars[$0.id] == nil } ?? 0
        let region = drc.regions[i]
        let board = JourneyBoard(regions:drc.regions,ui:ui,selected:i,stars:stars,select:choose)
        let controls = VStack(spacing:14) {
            ticket(region,i,ui,stars)
            Button { go(.passport) } label: {
                HStack(spacing:10) {
                    Image(systemName:"book.closed.fill").font(.system(size:24,weight:.bold)).foregroundStyle(Color.grape)
                    VStack(spacing:6) {
                        HStack {
                            Text(L("Mon passeport","My passport")).font(.display(19))
                            Spacer(minLength:2)
                            Text("\(stamps.count) / \(drc.ids.count)").font(.text(15,.heavy))
                        }
                        Meter(value:Double(stamps.count)/Double(drc.ids.count),color:.leaf,height:8)
                    }
                    Image(systemName:"chevron.right").font(.system(size:15,weight:.heavy))
                }.foregroundStyle(Color.ink).padding(14).gameTile(.ivory)
            }.buttonStyle(PracticePress())
            HStack(spacing:9) {
                option(L("Quiz","Quiz"),"hunt",.gold) {
                    go(.quiz(Array((stamps.count >= 4 ? stamps : drc.ids).shuffled().prefix(8))))
                }
                option("Atlas","map",.mint) { go(.atlas) }
                option(L("Cultures","Culture"),"books",.lilac) { go(.book) }
            }
            option(L("Histoire et cultures", "History & culture"),"books",.peach) { heritage = true }
                .fullScreenCover(isPresented: $heritage) { WordWires(heritage: true) }
            challenges(stars)
            Text("© OpenStreetMap").font(.text(11)).foregroundStyle(Color.ink2)
        }.padding(.bottom,22)
        if Tablet.shared.wide {
            MapSplit(window:CGRect(x:0,y:0,width:640,height:540)) { board } side: { ScrollView { controls } }
        } else {
            ScrollView {
                VStack(spacing:12) { board; controls }.padding(.horizontal,15)
            }
        }
    }

    private func choose(_ index: Int) {
        let i = (index+drc.regions.count)%drc.regions.count
        withAnimation(still ? nil : .spring(duration:0.32,bounce:0.21)) { selection=i }
        Sfx.play(.mboka,i); Haptic.tap()
    }

    private func ticket(_ region: MapRegion,_ i: Int,_ ui: UiLang,_ stars: [String:Int]) -> some View {
        VStack(spacing:0) {
            HStack(spacing:3) {
                turn(-1,i)
                VStack(spacing:2) {
                    HStack(spacing:6) {
                        Text("\(i+1) / \(drc.regions.count)  ·  \(region.provinces.count) provinces").font(.text(13,.heavy))
                            .foregroundStyle(Color.mango)
                        if let n=stars[region.id] { MapStars(n:n,size:14) }
                    }
                    Text(region.name(ui)).font(.display(27)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.75)
                    Text(Journey.caption(region.id)).font(.text(15,.bold)).foregroundStyle(Color.creamInk)
                        .multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
                }.frame(maxWidth:.infinity).id(i).transition(.opacity)
                turn(1,i)
            }.padding(.horizontal,10).padding(.vertical,12)
                .contentShape(Rectangle())
                .simultaneousGesture(DragGesture(minimumDistance:28).onEnded { g in
                    let t=g.translation
                    if abs(t.width)>abs(t.height)*1.5 { choose(i+(t.width < 0 ? 1 : -1)) }
                })
            Button { go(.puzzle(region.id)) } label: {
                HStack(spacing:9) {
                    Image(systemName:"play.fill").font(.system(size:15,weight:.black))
                    Text(stars[region.id] == nil ? L("Jouer","Play") : L("Rejouer","Play again"))
                }
                .frame(maxWidth:.infinity)
            }.buttonStyle(.chunky(.green,small:true)).padding(.horizontal,15).padding(.bottom,14)
            KubaBand(color:.mango,background:.grape,height:10)
        }
        .background(Color.dusk).clipShape(RoundedRectangle(cornerRadius:23,style:.continuous))
        .background(RoundedRectangle(cornerRadius:23,style:.continuous).fill(Color.nightEdge).offset(y:4))
        .padding(.bottom,4)
    }

    private func turn(_ d:Int,_ i:Int) -> some View {
        Button { choose(i+d) } label: {
            Image(systemName:d<0 ? "chevron.left":"chevron.right").font(.system(size:16,weight:.black))
                .foregroundStyle(.white).frame(width:44,height:44).background(Color.grape,in:Circle())
        }.buttonStyle(PracticePress()).accessibilityLabel(d<0 ? L("Région précédente","Previous region") : L("Région suivante","Next region"))
    }

    private func option(_ title:String,_ art:String,_ tone:TileTone,action:@escaping ()->Void) -> some View {
        Button(action:action) {
            VStack(spacing:2) {
                GameArt(art).frame(maxWidth:84)
                Text(title).font(.display(16)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8)
            }.padding(.vertical,9).frame(maxWidth:.infinity).gameTile(tone,radius:18)
        }.buttonStyle(PracticePress())
    }

    private func challenges(_ stars:[String:Int]) -> some View {
        let open = stars["hard"] != nil || drc.regions.allSatisfy { stars[$0.id] != nil }
        return VStack(alignment:.leading,spacing:10) {
            Text(L("Défis nationaux","National challenges")).font(.display(21)).foregroundStyle(Color.ink)
            challenge(false,true,stars)
            challenge(true,open,stars)
        }
    }

    private func challenge(_ expert: Bool,_ open:Bool,_ stars:[String:Int]) -> some View {
        let key = expert ? "all" : "hard"
        return Button { go(.puzzle(key)) } label: {
            HStack(spacing:10) {
                if open { Art(name:expert ? "trophy":"flame",size:34) }
                else { Image(systemName:"lock.fill").frame(width:34) }
                VStack(alignment:.leading,spacing:2) {
                    Text(expert ? L("Le grand défi","The big challenge") : L("Mode difficile","Hard mode")).font(.display(19))
                    Text(!open ? L("Termine les 6 régions ou le mode difficile.","Finish all 6 regions or hard mode.") :
                         expert ? L("26 provinces sans contours.","26 provinces without outlines.") : L("26 provinces sans indices écrits.","26 provinces without written hints."))
                         .font(.text(14,.bold)).foregroundStyle(Color.ink2)
                }
                Spacer(minLength:0)
                if let n=stars[key] { MapStars(n:n,size:16) }
            }.multilineTextAlignment(.leading).foregroundStyle(Color.ink).padding(14).gameTile(.ivory)
        }.buttonStyle(PracticePress()).disabled(!open)
    }
}

private struct MapPassport: View {
    let go:(MapGameView.Screen)->Void
    @Environment(AppStore.self) private var store
    @State private var inspected: Province?
    private let drc = DRC.shared
    var body: some View {
        let collected=Set(MapProgress.stamps).intersection(drc.ids)
        ScrollView {
            VStack(alignment:.leading,spacing:16) {
                GameHeading(L("Passeport","Passport"),"\(collected.count) / \(drc.ids.count)")
                Text(L("Touche un timbre pour le revoir ou une case vide pour la compléter.",
                       "Tap a stamp to revisit it, or choose a missing one to play for it."))
                    .font(.text(15,.bold)).foregroundStyle(Color.ink2)
                ForEach(drc.regions) { r in
                    VStack(alignment:.leading,spacing:10) {
                        HStack(spacing:10) {
                            Journey.image(r.id).resizable().scaledToFit().frame(width:64,height:58)
                            VStack(alignment:.leading,spacing:1) {
                                Text(r.name(store.state.ui)).font(.display(21))
                                Text(Journey.caption(r.id)).font(.text(14,.bold)).foregroundStyle(Color.ink2)
                            }.fixedSize(horizontal:false,vertical:true)
                            Spacer(minLength:0)
                            Text("\(collected.intersection(r.provinces).count)/\(r.provinces.count)").font(.text(14,.heavy))
                        }
                        LazyVGrid(columns:[GridItem(.adaptive(minimum:94),spacing:8)],spacing:10) {
                            ForEach(r.provinces,id:\.self) { id in
                                let p=drc.province(id), earned=collected.contains(id)
                                Button {
                                    if earned {
                                        Sfx.play(.page); Haptic.tap(); inspected=p
                                    } else { go(.puzzle(r.id,first:id)) }
                                } label: {
                                    VStack(spacing:5) {
                                        PieceShape(id:id).frame(width:50,height:40)
                                            .saturation(earned ? 1:0).opacity(earned ? 1:0.36)
                                        Text(p.name).font(.text(14,.heavy)).lineLimit(2).minimumScaleFactor(0.72).padding(.horizontal,4)
                                            .multilineTextAlignment(.center).frame(minHeight:32)
                                    }.frame(maxWidth:.infinity).padding(.vertical,9)
                                        .background(earned ? r.tint.opacity(0.14) : Color.paper,in:RoundedRectangle(cornerRadius:13))
                                        .overlay(RoundedRectangle(cornerRadius:13).strokeBorder(earned ? r.tint:Color.lineShade,style:StrokeStyle(lineWidth:1.5,dash:earned ? []:[4,3])))
                                        .overlay(alignment:.topTrailing) {
                                            if earned { Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.leafShade).padding(4) }
                                        }
                                }.accessibilityHint(earned ? L("Relire","Read again") : L("Jouer","Play"))
                            }
                        }
                    }.padding(12).gameTile(.ivory)
                }
            }.padding(.horizontal,16).padding(.bottom,22).buttonStyle(PracticePress()).foregroundStyle(Color.ink)
        }.sheet(item:$inspected) { p in
            ScrollView {
                VStack(spacing:16) {
                    FactCard(p:p,full:true)
                    Button(L("Fermer","Close")) { inspected=nil }.buttonStyle(.chunky())
                }.padding(20)
            }.background(Color.paper)
        }
    }
}

private struct MapCredits: View {
    var body: some View {
        Text((Satellite.shared.image == nil ? "" : "\(L("Image satellite", "Satellite image")) © Mapbox © Maxar · ") + "© OpenStreetMap")
            .font(.text(11)).foregroundStyle(Color.muted).frame(maxWidth: .infinity)
    }
}

// MARK: - Puzzle: drag each province to its place

private struct MapFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

private struct MapPuzzle: View {
    let level: String
    let first: String?
    let go: (MapGameView.Screen) -> Void
    @Environment(AppStore.self) private var store
    @State private var queue: [String] = []
    @State private var placed: [String] = []
    @State private var misses: [String: Int] = [:]
    @State private var note: String?
    @State private var reveal: String?
    @State private var wrong: String?
    @State private var finger: CGPoint?
    @State private var mapFrame = CGRect.zero
    @State private var newStamp = false
    @State private var xp: Int?
    private let drc = DRC.shared

    private var region: MapRegion? { drc.regions.first { $0.id == level } }
    private var ids: [String] { region?.provinces ?? drc.ids }
    private var window: CGRect { region == nil ? drc.whole : drc.frame(ids) }
    private var hard: Bool { level == "hard" }
    private var totalMisses: Int { misses.values.reduce(0, +) }
    private var stars: Int { totalMisses <= 1 ? 3 : totalMisses <= ids.count ? 2 : 1 }
    /// Above the finger, so it doesn't hide the piece.
    private let lift: CGFloat = 54

    var body: some View {
        GeometryReader { geo in
            puzzle(boardLimit:geo.size.height*0.54)
        }
    }

    private func puzzle(boardLimit:CGFloat) -> some View {
        let ui = store.state.ui, current = queue.first
        // Hard mode gives no written hint, and the place only glows after three misses.
        let hinted = current.map { (misses[$0] ?? 0) >= (region == nil ? 3 : 2) } ?? false
        let finished = xp != nil && reveal == nil
        let wide = Tablet.shared.wide
        return VStack(spacing: 12) {
            if finished { done(ui).readable(640) } else {
                let bar = HStack(spacing: 10) {
                    Text(region?.name(ui) ?? (hard ? L("Mode difficile", "Hard mode") : L("Le grand défi", "The big challenge"))).font(.text(14, .heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 5).background(Capsule().fill(region?.tint ?? .coral))
                    Meter(value: Double(placed.count) / Double(max(1, ids.count)), color: .leaf, height: 12)
                    Text("\(placed.count)/\(ids.count)").font(.display(18)).foregroundStyle(Color.leafShade)
                }
                let map = MapCanvas(window: window, outlines: region != nil || hard, labels: Set(placed.filter { region != nil || $0 == reveal }), tone: { id in
                    placed.contains(id) ? .placed : id == wrong ? .wrong : id == current && hinted ? .hint : ids.contains(id) ? .slot : .quiet
                }, onTap: { id in
                    // Tapping the place works as well as dragging: easier for small hands.
                    if let current, reveal == nil, let id, !placed.contains(id) { attempt(current, on: id) }
                })
                .background(GeometryReader { geo in Color.clear.preference(key: MapFrameKey.self, value: geo.frame(in: .named("mapgame"))) })
                .onPreferenceChange(MapFrameKey.self) { mapFrame = $0 }
                let hand = Group {
                if let reveal {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(newStamp ? L("Nouveau timbre !","New passport stamp!") : L("Bien joué !","Well done!"),
                              systemImage:newStamp ? "seal.fill" : "checkmark.circle.fill").font(.display(19)).foregroundStyle(Color.grape)
                        FactCard(p: drc.province(reveal))
                        Button(L("Continuer", "Continue")) { withAnimation(.spring(duration: 0.3)) { self.reveal = nil }; if placed.count == ids.count { finish() } }.buttonStyle(.chunky(.green))
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let current {
                    tray(drc.province(current), ui).id(current).transition(.move(edge: .bottom).combined(with: .opacity))
                }
                }
                if wide {
                    MapSplit(window: window) { map } side: { ScrollView { VStack(spacing: 14) { bar; hand } } }.padding(.horizontal, -14)
                } else {
                    bar
                    map.frame(maxHeight:boardLimit)
                    if reveal != nil {
                        ScrollView { hand.padding(.bottom,14) }
                    } else {
                        hand
                        Spacer(minLength:0)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .coordinateSpace(name: "mapgame")
        .overlay(alignment: .topLeading) {
            // The piece in the hand, drawn at the map's own scale.
            if let finger, let current {
                let p = drc.province(current), scale = mapFrame.width / window.width
                PieceShape(id: current).frame(width: p.bounds.width * scale, height: p.bounds.height * scale)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 8).opacity(0.94)
                    .position(x: finger.x - (p.centre.x - p.bounds.midX) * scale, y: finger.y - lift - (p.centre.y - p.bounds.midY) * scale)
                    .allowsHitTesting(false)
            }
        }
        .onAppear {
            guard queue.isEmpty, placed.isEmpty else { return }
            let stamps = Set(MapProgress.stamps)
            let remaining = ids.filter { $0 != first }.shuffled()
            let lead = first.map { ids.contains($0) ? [$0] : [] } ?? []
            queue = region == nil ? ids.shuffled() : lead + remaining.filter { !stamps.contains($0) } + remaining.filter(stamps.contains)
            #if DEBUG
            // `-autoplay yes` places every province, `-autoplay hold` stops on the first fact card: for screenshots.
            guard let style = UserDefaults.standard.string(forKey: "autoplay") else { return }
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                if style == "wrong", let first = queue.first, let other = ids.first(where: { $0 != first }) { attempt(first, on: other); return }
                while let next = queue.first {
                    attempt(next, on: next)
                    if style == "hold" { return }
                    try? await Task.sleep(for: .seconds(0.25))
                    reveal = nil
                }
                finish()
            }
            #endif
        }
    }

    private func tray(_ p: Province, _ ui: UiLang) -> some View {
        HStack(spacing: 14) {
            PieceShape(id: p.id).padding(12).frame(width: 118, height: 118)
                .background(RoundedRectangle(cornerRadius: 20).fill(Color.surface))
                .opacity(finger == nil ? 1 : 0.3)
                .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("mapgame"))
                    .onChanged { g in
                        if finger == nil { Sfx.play(.pop); Haptic.tap(); note = nil }
                        finger = g.location
                    }
                    .onEnded { g in drop(p, at: g.location) })
            VStack(alignment: .leading, spacing: 3) {
                Text(L("Glisse", "Drag")).font(.text(12, .heavy)).textCase(.uppercase).tracking(1).foregroundStyle(Color.muted)
                Text(p.name).font(.display(25)).foregroundStyle(Color.ink).minimumScaleFactor(0.7).lineLimit(1)
                Text(L("sur la carte · ou touche sa place", "onto the map · or tap its place")).font(.text(12, .heavy)).textCase(.uppercase).foregroundStyle(Color.muted)
                Text(note ?? (region != nil ? p.hint(ui) : L("À toi de trouver sa place.", "Work out where it goes.")))
                    .font(.text(15, .bold)).foregroundStyle(note == nil ? Color.ink2 : .coralShade).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                if queue.count > 1 {
                    Button("\(L("Plus tard", "Later")) ›") { Sfx.play(.tap); note = nil; queue.append(queue.removeFirst()) }.font(.text(14, .heavy)).foregroundStyle(Color.sky).padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12).card()
    }

    private func drop(_ p: Province, at point: CGPoint) {
        finger = nil
        let spot = CGPoint(x: point.x, y: point.y - lift)
        // Letting go outside the map is not a mistake.
        guard mapFrame.contains(spot), mapFrame.width > 0 else { return }
        let scale = mapFrame.width / window.width
        let at = CGPoint(x: window.minX + (spot.x - mapFrame.minX) / scale, y: window.minY + (spot.y - mapFrame.minY) / scale)
        // Small provinces get a generous landing zone: the centre only has to come close.
        let near = hypot(at.x - p.centre.x, at.y - p.centre.y) < max(13, sqrt(p.shapeArea) * 0.34)
        attempt(p.id, on: near ? p.id : drc.province(at: at))
    }

    private func attempt(_ id: String, on target: String?) {
        if target == id {
            newStamp = !MapProgress.stamps.contains(id)
            if newStamp { Sfx.play(.mbokaStamp) } else { Sfx.play(.correct,placed.count+1) }
            Haptic.success()
            MapProgress.stamp(id)
            note = nil; wrong = nil
            withAnimation(.spring(duration: 0.4, bounce: 0.4)) {
                placed.append(id)
                queue.removeAll { $0 == id }
                reveal = id
            }
            return
        }
        // A miss is a clue, not a failure: name the place they chose.
        Sfx.play(.tick); Haptic.thud()
        misses[id, default: 0] += 1
        let again = L("Essaie encore !", "Try again!")
        note = target.map { "\(L("Ici, c’est", "That is")) \(drc.province($0).name). \(again)" } ?? "\(L("Pas tout à fait.", "Not quite.")) \(again)"
        withAnimation(.easeOut(duration: 0.15)) { wrong = target }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { withAnimation { wrong = nil } }
    }

    private func finish() {
        guard xp == nil else { return }
        MapProgress.record(level, stars: stars)
        xp = store.complete(Rules.SessionResult(kind: .practice, unitId: nil, lessonIndex: nil, mistakes: totalMisses, bestCombo: ids.count), activity:"map").xp
        Sfx.play(.complete); Haptic.success()
    }

    private func done(_ ui: UiLang) -> some View {
        let nextRegion = region.flatMap { r in drc.regions.firstIndex { $0.id == r.id }.flatMap { $0 + 1 < drc.regions.count ? drc.regions[$0 + 1] : nil } }
        return ZStack {
            ScrollView {
                VStack(spacing: 12) {
                    MapCanvas(window: window, labels: ids.count <= 6 ? Set(ids) : [], tone: { ids.contains($0) ? .placed : .quiet }).frame(maxHeight: 300)
                    HStack(spacing: 0) { FriendView(clip: .bonoboCorrect, size: 100); MapStars(n: stars, size: 44) }
                    Text(region != nil ? L("Région terminée !", "Region complete!") : L("Tu connais tout le Congo !", "You know all of Congo!")).font(.display(28)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                    Text("+\(xp ?? 0) XP").font(.display(20)).foregroundStyle(Color.sunShade).padding(.horizontal, 18).padding(.vertical, 6).background(Capsule().fill(Color.sunTint))
                    Button(L("Petit quiz sur ces provinces", "Quick quiz on these provinces")) { go(.quiz(Array(ids.shuffled().prefix(6)))) }.buttonStyle(.chunky(.sun))
                    if let nextRegion { Button("\(L("Région suivante", "Next region")) · \(nextRegion.name(ui))") { go(.puzzle(nextRegion.id)) }.buttonStyle(.chunky(.green)) }
                    Button(L("Retour à la carte", "Back to the map")) { go(.hub) }.buttonStyle(.chunky(.outline))
                }
                .padding(.bottom, 16)
            }
            Confetti()
        }
    }
}

// MARK: - Quiz: recall without the piece in hand

private struct MapQuiz: View {
    struct Question: Equatable { let find: Bool; let id: String; let choices: [String] }
    let ids: [String]
    let go: (MapGameView.Screen) -> Void
    @Environment(AppStore.self) private var store
    @State private var queue: [Question] = []
    @State private var total = 0
    @State private var answer: String?
    @State private var score = 0
    @State private var asked = 0
    @State private var retried: Set<String> = []
    private let drc = DRC.shared

    var body: some View {
        let ui = store.state.ui
        VStack(spacing: 12) {
            if let q = queue.first {
                let p = drc.province(q.id)
                let bar = HStack(spacing: 10) {
                    Text(L("Quiz éclair", "Quick quiz")).font(.text(14, .heavy)).foregroundStyle(.white).padding(.horizontal, 12).padding(.vertical, 5).background(Capsule().fill(Color.plum))
                    Meter(value: Double(asked) / Double(max(1, total)), color: .leaf, height: 12)
                    Text("\(min(asked + 1, total))/\(total)").font(.display(18)).foregroundStyle(Color.leafShade)
                }
                let map = MapCanvas(labels: answer == nil ? [] : [q.id], tone: { id in
                    if let answer { return id == q.id ? .right : id == answer ? .wrong : .open }
                    return !q.find && id == q.id ? .hint : .open
                }, onTap: q.find && answer == nil ? { id in if let id { pick(id, q) } } : nil)
                let ask = ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        (q.find ? Text("\(L("Touche", "Tap")) ") + Text(p.name).foregroundColor(.skyShade)
                                : Text(p.name).foregroundColor(.skyShade) + Text(L(" : quel est son chef-lieu ?", ": what is its capital?")))
                            .font(.display(23)).foregroundStyle(Color.ink)
                        if !q.find {
                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                                ForEach(q.choices, id: \.self) { id in
                                    let state: Color? = answer == nil ? nil : id == q.id ? .leaf : id == answer ? .coral : nil
                                    Button { pick(id, q) } label: {
                                        Text(drc.province(id).capital).font(.text(17, .heavy)).foregroundStyle(Color.ink).frame(maxWidth: .infinity, minHeight: 34).padding(10).card(selected: state != nil, tint: state ?? .sky)
                                    }
                                    .buttonStyle(.plain).allowsHitTesting(answer == nil)
                                }
                            }
                        }
                        if let answer {
                            let right = answer == q.id
                            VStack(alignment: .leading, spacing: 10) {
                                Text("\(right ? L("Exact !", "Correct!") : q.find ? L("C’était ici.", "It was here.") : "\(L("C’était", "It was")) \(p.capital).") \(p.emoji) \(p.fact(ui))")
                                    .font(.text(15, .bold)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                                Button(L("Continuer", "Continue")) { next(q) }.buttonStyle(.chunky(.green))
                            }
                            .padding(14).background(RoundedRectangle(cornerRadius: 18).fill(right ? Color.leafTint : .coralTint))
                        }
                    }
                }
                if Tablet.shared.wide {
                    MapSplit { map } side: { VStack(spacing: 14) { bar; ask } }.padding(.horizontal, -14)
                } else {
                    bar
                    map
                    ask
                }
            } else if total > 0 {
                Spacer()
                FriendView(clip: score * 2 >= total ? .elephantCompleted : .bonoboTryAgain, size: 156)
                Text(L("Ton score", "Your score")).font(.display(28)).foregroundStyle(Color.ink)
                (Text("\(score)").font(.display(64)).foregroundColor(.leafShade) + Text(" / \(total)").font(.display(28)).foregroundColor(.muted))
                Spacer()
                Button(L("Rejouer", "Play again")) { go(.quiz(Array(drc.ids.shuffled().prefix(8)))) }.buttonStyle(.chunky(.green))
                Button(L("Retour à la carte", "Back to the map")) { go(.hub) }.buttonStyle(.chunky(.outline)).padding(.bottom, 12)
            }
        }
        .readable(queue.isEmpty ? 560 : 1240)
        .padding(.horizontal, 14)
        .onAppear {
            guard total == 0 else { return }
            queue = ids.enumerated().map { i, id in
                let others = drc.ids.filter { $0 != id && drc.province($0).capital != drc.province(id).capital }.shuffled().prefix(3)
                return Question(find: i.isMultiple(of: 2), id: id, choices: ([id] + others).shuffled())
            }
            total = queue.count
        }
    }

    private func pick(_ id: String, _ q: Question) {
        guard answer == nil else { return }
        let right = id == q.id
        if right { Sfx.play(.correct, score + 1); Haptic.success() } else { Sfx.play(.tick); Haptic.thud() }
        withAnimation(.spring(duration: 0.3)) { answer = id }
        if right && !retried.contains(q.id) { score += 1 }
    }

    private func next(_ q: Question) {
        let missed = answer != q.id
        if !retried.contains(q.id) { asked += 1 }
        // A missed question comes back once at the end: a second try is where it sticks.
        withAnimation(.spring(duration: 0.3)) {
            queue.removeFirst()
            if missed && !retried.contains(q.id) { queue.append(q) }
            answer = nil
        }
        if missed { retried.insert(q.id) }
        if queue.isEmpty { Sfx.play(.complete) }
    }
}

// MARK: - Atlas and book

private struct MapAtlas: View {
    @Environment(AppStore.self) private var store
    @State private var id: String?
    private let drc = DRC.shared
    var body: some View {
        let map = MapCanvas(satellite:true, labels: id.map { [$0] } ?? [], tone: { $0 == id ? .right : .placed }, onTap: { tapped in
                    guard let tapped else { return }
                    Sfx.play(.tile, drc.ids.firstIndex(of: tapped) ?? 0); Haptic.tap()
                    withAnimation(.spring(duration: 0.3)) { id = tapped }
                }).onAppear { Satellite.shared.load() }
        if Tablet.shared.wide {
            MapSplit { map; MapCredits() } side: { ScrollView { VStack(alignment: .leading, spacing: 12) { facts }.padding(.bottom, 20) } }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) { map; facts; MapCredits() }.padding(.horizontal, 14).padding(.bottom, 20)
            }
        }
    }

    @ViewBuilder private var facts: some View {
                if let id { FactCard(p: drc.province(id), full: true).id(id) } else {
                    HStack(spacing: 4) { FriendView(clip: .pangolinThinking, size: 88, pause: 0.6); Bubble { Text(L("Touche une province.", "Tap a province.")).font(.text(15, .bold)).foregroundStyle(Color.ink2) } }
                }
                Flow(spacing: 6) {
                    ForEach(drc.regions) { r in Text(r.name(store.state.ui)).font(.text(13, .heavy)).foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 4).background(Capsule().fill(r.tint)) }
                }
    }
}

private struct MapBook: View { var body: some View { CongoMagazine() } }
