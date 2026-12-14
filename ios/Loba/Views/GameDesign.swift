import SwiftUI

// Practice sets the palette for the hub, course guides and game menus.
enum TileTone {
    case mint, blue, gold, lilac, peach, ivory, dusk
    var colors: (surface: Color, edge: Color) {
        switch self {
        case .mint: (Color(hex:"C6F2DB"),Color(hex:"74C7A2"))
        case .blue: (Color(hex:"CBEAFE"),Color(hex:"85C2E9"))
        case .gold: (Color(hex:"FFE4B4"),Color(hex:"F1B062"))
        case .lilac: (Color(hex:"E5DAFF"),Color(hex:"BAA0E8"))
        case .peach: (Color(hex:"FFD9C9"),Color(hex:"EA9C88"))
        case .ivory: (Color(hex:"FFFCF6"),Color.line)
        case .dusk: (.dusk,.nightEdge)
        }
    }
}

extension Color {
    static let dusk = Color(hex:"351863"), nightEdge = Color(hex:"21103F")
    static let grape = Color(hex:"512B92"), mango = Color(hex:"FFD55C"), mangoEdge = Color(hex:"D77B21")
    static let creamInk = Color(hex:"FFF6D9")
}

extension View {
    func gameTile(_ tone:TileTone, radius:CGFloat = 22, depth:CGFloat = 4) -> some View {
        let colors = tone.colors
        let shape = RoundedRectangle(cornerRadius:radius,style:.continuous)
        return self.background {
            shape.fill(colors.edge).offset(y:depth)
            shape.fill(colors.surface)
        }
        .overlay(shape.strokeBorder(colors.edge,lineWidth:1.2))
        .contentShape(shape)
        .padding(.bottom,depth)
    }
}

struct GameArt: View {
    let name:String
    private static let cache = NSCache<NSString,UIImage>()
    init(_ name:String) { self.name = name }
    static func image(_ name:String) -> Image {
        let key = name as NSString
        if let cached = cache.object(forKey:key) { return Image(uiImage:cached) }
        guard let url = Bundle.main.url(forResource:"practice_"+name,withExtension:"png"),
              let image = UIImage(contentsOfFile:url.path) else { return Image("art-star") }
        cache.setObject(image,forKey:key)
        return Image(uiImage:image)
    }
    var body: some View {
        Self.image(name).resizable().interpolation(.high).aspectRatio(160.0/88,contentMode:.fit)
            .accessibilityHidden(true)
    }
}

struct GameHeading: View {
    let title:String
    let detail:String
    init(_ title:String,_ detail:String = "") { self.title=title;self.detail=detail }
    var body: some View {
        HStack(spacing:8) {
            Text(title).font(.display(32)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength:0)
            if !detail.isEmpty {
                Text(detail).font(.text(14,.heavy)).foregroundStyle(Color.ink2)
                    .multilineTextAlignment(.trailing)
            }
        }.fixedSize(horizontal:false,vertical:true)
    }
}

struct GameScene<Content:View>: View {
    @ViewBuilder var content:Content
    var body:some View {
        let shape = RoundedRectangle(cornerRadius:26,style:.continuous)
        content.frame(maxWidth:.infinity,alignment:.leading)
            .background {
                GeometryReader { geo in
                    Image.radioKinshasa.resizable().scaledToFill()
                        .frame(width:geo.size.width,height:geo.size.height).clipped()
                        .overlay(LinearGradient(colors:[Color.nightEdge,.dusk.opacity(0.93),.dusk.opacity(0.29)],
                                                startPoint:.leading,endPoint:.trailing))
                }.accessibilityHidden(true)
            }.clipShape(shape)
            .overlay(shape.strokeBorder(Color.dusk,lineWidth:1.5))
            .background(shape.fill(Color.nightEdge).offset(y:4))
            .contentShape(shape).padding(.bottom,4)
    }
}

struct RewardScene: View {
    let title:String
    let detail:String
    let art:String
    var body:some View {
        GameScene {
            HStack(spacing:0) {
                VStack(alignment:.leading,spacing:5) {
                    Text(title).font(.display(29)).foregroundStyle(Color.creamInk).contentTransition(.numericText())
                    Text(detail).font(.text(15,.heavy)).foregroundStyle(.white)
                }.fixedSize(horizontal:false,vertical:true).frame(maxWidth:.infinity,alignment:.leading)
                    .padding(.leading,18).padding(.vertical,18)
                GameArt(art).frame(maxWidth:210).frame(maxWidth:.infinity)
            }.frame(minHeight:124)
        }.accessibilityElement(children:.combine)
    }
}

/// Reuse the Practice underline. The labels grow vertically for translations.
struct GameSwitch:View {
    let names:[String]
    @Binding var index:Int
    @Namespace private var track
    @Environment(\.accessibilityReduceMotion) private var still
    var body:some View {
        HStack(spacing:3) {
            ForEach(names.indices,id:\.self) { i in
                let picked = i == index
                Button {
                    guard !picked else {return}
                    Haptic.tap()
                    withAnimation(still ? nil : .spring(duration:0.26,bounce:0.12)) { index=i }
                } label: {
                    Text(names[i]).font(.text(16,.heavy)).foregroundStyle(picked ? Color.grape : .ink2)
                        .fixedSize(horizontal:false,vertical:true)
                        .frame(maxWidth:.infinity,minHeight:44).contentShape(Rectangle())
                }.buttonStyle(.plain)
                .overlay(alignment:.bottom) {
                    if picked { Capsule().fill(Color.grape).frame(height:4).matchedGeometryEffect(id:"line",in:track) }
                }.accessibilityAddTraits(picked ? .isSelected : [])
            }
        }.background(alignment:.bottom) { Capsule().fill(Color.line).frame(height:2) }
    }
}

struct GameIntro:View {
    let art:String
    let title:String
    let detail:String
    let tone:TileTone
    var body:some View {
        HStack(spacing:6) {
            VStack(alignment:.leading,spacing:4) {
                Text(title).font(.display(24)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                Text(detail).font(.text(15,.bold)).foregroundStyle(Color.ink2)
            }.frame(maxWidth:.infinity,alignment:.leading)
            GameArt(art).frame(width:106)
        }.padding(.leading,16).padding(.trailing,6).padding(.vertical,16)
            .gameTile(tone)
    }
}
