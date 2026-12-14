import SwiftUI

let beatGold = Color(hex:"FFDA61")
let beatInk = Color(hex:"21143F")
let beatMint = Color(hex:"80EFD4")
let beatPaper = Color(hex:"FFF6E2")
let beatPurple = Color(hex:"281450")

let beatPortrait: Image = {
    if let url = Bundle.main.url(forResource:"kapi-wave-portrait",withExtension:"png"),
       let portrait = UIImage(contentsOfFile:url.path) { return Image(uiImage:portrait) }
    return Image("kapi-splash-wave")
}()

struct BeatsStage: View {
    let cheer: Bool
    let live: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                Image.radioKinshasa.resizable().scaledToFill()
                    .frame(width:w,height:h).clipped()
                    .overlay(LinearGradient(colors:[beatInk.opacity(0.66),.clear,beatInk.opacity(0.25)],startPoint:.top,endPoint:.bottom))
                Circle().fill(LinearGradient(colors:[beatGold.opacity(0.64),.clear],startPoint:.top,endPoint:.bottom))
                    .overlay(Circle().stroke(beatPaper.opacity(0.55),lineWidth:1.4))
                    .frame(width:min(w*0.84,h*0.82)).position(x:w/2,y:h*0.55)
                Canvas { ctx,size in
                    var cord = Path()
                    for i in 0...60 {
                        let t = CGFloat(i)/60
                        let p = CGPoint(x:t*size.width,y:(0.23+0.19*t*(1-t))*size.height)
                        if i==0 { cord.move(to:p) } else { cord.addLine(to:p) }
                    }
                    ctx.stroke(cord,with:.color(beatInk),lineWidth:2)
                    ctx.addFilter(.shadow(color:beatGold,radius:5))
                    for i in 0..<14 {
                        let t = (CGFloat(i)+0.5)/14
                        let y = (0.23+0.19*t*(1-t))*size.height
                        ctx.fill(Path(ellipseIn:CGRect(x:t*size.width-3,y:y,width:6,height:7)),with:.color(beatPaper))
                    }
                }
                if cheer {
                    KapiMotion(clip:.elonga,playScore:false).frame(width:w,height:h*0.92).position(x:w/2,y:h*0.54)
                } else {
                    beatPortrait.resizable().scaledToFit()
                        .frame(width:w*0.98,height:h*1.13,alignment:.top)
                        .position(x:w/2,y:h*0.745)
                    Image(systemName:"music.note").font(.system(size:min(29,h*0.085),weight:.bold))
                        .foregroundStyle(beatGold).rotationEffect(.degrees(-15)).position(x:w*0.115,y:h*0.44)
                    Image(systemName:"music.note.list").font(.system(size:min(28,h*0.08),weight:.bold))
                        .foregroundStyle(beatMint).rotationEffect(.degrees(12)).position(x:w*0.895,y:h*0.36)
                    deck(width:w,height:h*0.245)
                        .position(x:w/2,y:h*0.89)
                }
            }.frame(width:w,height:h).clipped()
        }.accessibilityHidden(true)
    }

    private func deck(width w:CGFloat,height h:CGFloat) -> some View {
        ZStack {
            LinearGradient(stops:[.init(color:.plum,location:0),.init(color:Color(hex:"553772"),location:0.04),.init(color:beatInk,location:0.71),.init(color:Color(hex:"9A65AE"),location:0.73),.init(color:beatPurple,location:0.85)],startPoint:.top,endPoint:.bottom)
            ForEach([0.18,0.82],id:\.self) { f in
                RadioRecord(playing:live).frame(width:w*0.34,height:w*0.34)
                    .overlay(Circle().stroke(beatGold,lineWidth:2.7))
                    .scaleEffect(x:1,y:h*0.50/(w*0.34))
                    .position(x:w*CGFloat(f),y:h*0.37)
            }
            TimelineView(.animation(minimumInterval:1/20, paused:still || !live)) { context in
                let t = live && !still ? context.date.timeIntervalSinceReferenceDate * 112 / 60 : 0
                HStack(alignment:.bottom,spacing:2) {
                    ForEach(0..<12,id:\.self) { i in
                        let amplitude = 0.24 + 0.68*abs(sin(t*Double.pi+Double(i)*0.9))
                        Capsule().fill(i.isMultiple(of:4) ? beatGold : beatMint)
                            .frame(height:h*0.18*amplitude)
                    }
                }.padding(.horizontal,5).frame(width:w*0.22,height:h*0.27)
                    .background(Color(hex:"150E31"),in:RoundedRectangle(cornerRadius:5))
            }.position(x:w/2,y:h*0.25)
            HStack(spacing:5) {
                ForEach([Color(hex:"FFACCE"),beatGold,beatMint,Color(hex:"BBA8FF")],id:\.self) { c in
                    RoundedRectangle(cornerRadius:3).fill(c)
                }
            }.frame(width:w*0.215,height:h*0.115).position(x:w/2,y:h*0.54)
        }.frame(width:w,height:h)
    }
}
