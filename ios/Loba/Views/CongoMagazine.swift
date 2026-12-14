import SwiftUI

struct CongoArticle: Decodable, Identifiable {
    let id: String
    let section: Int
    let art: String
    let place: MapText
    let number: String
    let title, intro, detail, question, answer: MapText
    let source, url: String
    let match: String?
    static let all: [CongoArticle] = {
        guard let url = Bundle.main.url(forResource: "congo-magazine", withExtension: "json"),
              let data = try? Data(contentsOf: url), let stories = try? JSONDecoder().decode([CongoArticle].self, from: data) else { return [] }
        return stories
    }()
}

private struct MagazinePage: Identifiable {
    let id: String
    let title, intro: String
    var story: CongoArticle?
    var date: String?
    var emblem: String?
    var art: String { story?.art ?? "history" }
    var color: Color {
        switch art {
        case "forest": Color(hex:"147c74")
        case "mountain": Color(hex:"5868a4")
        case "river": Color(hex:"168dcc")
        case "textile": Color(hex:"ad6744")
        case "music": Color(hex:"8761a5")
        default: Color(hex:"b17b28")
        }
    }
}

/// Each page owns one tile of a bundled illustration sheet. No tile is shared.
private struct MagazineArtwork: Decodable {
    let sheet: String
    let tile, columns, rows: Int
    static let all: [String: MagazineArtwork] = {
        guard let url = Bundle.main.url(forResource:"magazine-art",withExtension:"json"),
              let data = try? Data(contentsOf:url),
              let result = try? JSONDecoder().decode([String:MagazineArtwork].self,from:data) else { return [:] }
        return result
    }()
}

private struct MagazineCover: View {
    let page: MagazinePage
    let ui: UiLang
    var body: some View {
        ZStack(alignment:.topLeading) {
            if let art = MagazineArtwork.all[page.id] {
                GeometryReader { geo in
                    Image(art.sheet).resizable()
                        .frame(width:geo.size.width * CGFloat(art.columns),height:geo.size.height * CGFloat(art.rows))
                        .offset(x:-geo.size.width * CGFloat(art.tile % art.columns),y:-geo.size.height * CGFloat(art.tile / art.columns))
                }.clipped().accessibilityHidden(true)
            } else {
                // Newly downloaded cards without commissioned art stay text-only.
                Color.surface
            }
        }
        .aspectRatio(1.5,contentMode:.fit)
        .clipShape(RoundedRectangle(cornerRadius:26))
        .overlay(alignment:.topLeading) {
            Text("CONGOLINGO • EXPLORER").font(.text(10,.heavy)).tracking(1)
                .foregroundStyle(Color.ink).padding(.horizontal,10).padding(.vertical,6)
                .background(Capsule().fill(Color.white.opacity(0.94))).padding(12)
        }
    }
}

struct CongoMagazine: View {
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var heritage = false
    @State private var section = 0
    @State private var pageIndex = 0
    private var labels: [String] { [L("Terres", "Places"), L("Histoire", "History"), L("Cultures", "Culture"), L("Repères", "Facts")] }
    private var pages: [MagazinePage] {
        let ui = store.state.ui
        let featured = CongoArticle.all.filter { $0.section == section }
        let originals: [MapCard] = section == 1 ? DRC.shared.history : section == 2 ? DRC.shared.culture : section == 3 ? DRC.shared.figures : []
        let replaced = Set(featured.compactMap(\.match))
        return featured.map { MagazinePage(id:$0.id,title:$0.title(ui),intro:$0.intro(ui),story:$0) } + originals.filter { !replaced.contains($0.title.en) }.map {
            MagazinePage(id:$0.id,title:$0.title(ui),intro:$0.text(ui),date:localizedDate($0.year,ui),emblem:$0.emoji ?? localizedDate($0.year,ui))
        }
    }
    var body: some View {
        VStack(spacing:10) {
            HStack(alignment:.center) {
                VStack(alignment:.leading,spacing:2) {
                    Text(L("Le Congo se raconte", "Congo, page by page")).font(.display(22)).foregroundStyle(Color.ink)
                    Text(L("Un petit voyage à chaque page", "A little adventure on every page")).font(.text(12)).foregroundStyle(Color.muted)
                }
                Spacer()
                Button { heritage = true } label: {
                    Label(L("Défis", "Play"), systemImage:"play.fill").font(.display(15))
                        .padding(.horizontal,12).frame(minHeight:44).foregroundStyle(.white)
                        .background(Color.skyShade, in: Capsule())
                }.fullScreenCover(isPresented: $heritage) { WordWires(heritage: true) }
            }.padding(.horizontal,18)
            HStack(spacing:5) {
                ForEach(labels.indices,id:\.self) { i in
                    Button { section = i; pageIndex = 0 } label: {
                        Text(labels[i]).font(.text(13,.heavy)).frame(maxWidth:.infinity).padding(.vertical,12)
                            .foregroundStyle(section == i ? Color.white : Color.ink2)
                            .background(RoundedRectangle(cornerRadius:14).fill(section == i ? Color.skyShade : Color.surface))
                    }.accessibilityAddTraits(section == i ? [.isSelected] : [])
                }
            }.padding(.horizontal,16)
            if !pages.isEmpty {
                TabView(selection:$pageIndex) {
                    ForEach(Array(pages.enumerated()),id:\.element.id) { index,page in
                        MagazineArticleView(page:page,ui:store.state.ui).tag(index)
                    }
                }.tabViewStyle(.page(indexDisplayMode:.never)).id(section)
                HStack(spacing:14) {
                    Button { turn(-1) } label: { Image(systemName:"arrow.left").frame(width:44,height:44) }.disabled(pageIndex == 0).accessibilityLabel(L("Page précédente", "Previous page"))
                    VStack(spacing:5) {
                        Text("\(pageIndex+1) / \(pages.count) • " + L("Glisse pour explorer", "Swipe to explore")).font(.text(12,.bold))
                        ProgressView(value:Double(pageIndex+1),total:Double(pages.count)).tint(.sky)
                    }
                    Button { turn(1) } label: { Image(systemName:"arrow.right").frame(width:44,height:44) }.disabled(pageIndex >= pages.count-1).accessibilityLabel(L("Page suivante", "Next page"))
                }.foregroundStyle(Color.skyShade).padding(.horizontal,18).padding(.bottom,8)
            }
        }.background(Color.surface.opacity(0.5))
    }
    private func turn(_ delta: Int) {
        guard pages.indices.contains(pageIndex+delta) else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration:0.25)) { pageIndex += delta }
    }
    private func localizedDate(_ value: String?, _ ui: UiLang) -> String? {
        guard let value else { return nil }
        guard ui == .en else { return value }
        return value.replacingOccurrences(of:"Il y a environ 20 000 ans",with:"About 20,000 years ago")
            .replacingOccurrences(of:"Avant le XVe – XIXe siècle",with:"Before the 15th–19th centuries")
            .replacingOccurrences(of:"Vers ",with:"Around ").replacingOccurrences(of:"juin",with:"June")
            .replacingOccurrences(of:"octobre",with:"October").replacingOccurrences(of:"Décembre",with:"December")
    }
}

private struct MagazineArticleView: View {
    let page: MagazinePage
    let ui: UiLang
    @State private var revealed = false
    var body: some View {
        // An iPad on its side: the picture stays on the left and the article scrolls beside it.
        if Tablet.shared.wide && MagazineArtwork.all[page.id] != nil {
            HStack(alignment:.top,spacing:28) {
                VStack(alignment:.leading,spacing:12) { picture; credit }.frame(maxWidth:.infinity,maxHeight:.infinity)
                ScrollView { words.padding(.vertical,12) }.frame(maxWidth:.infinity)
            }.padding(.horizontal,20).frame(maxWidth:1200).frame(maxWidth:.infinity)
        } else {
            ScrollView {
                VStack(alignment:.leading,spacing:18) { picture; words; credit }.padding(16).frame(maxWidth:700).frame(maxWidth:.infinity)
            }
        }
    }
    @ViewBuilder private var picture: some View {
        if MagazineArtwork.all[page.id] != nil { MagazineCover(page:page,ui:ui) }
        if let story = page.story {
            Text(story.place(ui)).font(.text(12,.heavy)).foregroundStyle(page.color)
        }
    }
    private var credit: some View {
        Text(L("Illustration éditoriale • Mboka na biso", "Editorial illustration • Mboka na biso")).font(.text(10)).foregroundStyle(Color.muted)
    }
    private var words: some View {
                VStack(alignment:.leading,spacing:14) {
                    if let date = page.date { Text(date).font(.text(12,.heavy)).foregroundStyle(page.color) }
                    Text(page.title).font(.display(28)).foregroundStyle(Color.ink).fixedSize(horizontal:false,vertical:true)
                    Text(page.intro).font(.text(18,.bold)).foregroundStyle(Color.ink2).fixedSize(horizontal:false,vertical:true)
                    if let story = page.story {
                        Rectangle().fill(page.color.opacity(0.25)).frame(width:48,height:4)
                        Text(story.detail(ui)).font(.text(16)).foregroundStyle(Color.ink2).lineSpacing(5).fixedSize(horizontal:false,vertical:true)
                        VStack(alignment:.leading,spacing:12) {
                            Label(L("À toi de découvrir", "Your discovery moment"),systemImage:"sparkles").font(.text(12,.heavy)).foregroundStyle(page.color)
                            Text(story.question(ui)).font(.display(18)).foregroundStyle(Color.ink)
                            if revealed { Text(story.answer(ui)).font(.text(16,.bold)).foregroundStyle(Color.ink2) }
                            Button(revealed ? L("Masquer la réponse", "Hide answer") : L("Révéler la réponse", "Reveal answer")) { revealed.toggle() }.font(.text(14,.heavy)).foregroundStyle(Color.skyShade).frame(minHeight:44)
                        }.padding(18).frame(maxWidth:.infinity,alignment:.leading).background(RoundedRectangle(cornerRadius:20).fill(Color.sun.opacity(0.16)))
                        if let url = URL(string:story.url) {
                            Link(destination:url) { Label(story.source,systemImage:"arrow.up.right.square").font(.text(12,.bold)).frame(minHeight:44,alignment:.leading) }.foregroundStyle(Color.skyShade)
                        }
                    }
                }.padding(.horizontal,6).frame(maxWidth:.infinity,alignment:.leading)
    }
}
